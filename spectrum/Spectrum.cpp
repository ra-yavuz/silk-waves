// Local Plasma wallpaper renderer. Audio stays in two short in-memory buffers.
#include <QtQuick/QQuickPaintedItem>
#include <QtQml/QQmlExtensionPlugin>
#include <QtQml/qqml.h>
#include <QtGui/QPainter>
#include <QtCore/QElapsedTimer>
#include <pulse/pulseaudio.h>
#include <algorithm>
#include <array>
#include <cmath>
#include <complex>
#include <cstring>
#include <vector>

namespace {
constexpr int Rate = 48000, N = 4096, Bands = 219, Rows = 224, Taps = 64;
constexpr float Pi = 3.14159265359f;
using Complex = std::complex<float>;
float unit(float x) { return std::clamp(x,0.f,1.f); }

struct Channel {
    pa_stream *stream = nullptr;
    QByteArray device;
    std::array<float,N> samples{};
    std::array<float,Rows> level{};
    int next = 0;
    qint64 latest = -500;
    qint64 retry = 0;
    void close() {
        if (stream) {
            pa_stream_disconnect(stream);
            pa_stream_unref(stream);
        }
        stream = nullptr;
        device.clear();
        next = 0;
        samples.fill(0);
        latest = -500;
    }
    void read(pa_context *context, const QByteArray &name, int index, qint64 now) {
        if (name != device) close();
        if (name.isEmpty() || now < retry) return;
        if (!stream) {
            device = name;
            const pa_sample_spec spec{PA_SAMPLE_FLOAT32NE, Rate, 1};
            stream = pa_stream_new(context, index ? "Silk Waves input" : "Silk Waves playback", &spec, nullptr);
            pa_buffer_attr attr{Rate*4/5, UINT32_MAX, UINT32_MAX, UINT32_MAX, Rate*4/60};
            auto flags = pa_stream_flags_t(PA_STREAM_DONT_MOVE | PA_STREAM_ADJUST_LATENCY);
            if (!stream || pa_stream_connect_record(stream,name.constData(),&attr,flags)<0) {
                close();
                retry = now + 1000;
                return;
            }
        }
        auto state = pa_stream_get_state(stream);
        if (state == PA_STREAM_FAILED || state == PA_STREAM_TERMINATED) {
            close();
            retry = now + 1000;
            return;
        }
        if (state != PA_STREAM_READY) return;
        for (int chunk=0; chunk<24; ++chunk) {
            const void *data = nullptr;
            size_t bytes = 0;
            if (pa_stream_peek(stream,&data,&bytes)<0 || !bytes) break;
            const float *in = static_cast<const float*>(data);
            for (size_t i=0; i<bytes/sizeof(float); ++i) {
                samples[next] = in && std::isfinite(in[i]) ? std::clamp(in[i],-4.f,4.f) : 0.f;
                next=(next+1)&(N-1);
            }
            latest=now;
            if (pa_stream_drop(stream)<0) break;
        }
    }
};

struct Filter {
    int start;
    std::vector<float> weights;
    float tilt;
};
struct Spectrum {
    std::array<Complex,N> bins;
    std::array<Complex,N/2> roots;
    std::array<float,N/2> power;
    std::array<float,N> window;
    std::array<int,N> reversed{};
    std::array<Filter,Bands> filters;
    Spectrum() {
        for(int i=0;i<N;++i) {
            window[i]=.5f-.5f*std::cos(2*Pi*i/N);
            if (i<N/2) roots[i]=std::polar(1.f,-2*Pi*i/N);
            reversed[i]=(reversed[i/2]>>1)|((i&1)*N/2);
        }
        constexpr float edges[]={35,240,2000,15500};
        for(int i=0;i<Bands;++i) {
            int bank=i/73;
            float hz=edges[bank]*std::pow(edges[bank+1]/edges[bank],(i%73+.5f)/73);
            float center=hz*N/Rate, sigma=std::hypot(.096f*center,1.06f);
            auto &f=filters[i];
            f.start=std::max(1,int(center-3*sigma));
            f.tilt=std::clamp(4.2f*std::log2(hz/95),0.f,24.f);
            for(int k=f.start;k<=center+3*sigma && k<N/2;++k) {
                float z=(k-center)/sigma;
                f.weights.push_back(std::exp(-.5f*z*z));
            }
        }
    }
    void transform(const Channel &c) {
        for(int i=0;i<N;++i) bins[reversed[i]]=c.samples[(c.next+i)&(N-1)]*window[i];
        for(int n=2;n<=N;n*=2) {
            for(int j=0;j<N;j+=n) for(int k=0;k<n/2;++k) {
                Complex a=bins[j+k], b=bins[j+k+n/2]*roots[k*(N/n)];
                bins[j+k]=a+b;
                bins[j+k+n/2]=a-b;
            }
        }
        for(int i=0;i<N/2;++i) power[i]=std::norm(bins[i])*(4.f/(N*N*.375f));
    }
    void analyze(Channel &c, bool active, float gain, float strength, float dt) {
        if (active) transform(c);
        float mass=0, center=0, sum=0, rise=0;
        const float dbGain=20*std::log10(std::max(.01f,gain));
        auto &s=c.level;
        auto track=[&](int i,float v,float up,float down) {
            s[i]+=(v-s[i])*(1.f-std::exp(-dt/(v>s[i]?up:down)));
            if (s[i]<.001f) s[i]=0;
        };
        for(int i=0;i<Bands;++i) {
            float raw=0;
            if (active) {
                auto &f=filters[i];
                float energy=0;
                int k=f.start;
                for(float w:f.weights) energy+=w*power[k++];
                float db=10*std::log10(energy+1e-14f)+f.tilt+dbGain;
                raw=unit(std::pow(unit((db+46)/39),1.28f)*strength);
            }
            rise+=std::max(0.f,raw-s[i])*(i<73?1.4f:1.f);
            track(i,raw,36,185);
            sum+=raw*raw;
            mass+=raw*raw;
            center+=i*raw*raw;
            if(i%73==72) {
                float target=unit(1.5f*std::sqrt(sum/73));
                if(i==72) rise+=14*std::max(0.f,target-s[219]);
                track(219+i/73,target,34,i==218?108:175);
                sum=0;
            }
        }
        s[222]=std::max(unit(rise/29),s[222]*std::exp(-dt/95));
        track(223,mass>.1f ? center/mass/218:.48f,85,85);
    }
};
}

