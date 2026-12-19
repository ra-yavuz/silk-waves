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
    float t = phase;
    // Round the turn where the left and right waves meet.
    float u = 2.0*x - 1.0;
    float radius = (sqrt(u*u + 0.0036) - 0.06) / (sqrt(1.0036) - 0.06);
    vec2 music = wave(outgoing, radius);
    vec2 mic = wave(incoming, 1.0 - radius);
    // The first ribbon follows the speakers, the third follows the mic.
    // Both waves pass through the middle ribbon, even when one is quieter.
    float m = 1.0 - 0.37 * band;
    float v = 0.26 + 0.37 * band;
    float bend = m * music.x - v * mic.x;
    float roll = m * music.y + v * mic.y;
    float glow = min(1.0, m * abs(music.x) + v * abs(mic.x) + 0.5 * abs(roll));
    float flow = m * levels.x * sin(16.0*radius - 5.0*t + band)
               + v * levels.y * sin(19.0*radius + 6.0*t - band);
    float dx = 0.021*sin(t*0.58+band*3.0+x*6.0) + 0.009*sin(t*1.24-x*10.0);
    dx += (0.018 * roll + 0.010 * flow) * (2.0*x-1.0);
    float width = min(1.0,0.28+view.x/1350.0);
    vec2 ends = curve(clamp(0.5+(x-0.5)*width+dx,0.0,1.0));
    ends.x += 0.053*sin(t*0.91+x*17.0+band*1.7)+0.019*sin(x*36.0-t*0.87+band);
    ends.y += 0.057*sin(x*14.0-t+band*2.0);
    float twist = 0.067*sin(x*23.0+t*0.83+band*4.0)+0.017*sin(x*39.0-t+band);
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
