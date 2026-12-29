shader_type spatial;
render_mode cull_disabled;
varying float seed;
void vertex(){
    seed=fract(MODEL_MATRIX[3].x*.374+MODEL_MATRIX[3].z*.17);
    float t=TIME*1.9+seed*6.28318;
    float free_end=UV.y*UV.y;
    VERTEX.z+=free_end*(.078*sin(t+UV.x*3.+UV.y*5.) + .084*sin(t*.8+UV.y*2.3));
    VERTEX.y+=free_end*(.043*cos(t+UV.x*2.17)-.052*abs(UV.x-.5));
}
void fragment(){
    vec2 p=(UV-.5)*vec2(1.,2.25);
    vec3 ink=seed>.53?vec3(.029,.167,.195):vec3(.51,.114,.031);
    float line=abs(abs(p.x)+abs(p.y+.39)-.29);
    float crest=1.-smoothstep(.026,.051,line);
    float sun=1.-smoothstep(.078,.096,length(p-vec2(.0,-.39)));
    float stroke=abs(fract((p.y-.16+.47*abs(p.x))/.154)-.5);
    float wave=(1.-smoothstep(.136,.22,stroke))*step(.11,p.y)*step(p.y,.83);
    vec3 col=mix(ink,vec3(.79,.69,.53),max(crest,sun));
    col=mix(col,vec3(.83,.58,.223),wave*.59);
    col*=1.-.23*smoothstep(.451,.471,abs(p.x));
    col*=.95+.05*sin(p.x*21.+seed*14.);
    ALBEDO=col;
    ROUGHNESS=.815;
    EMISSION=col*.105;
    if(!FRONT_FACING) NORMAL=-NORMAL;
}
