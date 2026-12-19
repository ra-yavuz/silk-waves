#version 440
layout(location=0) in vec2 qt_TexCoord0;
layout(location=0) out vec4 fragColor;
layout(std140,binding=0) uniform params {
    mat4 qt_Matrix;
    float qt_Opacity;
    float phase;
    vec2 view;
    float energy;
    vec4 ripple;
};
const vec3 colors[9] = vec3[9](/*COLORS*/);

vec3 noise3(vec2 p) {
    vec3 s = fract(vec3(p.xyx)*vec3(0.1031,0.1030,0.0973));
    s += dot(s,s.yzx+33.33);
    return fract((s.xxy+s.yzz)*s.zyx);
}

float specks(vec2 pos, float spacing, float travel) {
    vec2 p = (pos-vec2(phase*travel,0.0))/spacing;
    vec3 star = noise3(floor(p));
    vec2 delta = (fract(p)-(0.14+star.xy*0.72))*spacing;
    float d2 = dot(delta,delta);
    float size = 0.45+star.z*star.z*0.58;
    float core = max(0.0,1.0-d2/(size*size));
    float flare = star.z>0.972 ? 0.36*exp(-0.09*d2) : 0.0;
    return (core+flare)*star.z*(0.65+0.35*sin(phase*2.0+star.y*85.0));
}

void main() {
    vec2 uv=qt_TexCoord0;
    vec2 pos=uv*view;
    float y=(uv.y-0.5)*view.y/min(view.y*0.57,view.x*0.47);
    int i=min(7,int(uv.x*8.0));
    vec3 tint=mix(colors[i],colors[i+1],uv.x*8.0-float(i));
    vec3 color=vec3(0.0314,0.0314,0.0588);
    color += mix(vec3(0.043,0.009,0.098),vec3(0.078,0.003,0.042),
                 exp(-28.0*(uv.x-0.60)*(uv.x-0.60))) * exp(-3.7*y*y);
    color += tint * ((0.107 + 0.035*energy)*exp(-12.0*y*y));
    tint *= 1.0 + 0.40 * energy + 1.1 * ripple.y;
    color += tint * (0.65*specks(pos,30.0,0.0)*exp(-3.0*y*y)
                  + 0.56*specks(pos,13.0,view.x*0.014)*exp(-12.0*y*y));
    fragColor = vec4(color,1.0)*qt_Opacity;
}
