shader_type spatial;
render_mode cull_disabled, unshaded;
varying vec3 pigment;
void vertex(){
	vec4 r=INSTANCE_CUSTOM;
	float phase=r.w*6.283185;
	float t=TIME*(.74+.38*r.z);
	vec3 eye=CAMERA_POSITION_WORLD;
	// World-anchored periodic distribution. Nothing follows the player's turns.
	vec3 p=vec3(r.x*52.+TIME*1.76+.76*sin(t*1.7+phase),
		mod(14.*r.y-t*.94,14.)-1.6+.24*sin(t*2.9+phase),
		r.z*52.+TIME*.56+.65*cos(phase+t*1.3));
	p.xz=mod(p.xz-eye.xz+26.,52.)+eye.xz-26.;
	float dist=distance(p,eye);
	float fade=smoothstep(1.2,3.4,dist)*(1.-smoothstep(18.,25.8,dist));
	fade*=smoothstep(-1.6,-.85,p.y)*(1.-smoothstep(9.3,12.,p.y));
	float yaw=phase+t*2.4;
	float roll=sin(phase+t*2.6)*1.08+.77;
	vec3 v=VERTEX*(.079+.091*r.y)*fade;
	v.yz=mat2(vec2(cos(roll),sin(roll)),vec2(-sin(roll),cos(roll)))*v.yz;
	v.xz=mat2(vec2(cos(yaw),sin(yaw)),vec2(-sin(yaw),cos(yaw)))*v.xz;
	VERTEX=p+v;
	pigment=mix(vec3(.42,.087,.014),vec3(1.05,.56,.092),r.w)*(.85+.35*cos(roll));
}
void fragment(){
	ALBEDO=pigment;
}
