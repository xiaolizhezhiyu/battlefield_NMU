shader_type spatial;
render_mode cull_disabled,unshaded,depth_draw_never;
varying vec3 flow;
varying float density;
varying vec3 tint;
float hash21(vec2 p){
	vec3 q=fract(p.xyx*vec3(.137,.127,.153));
	q+=dot(q,q.yzx+23.7);
	return fract((q.x+q.y)*q.z);
}
float cloud(vec2 p){
	vec2 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(hash21(i),hash21(i+vec2(1.,0.)),f.x),mix(hash21(i+vec2(0.,1.)),hash21(i+1.),f.x),f.y);
}
void vertex(){
	vec4 r=INSTANCE_CUSTOM;
	vec3 center=MODEL_MATRIX[3].xyz;
	float phase=fract(TIME*(.015+.005*r.z)+r.x);
	float low=step(.47,fract(dot(center.xz,vec2(.145,.267))));
	center.y+=phase*mix(57.,21.,low);
	center.x+=phase*phase*48.+(r.y-.5)*(18.+phase*32.);
	center.z+=(r.z-.5)*27.+phase*13.;
	float radius=(28.+phase*41.)*(.85+r.y*.26);
	vec3 v=VERTEX;
	v.x*=radius*(1.05+.87*low);
	v.y*=radius*(1.-.41*low);
	VERTEX=mat3(INV_VIEW_MATRIX)*v;
	density=smoothstep(0.,.16,phase)*(1.-smoothstep(.47,1.,phase))*.25;
	tint=mix(vec3(.18,.20,.25),vec3(.56,.49,.39),r.w*.46+phase*.54);
	flow=vec3(37.*r.y+.012*TIME,19.*r.w+.025*TIME,phase);
	// World-space drift relative to the original per-instance position.
	VERTEX+=center-MODEL_MATRIX[3].xyz;
}
void fragment(){
	vec2 p=UV-.5;
	vec2 q=p*4.+flow.xy;
	float n=cloud(q)*.56+cloud(q*2.15+1.7)*.26+cloud(q*4.4)*.13+cloud(q*8.6)*.05;
	ALPHA=density*(1.-smoothstep(.10,.48,length(p)))*smoothstep(.22,.64,n);
	ALBEDO=tint*(.84+n*.35);
}
