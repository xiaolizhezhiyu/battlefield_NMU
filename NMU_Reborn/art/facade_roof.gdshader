shader_type spatial;
varying vec2 p;
varying float horizontal;
void vertex(){
    vec2 span=vec2(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[2].xyz));
    p=(VERTEX.xz+.5)*span;
    horizontal=NORMAL.y;
}
void fragment(){
    vec2 aa=clamp(fwidth(p)*.43,vec2(.002),vec2(.11));
    vec2 panel=abs(fract(p/vec2(1.07,1.77)+.5)-.5)*vec2(1.07,1.77);
    vec2 cells=abs(fract(p/vec2(.17833,.177)+.5)-.5)*vec2(.17833,.177);
    vec2 rail=1.-smoothstep(.026-aa,.026+aa,panel);
    vec2 gap=1.-smoothstep(.004-aa,.004+aa,cells);
    vec3 blue=mix(vec3(.018,.041,.076),vec3(.086,.138,.175),max(gap.x,gap.y)*.49);
    float edge=max(max(rail.x,rail.y),1.-step(.6,horizontal));
    ALBEDO=mix(blue,vec3(.23,.255,.26),edge);
    ROUGHNESS=.29+.23*edge;
    METALLIC=.36;
}