class SilkSpectrum : public QQuickPaintedItem {
    Q_OBJECT
    pa_mainloop *loop=nullptr;
    pa_context *context=nullptr;
    QElapsedTimer clock;
    qint64 retry=0;
    int tail=0;
    Channel channels[2];
    Spectrum fft;
    QImage history{Taps,Rows,QImage::Format_RGB32};
    void disconnectAudio() {
        for(auto &c:channels)c.close();
        if(context) {
            pa_context_disconnect(context);
            pa_context_unref(context);
            context=nullptr;
        }
        if(loop) {
            pa_mainloop_free(loop);
            loop=nullptr;
        }
    }
    void poll(const QByteArray &play, const QByteArray &mic, qint64 now) {
        if (play.isEmpty() && mic.isEmpty()) {
            if(loop) disconnectAudio();
            return;
        }
        if(now<retry) return;
        if(!context) {
            loop=pa_mainloop_new();
            if(loop) context=pa_context_new(pa_mainloop_get_api(loop),"Silk Waves");
            if(!context || pa_context_connect(context,nullptr,PA_CONTEXT_NOAUTOSPAWN,nullptr)<0) {
                disconnectAudio();
                retry=now+1200;
                return;
            }
        }
        // The render timer pumps a bounded number of nonblocking events.
        // Never wait for the sound server on Plasma's UI thread.
        int rc=0;
        for(int n=0;n<8;++n) {
            rc=pa_mainloop_iterate(loop,0,nullptr);
            if (rc<=0) break;
        }
        auto state=pa_context_get_state(context);
        if(rc<0 || state==PA_CONTEXT_FAILED || state==PA_CONTEXT_TERMINATED) {
            disconnectAudio();
            retry=now+1200;
            return;
        }
        if(state!=PA_CONTEXT_READY) return;
        channels[0].read(context,play,0,now);
        channels[1].read(context,mic,1,now);
    }
public:
    SilkSpectrum() {
        clock.start();
        history.fill(Qt::black);
        setOpaquePainting(true);
    }
    ~SilkSpectrum() override {disconnectAudio();}
    void paint(QPainter *p) override {p->drawImage(0,0,history);}
    Q_INVOKABLE void stop() {
        disconnectAudio();
        for(auto &c:channels)c.level.fill(0);
        history.fill(Qt::black);
        tail=0;
        update();
    }
    Q_INVOKABLE double step(const QString &play,const QString &mic,double strength,double sensitivity,double ms) {
        const qint64 now=clock.elapsed();
        poll(play.toUtf8(),mic.toUtf8(),now);
        const float dt=std::clamp(float(ms),4.f,100.f);
        bool fresh[2]={now-channels[0].latest<110,now-channels[1].latest<110};
        if(fresh[0]||fresh[1]) tail=80;
        else if(tail>0) --tail;
        else return 0;
        fft.analyze(channels[0],fresh[0],1.f,float(strength)*.8f,dt);
        fft.analyze(channels[1],fresh[1],float(sensitivity),float(strength)*.8f,dt);
        auto &m=channels[0].level;
        auto &v=channels[1].level;
        for(int i=0;i<Rows;++i) {
            auto *row=reinterpret_cast<QRgb*>(history.scanLine(i));
            std::memmove(row+1,row,(Taps-1)*sizeof(QRgb));
            row[0]=qRgb(int(255*m[i]+.5f),int(255*v[i]+.5f),0);
        }
        update();
        return unit(.53f*(m[219]+m[220]+v[219]+v[220])+.2f*(m[221]+v[221]));
    }
};
class SilkPlugin final : public QQmlExtensionPlugin {
    Q_OBJECT
    Q_PLUGIN_METADATA(IID QQmlExtensionInterface_iid)
public:
    void registerTypes(const char *uri) override {
        qmlRegisterType<SilkSpectrum>(uri,1,0,"SilkSpectrum");
    }
};
#include "Spectrum.moc"
