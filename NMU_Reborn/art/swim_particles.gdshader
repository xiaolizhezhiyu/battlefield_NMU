shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
uniform int effect = 0;
uniform float surface_y = -1.05;
uniform float age = 0.0;
uniform vec3 source_position;
varying float opacity;
varying float bubble;
void vertex() {
	vec4 s = INSTANCE_CUSTOM;
	vec3 center = MODEL_MATRIX[3].xyz;
	float radius = .014;
	opacity = .22;
	bubble = 0.;
	if(effect == 1){
		float t = max(age - s.w*.12,0.);
		float a = s.x * 6.2831853;
		float r = .16 + s.z*.2 + t*(.8+s.z*1.87);
		center.xz += vec2(cos(a),sin(a))*r;
		center.y += t*(1.3+2.48*s.y-5.55*t);
		radius = .023+s.w*.046;
		opacity = smoothstep(.0,.05,t)*smoothstep(.0,.11,center.y-surface_y)*.7;
	} else if (s.w<.124) {
		float t = fract(age*(.54+.28*s.y)+s.z);
		float a = s.x*6.2831853;
		center = source_position + vec3(cos(a)*(.22+t*.28),.04+t*1.5,sin(a)*(.22+t*.28));
		center.xz += .04*vec2(sin(11.*t+a),cos(15.*t+a));
		radius = mix(.012,.041,s.y);
		opacity = .57*smoothstep(0.,.12,t)*(1.-smoothstep(.74,1.,t));
		bubble = 1.;
	} else {
		vec3 period = vec3(13.,4.,13.);
		vec3 drift = vec3(.07*age,age*(.028+.073*s.w),.032*age);
		vec3 offset = mod(s.xyz*period+drift-center+period*.5,period)-period*.5;
		center += offset;
		radius = .006+.015*s.w*s.w;
		opacity = .28*smoothstep(.2,.65,length(offset))*(1.-smoothstep(4.,6.3,length(offset)));
	}
	if(effect==0) opacity*=1.-smoothstep(surface_y-.1,surface_y,center.y);
	vec3 view = (VIEW_MATRIX*vec4(center,1.)).xyz;
	view.xy+=VERTEX.xy*radius;
	POSITION=PROJECTION_MATRIX*vec4(view,1.);
}
void fragment(){
	vec2 p=UV*2.-1.;
	float r=length(p);
	float rim=1.-smoothstep(.68,1.,r);
	float gleam=1.-smoothstep(.1,.36,length(p-vec2(-.3,-.4)));
	ALBEDO=mix(vec3(.64,.86,.82),vec3(.98,.995,1.),bubble*gleam);
	ALPHA=opacity*rim*mix(1.,.15+smoothstep(.38,.71,r)+gleam,bubble);
}
