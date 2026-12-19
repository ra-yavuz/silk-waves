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
    float subframe;
    vec2 levels;
    mat4 outgoing;
    mat4 incoming;
};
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

// QML constructs matrices by rows. GLSL indexes them by column first.
float tap(mat4 history, int index) {
    int row = index / 4;
    return history[index - 4 * row][row];
}

// Interpolate with a cubic B-spline. Its slope rolls the two sides of
// each crest in opposite directions. Repeat the newest tap at the source.
vec2 wave(mat4 history, float distance) {
    float age = 13.0 * distance - subframe - 0.5;
    int j = int(floor(age));
    float f = fract(age);
    float g = 1.0 - f;
    float a = tap(history, max(0, j));
    float b = tap(history, max(0, j+1));
    float c = tap(history, j+2);
    float d = tap(history, j+3);
    float height = (a*g*g*g + b*(4.0-6.0*f*f+3.0*f*f*f)
                  + c*(4.0-6.0*g*g+3.0*g*g*g) + d*f*f*f) / 6.0;
    float slope = 0.5 * ((b-a)*g*g + (c-b)*(1.0+2.0*f*g) + (d-c)*f*f);
    return vec2(height, slope);
}

void main() {
    // Two rows per filament. The intervening strips are culled in silk.frag.
    float row = floor(qt_MultiTexCoord0.y*145.0+0.5);
    float i = floor(row*0.5);
    float k = i/72.0;
    float x = qt_MultiTexCoord0.x;
    float cycle = phase/100.0;
    float travel = (17.0+band)*cycle;
    float path = 2.0*pi*(x-travel);
    float drift = 2.0*pi*cycle;
    vec2 music = wave(outgoing, x);
    vec2 mic = wave(incoming, x);
    // The first ribbon follows the speakers, the third follows the mic.
    // Both waves pass through the middle ribbon, even when one is quieter.
    float m = 1.0 - 0.37 * band;
    float v = 0.26 + 0.37 * band;
    float bend = m * music.x - v * mic.x;
    float roll = m * music.y + v * mic.y;
    float glow = min(1.0, m * abs(music.x) + v * abs(mic.x) + 0.5 * abs(roll));
    float flow = m * levels.x * sin(3.0*path-8.0*drift+band)
               + v * levels.y * sin(4.0*path-6.0*drift-band);
    float dx = .021*sin(path+band*3.0+4.0*drift)+.009*sin(2.0*path-6.0*drift);
    dx += .018*roll+.010*flow;
    float width = min(1.0,.28+view.x/1350.0);
    vec2 ends = curve(.5+(x-.5)*width-travel+dx);
    ends.x += .053*sin(3.0*path+9.0*drift+band*1.7)+.019*sin(6.0*path-13.0*drift+band);
    ends.y += .057*sin(2.0*path-8.0*drift+band*2.0);
    float twist = .067*sin(4.0*path+10.0*drift+band*4.0)+.017*sin(6.0*path-11.0*drift+band);
    float center = mix(ends.x,ends.y,0.5-0.5*cos(k*pi))+sin(k*pi)*twist;
    center += 0.147 * bend + 0.032 * flow
            + 0.103 * roll * cos(k*pi) + 0.053 * bend * sin(2.0*k*pi);
    float edge = pow(abs(k*2.0-1.0),10.0);
    float power = (0.18+edge*0.12+0.07*sin(i*1.8+band))*(band<0.5 ? 1.0 : 0.74);
    power = power*0.76+((i==0.0 || i==72.0) ? 0.57 : 0.0);
    float halo = mod(i,4.0)==0.0 ? 1.0+edge : 0.0;
    float offset = (mod(row,2.0)*2.0-1.0)*(halo>0.0 ? 15.0 : 2.0);
    int ix = min(7,int(x*8.0));
    tint = mix(colors[ix],colors[ix+1],x*8.0-float(ix));
    tint = mix(tint, vec3(1.0,0.56,0.32), 0.52 * m * abs(music.x));
    tint = mix(tint, vec3(0.22,0.93,1.0), 0.67 * v * abs(mic.x));
    power *= 1.0 + 0.31 * glow;
    halo *= 1.0 + 1.02 * glow;
    strip = vec4(row,offset,power,halo);
    float y = view.y*0.5 + min(view.y*0.57,view.x*0.47)*center;
    gl_Position = qt_Matrix * vec4(qt_Vertex.x, y+offset, 0.0, 1.0);
}
