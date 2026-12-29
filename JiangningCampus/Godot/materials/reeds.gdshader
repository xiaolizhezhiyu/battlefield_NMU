shader_type spatial;
render_mode cull_disabled;
varying vec3 pigment;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float tip=smoothstep(-0.21,0.48,VERTEX.y);
	VERTEX.x+=tip*0.07*sin(TIME*1.85+0.66*p.x+p.z);
	float gold=fract(dot(MODEL_MATRIX[3].xz,vec2(0.117,0.337)));
	pigment=mix(vec3(0.039,0.066,0.012),mix(vec3(0.12,0.23,0.023),vec3(0.37,0.30,0.091),gold*gold),tip);
}
void fragment(){
	NORMAL=normalize(0.37*NORMAL+mat3(VIEW_MATRIX)*vec3(0.,1.,0.));
	ALBEDO=pigment;
	BACKLIGHT=pigment*0.45;
	ROUGHNESS=0.81;
}
