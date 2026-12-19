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
    float energy;
    vec4 ripple;
};
const vec2 points[51] = vec2[51](/*CONTROLS*/);
const vec3 colors[9] = vec3[9](/*COLORS*/);
const float pi = 3.14159265;

vec2 curve(float x) {
    int start = 17 * int(band);
    float u = x * 16.0;
    int j = min(15, int(u));
    float t = u - float(j);
    vec2 a = points[start + max(0,j-1)];
    vec2 b = points[start+j];
    vec2 c = points[start+j+1];
    vec2 d = points[start+min(16,j+2)];
    return b + 0.5*t*((c-a) + t*((2.0*a-5.0*b+4.0*c-d) + t*(3.0*b-3.0*c+d-a)));
}

void main() {
    // Two rows per filament. The intervening strips are culled in silk.frag.
    float row = floor(qt_MultiTexCoord0.y*145.0+0.5);
    float i = floor(row*0.5);
    float k = i/72.0;
    float x = qt_MultiTexCoord0.x;
    float t = phase;
    float dx = 0.021*sin(t*0.58+band*3.0+x*6.0) + 0.009*sin(t*1.24-x*10.0);
    float width = min(1.0,0.28+view.x/1350.0);
    vec2 ends = curve(clamp(0.5+(x-0.5)*width+dx,0.0,1.0));
    ends.x += 0.053*sin(t*0.91+x*17.0+band*1.7)+0.019*sin(x*36.0-t*0.87+band);
    ends.y += 0.057*sin(x*14.0-t+band*2.0);
    float twist = 0.067*sin(x*23.0+t*0.83+band*4.0)+0.017*sin(x*39.0-t+band);
    float center = mix(ends.x,ends.y,0.5-0.5*cos(k*pi))+sin(k*pi)*twist;
    // Sample the hit envelope progressively later toward either edge.
    float r = abs(x - 0.5) * 6.0;
    float pulse = mix(ripple.x, ripple.y, smoothstep(0.0, 1.0, r));
    pulse = mix(pulse, ripple.z, smoothstep(1.0, 2.0, r));
    pulse = mix(pulse, ripple.w, smoothstep(2.0, 3.0, r));
    center *= 1.0 + 0.24 * energy + 0.14 * pulse;
    center += 0.030 * energy * sin(x*26.0 + band*2.1 + t*1.6)
            + 0.056 * pulse * sin(r*3.9 - t*2.4 + band*2.1 + k*1.4);
    float edge = pow(abs(k*2.0-1.0),10.0);
    float power = (0.18+edge*0.12+0.07*sin(i*1.8+band))*(band<0.5 ? 1.0 : 0.74);
    power = power*0.76+((i==0.0 || i==72.0) ? 0.57 : 0.0);
    float halo = mod(i,4.0)==0.0 ? 1.0+edge : 0.0;
    float offset = (mod(row,2.0)*2.0-1.0)*(halo>0.0 ? 15.0 : 2.0);
    int ix = min(7,int(x*8.0));
    tint = mix(colors[ix],colors[ix+1],x*8.0-float(ix));
    tint = mix(tint, vec3(1.0), 0.085 * pulse);
    power *= 1.0 + 0.11 * energy + 0.34 * pulse;
    halo *= 1.0 + 0.30 * energy + 1.10 * pulse;
    strip = vec4(row,offset,power,halo);
    float y = view.y*0.5 + min(view.y*0.57,view.x*0.47)*center;
    gl_Position = qt_Matrix * vec4(qt_Vertex.x, y+offset, 0.0, 1.0);
}
