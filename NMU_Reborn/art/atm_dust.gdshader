shader_type spatial;
render_mode cull_disabled, depth_draw_never, unshaded, blend_add;
varying float intensity;
void vertex(){
	vec4 r=INSTANCE_CUSTOM;
	vec3 eye=CAMERA_POSITION_WORLD;
	float t=TIME*.75+27.*r.w;
	vec3 p=vec3(r.x*26.+TIME*.63+.53*sin(t),r.y*12.+.39*cos(1.22*t)-1.,r.z*26.+TIME*.27+.23*sin(t*.92));
	p.xz=eye.xz+mod(p.xz-eye.xz+13.,26.)-13.;
	float d=distance(eye,p);
	intensity=(.34+.44*r.w)*smoothstep(.8,2.7,d)*(1.-smoothstep(7.5,12.8,d));
	VERTEX=p+mat3(INV_VIEW_MATRIX)*VERTEX*(.013+.034*r.w)*step(.005,intensity);
}
void fragment(){
	float radius=length(UV-.5);
	ALBEDO=vec3(1.6,1.0,.46);
	ALPHA=intensity*(1.-smoothstep(.04,.47,radius))*.72;
}
