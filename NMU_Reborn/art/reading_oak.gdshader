shader_type spatial;
varying vec3 p;
varying flat vec3 n;
varying flat float offset;
void vertex(){
    vec3 span=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
    p=VERTEX*span;
    n=abs(NORMAL);
    offset=dot(MODEL_MATRIX[3].xyz,vec3(7.753,13.17,9.43));
}
void fragment(){
    vec2 q=n.y>.5?p.zx:(n.x>.5?p.zy:p.yx);
    float r=q.x*56.+.57*sin(q.y*1.71+offset)+.2*sin(q.y*2.4+q.x*17.);
    float fade=1.-smoothstep(.003,.034,fwidth(q.x));
    float grain=sin(r+offset)*.061+sin(2.15*r+.53*offset)*.03;
    grain+=sin(6.21*r+sin(q.y*4.1+q.x*32.))*.056*fade;
    ALBEDO=vec3(.386,.202,.096)*(.91+grain+.071*sin(offset));
    ROUGHNESS=.538+.485*grain;
    SPECULAR=.42;
}
