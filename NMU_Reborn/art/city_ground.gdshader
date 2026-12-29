shader_type spatial;
render_mode cull_disabled;
varying vec3 p;
float hash(vec2 x){
	vec3 a=fract(x.xyx*vec3(.1031,.1030,.0973));
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float noise(vec2 x){
	vec2 i=floor(x),f=smoothstep(vec2(0.),vec2(1.),fract(x));
	return mix(mix(hash(i),hash(i+vec2(1.,0.)),f.x),mix(hash(i+vec2(0.,1.)),hash(i+1.),f.x),f.y);
}
void vertex(){p=VERTEX;}
void fragment(){
	vec2 x=p.xz;
	float d=length(x);
	float distant=smoothstep(1330.,1800.,d);
	vec2 a=mat2(vec2(.988771,.149438),vec2(-.149438,.988771))*x;
	vec2 block=vec2(182.,155.);
	vec2 b=abs(mod(a,block)-block*.5);
	float edge=min(b.x,b.y);
	float broad=noise(a/175.);
	float grain=.55*noise(a*.038)+.45*noise(a*.152);
	float plot=hash(floor(a/block+.5));
	vec3 grass=mix(vec3(.039,.068,.042),vec3(.123,.15,.067),.3*grain+.7*broad);
	vec3 lots=mix(vec3(.139,.13,.104),vec3(.213,.212,.19),plot);
	vec3 city=mix(lots,grass,smoothstep(.32,.7,grain)*.87);
	float lane=1.-smoothstep(.5,1.8,abs(edge-7.));
	vec3 street=mix(vec3(.057,.064,.065),vec3(.29,.275,.226),.6*lane);
	city=mix(street,city,smoothstep(9.,11.,edge));
	city=mix(city,grass,smoothstep(1280.,1450.,d));
	ALBEDO=mix(city*.69,vec3(.076,.116,.096)*(.72+.56*broad+.28*grain),distant);
	ROUGHNESS=.94;
}
