#version 440
layout(location=0) in vec3 tint;
layout(location=1) in vec4 strip;
layout(location=0) out vec4 fragColor;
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
void main() {
    float slope = min(2.0, length(vec2(dFdx(strip.y),dFdy(strip.y))));
    if(mod(strip.x,2.0)>1.0) discard;
    float d = abs(strip.y)/max(slope,1.0);
    float intensity = strip.z*max(0.0,1.0-d);
    if(strip.w>0.0) {
        intensity += strip.w*(0.047*exp(-0.13*d*d)+0.013*exp(-0.014*d*d));
    }
    // With Qt Quick's premultiplied blending, zero alpha adds light without obscuring other strands.
    fragColor = vec4(tint * (intensity*qt_Opacity),0.0);
}
