shader_type spatial;
render_mode unshaded,cull_disabled;
void vertex(){
	vec4 r=INSTANCE_CUSTOM;
	float group_id=mod(float(INSTANCE_ID),3.);
	float phase=group_id*2.094395;
	float t=TIME*(.056+.008*group_id)+phase+.23*(r.x-.5);
	float radius=103.+27.*r.y;
	vec3 p=vec3(radius*sin(t),32.+7.*r.z+7.*group_id+1.9*sin(t*3.+r.w),radius*.67*cos(t)-18.);
	vec3 f=normalize(vec3(cos(t),.01,-.67*sin(t)));
	vec3 right=cross(f,vec3(0.,1.,0.));
	float beat=TIME*(9.+r.w*3.)+r.x*34.;
	float bank=.36*sin(beat)+.19*sin(beat*2.);
	float wing=abs(VERTEX.x);
	vec3 v=VERTEX;
	v.y+=wing*bank+v.x*.20;
	v.x*=1.-abs(bank)*.2;
	VERTEX=p+(right*v.x+vec3(0.,v.y,0.)-f*v.z)*(.9+.43*r.w);
}
void fragment(){
	ALBEDO=vec3(.016,.021,.026);
}
