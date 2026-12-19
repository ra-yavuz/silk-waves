#version 440
layout(location=0) in vec4 qt_Vertex;
layout(location=1) in vec2 qt_MultiTexCoord0;
layout(location=0) out vec3 tint;
layout(location=1) out vec4 strip;
layout(std140,binding=0) uniform params {
    mat4 qt_Matrix;
    float qt_Opacity;
    float phase;
    vec2 view;
    float band;
    float seconds;
    float particles;
};
layout(binding=1) uniform sampler2D history;
const vec2 points[60] = vec2[60](/*CONTROLS*/);
const vec3 colors[9] = vec3[9](/*COLORS*/);
const float pi = 3.14159265;

vec2 curve(float x) {
    float u = fract(x) * 17.0;
    int j = 20 * int(band) + int(u);
    float t = fract(u);
    vec2 a = points[j];
    vec2 b = points[j+1];
    vec2 c = points[j+2];
    vec2 d = points[j+3];
    return b + 0.5*t*((c-a) + t*((2.0*a-5.0*b+4.0*c-d) + t*(3.0*b-3.0*c+d-a)));
}

// Each row contains successive values of one overlapping frequency band.
// A weighted sample keeps the leading edge distinct without sharp bends.
vec2 sound(float delay, float row) {
    vec2 uv=vec2((delay*.60+1.5)/64.0,(row+.5)/224.0);
    vec2 dx=vec2(1.0/64.0,0.0);
    return 0.5*texture(history,uv).rg +
           0.25*(texture(history,uv+dx).rg+texture(history,uv-dx).rg);
}
float square(float z){return z*z;}
float hash(float n) {return fract(sin(n*127.1+52.7)*43758.5453);}

