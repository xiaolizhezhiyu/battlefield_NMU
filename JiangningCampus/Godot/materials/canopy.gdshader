shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D leaves : source_color,filter_linear_mipmap,repeat_enable;
uniform vec3 tint=vec3(0.31,0.58,0.19);
varying float variation;
varying float sky;
void vertex(){
	vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	float breeze=sin(TIME*1.3+dot(p.xz,vec2(0.46,0.21)))+0.32*sin(TIME*3.4+p.z*1.34);
	VERTEX.x+=0.006*breeze*VERTEX.y;
	variation=fract(dot(MODEL_MATRIX[3].xz,vec2(0.179,0.576)));
	sky=smoothstep(0.1,0.95,VERTEX.y);
	NORMAL=normalize(vec3(VERTEX.x,0.08+VERTEX.y*0.14,VERTEX.z));
}
void fragment(){
	vec4 leaf=texture(leaves,vec2(UV.x,1.-UV.y));
	ALPHA=leaf.a;
	ALPHA_SCISSOR_THRESHOLD=mix(0.37,0.065,smoothstep(4.,56.,length(VERTEX)));
	if(!FRONT_FACING){NORMAL=-NORMAL;}
	ALBEDO=leaf.rgb*tint*mix(vec3(0.77,0.82,0.81),vec3(1.27,1.1,0.91),variation)*(0.65+sky*0.65);
	ROUGHNESS=0.86;
	BACKLIGHT=ALBEDO*0.46;
}
