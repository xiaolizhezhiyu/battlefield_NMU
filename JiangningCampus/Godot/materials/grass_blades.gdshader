shader_type spatial;
render_mode cull_disabled;
uniform sampler2D zones : filter_linear,repeat_disable;
uniform sampler2D visibility_map : filter_linear,repeat_disable;
varying float occlusion;
void vertex(){
	vec2 origin=MODEL_MATRIX[3].xz;
	vec2 p=origin+40.*floor((CAMERA_POSITION_WORLD.xz-origin+20.)/40.);
	VERTEX+=(transpose(mat3(MODEL_MATRIX))*vec3(p.x-origin.x,0.,p.y-origin.y));
	vec2 uv=p/1280.+0.5;
	float allowed=step(0.96,textureLod(zones,uv,0.).g);
	occlusion=textureLod(visibility_map,uv,0.).r;
	float size=allowed*(1.-smoothstep(12.,18.,distance(CAMERA_POSITION_WORLD.xz,p)));
	if(size<=0.001){VERTEX=vec3(0.,-4.,0.);}
	else{VERTEX.y=VERTEX.y*size-0.018*(1.-size);}
	VERTEX.x+=VERTEX.y*0.23*sin(TIME*1.7+p.x+p.y);
	NORMAL=vec3(0.,1.,0.);
}
void fragment(){
	NORMAL=mat3(VIEW_MATRIX)*vec3(0.,1.,0.);
	ALBEDO=mix(vec3(0.025,0.05,0.009),vec3(0.21,0.30,0.064),COLOR.r)*occlusion;
	ROUGHNESS=0.89;
}
