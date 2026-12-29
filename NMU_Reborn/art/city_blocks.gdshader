shader_type spatial;
varying vec3 p;
varying vec3 n;
varying vec3 tint;
varying float height_frac;
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	tint=COLOR.rgb*vec3(.53,.61,.66);
	height_frac=VERTEX.y+.5;
}
void fragment(){
	vec2 uv=vec2(dot(p,abs(n.z)>.65?vec3(.988771,0.,-.149438):vec3(.149438,0.,.988771)),p.y);
	vec2 q=abs(fract(uv/vec2(3.5,3.35))-.5);
	float shadow=1.-smoothstep(.30,.4,q.x);
	float detail=1.-smoothstep(.26,.56,length(fwidth(uv/vec2(3.5,3.35))));
	float pane=mix(.40,shadow*(1.-smoothstep(.245,.32,q.y)),detail);
	vec3 facade=mix(tint,vec3(.047,.074,.092),pane*.83)*(.57+.43*smoothstep(0.,.55,height_frac));
	float fade=smoothstep(690.,1790.,length(p.xz));
	ALBEDO=mix(abs(n.y)>.6?tint*.68:facade,vec3(.119,.153,.173),fade*.71);
	ROUGHNESS=.89;
}
