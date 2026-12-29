shader_type spatial;
render_mode cull_disabled;
uniform sampler2D tex:source_color,filter_linear_mipmap;
varying vec3 hue;
varying float amount;
void vertex(){
 vec3 p=MODEL_MATRIX[3].xyz;
 float rnd=fract(dot(p.xz,vec2(.117,.357)));
 hue=mix(vec3(.62,.66,.44),vec3(1.42,.94,.46),rnd);
 if(rnd>.68)hue=mix(vec3(1.65,.67,.26),vec3(2.1,.31,.13),smoothstep(.68,1.,rnd));
 amount=smoothstep(.03,.94,VERTEX.y);
 VERTEX.x+=VERTEX.y*.009*sin(TIME*1.8+p.x+p.z+4.*VERTEX.y);
 NORMAL=normalize(vec3(VERTEX.x,.11,VERTEX.z));
}
void fragment(){
 vec4 t=texture(tex,vec2(UV.x,1.-UV.y));
 ALPHA=t.a;ALPHA_SCISSOR_THRESHOLD=mix(.32,.066,smoothstep(6.,58.,length(VERTEX)));
 if(!FRONT_FACING){NORMAL=-NORMAL;}
 vec3 pigment=t.rgb*hue*(.47+amount*.60);
 // Preserve leaf detail in sunlit crowns, including the warm autumn variants.
 ALBEDO=pigment/(1.+pigment*.78);
 BACKLIGHT=ALBEDO*.24;
 ROUGHNESS=.84;
}
