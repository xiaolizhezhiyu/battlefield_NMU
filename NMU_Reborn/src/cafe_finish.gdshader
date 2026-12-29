shader_type spatial;
uniform vec3 pigment:source_color=vec3(1.);
uniform int finish=0;
uniform float rough=.61;
varying vec3 p;
varying vec3 n;
float hash(vec3 q) {
	q=fract(q*vec3(.1271,.1351,.1577));
	q+=dot(q,q.yzx+17.77);
	return fract((q.x+q.y)*q.z);
}
float grain(vec3 q) {
	vec3 k=floor(q),f=fract(q);
	f=f*f*(3.-2.*f);
	vec3 d=vec3(1.,0.,0.);
	return mix(mix(mix(hash(k),hash(k+d),f.x),mix(hash(k+d.yxz),hash(k+d+d.yxz),f.x),f.y),
		mix(mix(hash(k+d.yzx),hash(k+d+d.yzx),f.x),mix(hash(k+d.yzx+d.yxz),hash(k+1.),f.x),f.y),f.z);
}
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	vec2 uv=abs(n.y)>.63?p.xz:vec2(abs(n.z)>.64?p.x:p.z,p.y);
	float fade=1.-smoothstep(.001,.006,length(fwidth(uv)));
	float var=0.;
	if(finish==0) {
		float wave=grain(p*vec3(.9,3.,3.));
		float board=grain(vec3(uv*vec2(1.7,47.),1.+wave*1.9));
		float fibre=sin(uv.y*735.+16.*wave+7.*board);
		var=(board-.5)*.38+wave*.085+fade*.063*fibre;
	} else if(finish==1) {
		float fibres=sin(uv.x*1550.)*cos(uv.y*1216.);
		var=(grain(p*38.)-.5)*.16+fibres*.13*fade;
	} else {
		float mottled=grain(p*6.3);
		float seam=1.-smoothstep(.008,.052,abs(grain(p*1.6+mottled*.25)-.49));
		var=(mottled-.5)*.09-.19*seam+.1*(grain(p*85.)-.5);
	}
	ALBEDO=pigment*(1.+var);
	ROUGHNESS=clamp(rough+.4*var,.12,.96);
}