void main() {
    float row=floor(qt_MultiTexCoord0.y*145.0+.5);
    float i=floor(row*.5);
    float id=band*73.0+i;
    float x=qt_MultiTexCoord0.x;
    bool pointsOnly=particles>.5;
    float seed=hash(id+4.1);
    float life=fract(seconds*(1.0+floor(seed*2.9))/1.2+seed*19.0);
    if (pointsOnly) {
        // The spark fades before its next flight. Emit across the entire width.
        x=-.13+hash(id+35.0)*1.10+.18*life;
    }
    float k=i/72.0;
    // The three layers travel right at slightly different rates. Secondary
    // folds evolve along the path instead of oscillating around fixed peaks.
    float cycle=phase/100.0;
    float travel=(17.0+band)*cycle;
    float path=2.0*pi*(x-travel);
    float drift=2.0*pi*cycle;
    float mAge=clamp(x,0.0,1.0)*22.0;
    float vAge=clamp(x,0.0,1.0)*20.0;
    vec2 now=vec2(sound(mAge,id).r,sound(vAge,id).g);
    vec2 past=vec2(sound(mAge+6.0,id).r,sound(vAge+6.0,id).g);
    vec2 delta=now-past;
    float pitch=(band+k)/3.0;
    vec2 carrier=sin(2.0*pi*vec2((seconds-mAge*.02)*150.0,(seconds-vAge*.02)*170.0)/120.0+pitch*12.0);
    vec2 crest=delta*.86+now*carrier*.50;
    float bend=crest.x-crest.y;
    float roll=delta.x+delta.y;
    float flow=(now.x+now.y)*sin(3.0*path-7.0*drift+pitch*8.0);
    float glow=min(1.0, .82*(now.x+now.y)+.38*abs(roll));

    float bass=sound(mAge,219.0).r;
    float mids=sound(mAge,220.0).r;
    float hit=sound(mAge,222.0).r;
    float treble=sound(mAge,221.0).r;
    float syllable=sound(vAge,222.0).g;
    float breath=sound(vAge,221.0).g;
    float voice=clamp(sound(0.0,220.0).g*.62+sound(0.0,219.0).g*.35+sound(0.0,222.0).g*.16,0.0,1.0);
    float color=sound(0.0,223.0).g;
    float beat=clamp(bass*.62+hit*.66,0.0,1.0);
    float flare=clamp(.8*treble+.7*breath+.35*syllable,0.0,1.0);
    float dx=.021*sin(path+band*3.0+4.0*drift)+.009*sin(2.0*path-6.0*drift);
    dx+=.018*roll+.010*flow+.036*beat*sin(3.0*path+8.0*drift+band*1.4)
        +.018*mids*sin(2.0*path+k*2.0+band*2.3-7.0*drift);
    float width=min(1.0,.28+view.x/1350.0);
    vec2 ends=curve(.5+(x-.5)*width-travel+dx);
    ends.x+=.053*sin(3.0*path+9.0*drift+band*1.7)+.019*sin(6.0*path-13.0*drift+band);
    ends.y+=.057*sin(2.0*path-8.0*drift+band*2.0);
    float twist=.067*sin(4.0*path+10.0*drift+band*4.0)+.017*sin(6.0*path-11.0*drift+band);
    float a=k*pi+1.6*beat*sin(2.0*path+1.65*band+6.0*drift)
            +.77*mids*sin(3.0*path-9.0*drift+band)+.65*now.x;
    float center=mix(ends.x,ends.y,.5-.5*cos(a))+sin(a)*twist;
    center+=(.147*bend+.032*flow+.103*roll*cos(k*pi)+.053*bend*sin(2.0*k*pi))*.61;
    float spread=sin(a+2.0*path+band*2.1+5.0*drift);
    center+=((.168*beat+.063*mids)*spread+.105*now.x*cos(2.0*a+band)
                    +.084*syllable*sin(a-2.0*path)+.029*flare*sin(4.0*path+k*5.0+band));

    // Speech opens two banks of filaments around an empty ellipse.
    // All layers share a moving opening. Taper it to zero before the wrap.
    float gate=smoothstep(.045,.965,voice);
    float axis=2.0*fract(x-18.0*cycle-.06*(color-.46)) - 1.0;
    float distance=axis/(.32+.24*voice);
    float window=exp(-.85*square(square(distance)))*(1.0-smoothstep(.86,1.0,abs(axis)));
    float side=band<.5 ? -1.0 : (band<1.5 ? 1.0 : cos(pi*k));
    float arc=(.20+.11*voice+.052*now.y+.07*sin(k*pi+band*1.9+5.0*drift));
    float fold=side*arc*(1.0-.70*min(1.3,distance*distance));
    float tilt=axis*(color-.48)*.63;
    fold+=tilt+.074*sin(5.0*axis+band*2.2+8.0*drift+k*1.94)+.038*roll;
    center=mix(center,fold,(.94-.34*beat)*gate*window);
    float edge=pow(abs(k*2.0-1.0),10.0);
    float power=(.18+edge*.12+.07*sin(i*1.8+band))*(band<.5 ? 1.0:.74);
    power=power*.76+((i==0.0||i==72.0) ? .57:0.0);
    float halo=mod(i,4.0)==0.0 ? 1.0+edge:0.0;
    float offset=(mod(row,2.0)*2.0-1.0)*(halo>0.0 ? 15.0:2.0);
    float dye=clamp(x+(.103*beat*sin(a+band+13.0*drift)-.132*syllable*cos(k*pi+13.0*drift)),0.0,1.0);
    int ix=min(7,int(dye*8.0));
    tint=mix(colors[ix],colors[ix+1],dye*8.0-float(ix));
    tint=mix(tint,vec3(1.0,.55,.30),min(.74,.52*now.x+(.28*hit+.12*bass)));
    float cool=(.36*syllable+.55*gate*window*(.45+.55*k));
    tint=mix(tint,vec3(.18,.90,1.0),min(.89,.67*now.y+cool));
    float glint=pow(max(0.0,cos(3.0*path-24.0*drift+4.2*k+band)),14.0)*(.14+flare);
    power*=1.0+.31*glow+(1.25*glint+.23*hit-.16*gate*window);
    halo*=1.0+1.02*glow+(2.8*glint+.55*flare);
    strip=vec4(row,offset,power,halo);
    float y=view.y*.5+min(view.y*.57,view.x*.47)*center;
    if(pointsOnly) {
        float age=life*(1.0-life)*4.0;
        float spark=clamp((hash(id*12.0)>.53 ? breath+.54*syllable : treble+.35*hit)-.095,0.0,1.0);
        spark*=age*(.46+seed);
        y+=(hash(id+73.0)-.5)*view.y*.41*age;
        tint=mix(tint,vec3(.92,.87,1.0),.30)*spark;
        vec2 uv=vec2(qt_MultiTexCoord0.x,mod(row,2.0))*2.0-1.0;
        float size=max(.5,view.y/800.0*(3.5+13.0*hash(id+23.4))*sqrt(spark));
        strip=vec4(row,uv,0.0);
        gl_Position=qt_Matrix*vec4(vec2(view.x*x,y)+uv*size,0.0,1.0);
    } else {
        gl_Position=qt_Matrix*vec4(qt_Vertex.x,y+offset,0.0,1.0);
    }
}
