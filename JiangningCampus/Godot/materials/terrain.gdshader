shader_type spatial;
uniform sampler2D color_a : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D color_b : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D relief_a : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D relief_b : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rough_a : filter_linear_mipmap,repeat_enable;
uniform sampler2D rough_b : filter_linear_mipmap,repeat_enable;
uniform sampler2D visibility_map : filter_linear_mipmap,repeat_disable;
uniform sampler2D zones : filter_linear_mipmap,repeat_disable;
uniform bool paved=false;
varying vec3 pos;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float hash(vec2 p){
	vec3 q=fract(p.xyx*vec3(0.1031,0.1030,0.0973));
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
float noise(vec2 p){
	vec2 i=floor(p), f=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash(i),hash(i+vec2(1,0)),f.x),mix(hash(i+vec2(0,1)),hash(i+1.),f.x),f.y);
}
void fragment(){
	vec2 p=pos.xz;
	vec2 map_uv=p/1280.+0.5;
	float exposure=texture(visibility_map,map_uv).r;
	float wide=noise(p*0.072);
	float patch=noise(p*0.51)*0.35+wide*0.65;
	vec2 a=p/(paved?3.6:2.5);
	vec2 b=paved?p/3.2:mat2(vec2(0.8,0.6),vec2(-0.6,0.8))*p/3.8;
	float edge=texture(zones,map_uv).r*2.;
	float blend=paved?1.-smoothstep(0.98,1.09+min(fwidth(edge),0.55),edge):smoothstep(0.33,0.78,patch);
	vec3 ca=texture(color_a,a).rgb;
	vec3 cb=texture(color_b,b).rgb;
	if(!paved){
		ca*=vec3(0.53,1.28,0.73);
		cb*=vec3(0.43,1.12,0.61);
	}else{
		cb=mix(cb,vec3(dot(cb,vec3(0.3,0.58,0.12))),0.64)*1.6;
	}
	vec2 na=texture(relief_a,a).rg*2.-1.;
	vec2 nb=texture(relief_b,b).rg*2.-1.;
	if(!paved){nb=mat2(vec2(0.8,-0.6),vec2(0.6,0.8))*nb;}
	vec2 slope=mix(na,nb,blend)*(paved?0.64:0.78);
	vec3 color=mix(ca,cb,blend)*(0.83+0.32*wide);
	if(paved){color*=1.-0.33*(1.-smoothstep(0.,0.27,edge));}
	ALBEDO=color*mix(0.65,1.,exposure);
	ROUGHNESS=clamp(mix(texture(rough_a,a).r,texture(rough_b,b).r,blend),0.46,0.99);
	AO=exposure;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(slope.x,0.,-slope.y));
}
