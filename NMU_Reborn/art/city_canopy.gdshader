shader_type spatial;
uniform bool periphery=false;
void vertex(){
	vec3 pos=MODEL_MATRIX[3].xyz;
	float d=length(CAMERA_POSITION_WORLD-pos);
	float scale_factor=periphery?1.:smoothstep(408.,520.,d);
	VERTEX*=scale_factor;
}
void fragment(){ALBEDO=COLOR.rgb*.68;ROUGHNESS=.97;}
