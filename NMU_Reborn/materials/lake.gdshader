shader_type spatial;
render_mode unshaded, cull_disabled;

uniform sampler2D shore_distance : filter_linear_mipmap, repeat_disable;
uniform sampler2D reflected_scene : source_color,filter_linear, repeat_disable;
uniform bool has_reflection = false;
uniform vec4 swimmer = vec4(0.0);
uniform vec4 shallows : source_color = vec4(0.39, 0.54, 0.45, 1.0);
uniform vec4 open_water : source_color = vec4(0.13, 0.32, 0.34, 1.0);
uniform vec4 sky : source_color = vec4(0.67, 0.80, 0.87, 1.0);
varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float rand(vec2 v){
	vec3 p=fract(v.xyx*vec3(0.103,0.097,0.118));
	p+=dot(p,p.yzx+32.1);
	return fract((p.x+p.y)*p.z);
}
float ripple(vec2 p){
	vec2 i=floor(p),f=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(rand(i),rand(i+vec2(1.,0.)),f.x),mix(rand(i+vec2(0.,1.)),rand(i+1.),f.x),f.y);
}
void fragment() {
	vec2 p = world_pos.xz;
	float depth_tint = texture(shore_distance, (p + 640.0) / 1280.0).r;
	float bend = sin(p.x * 0.17 + p.y * 0.09 + TIME * 0.23) + sin(p.y * 0.28 - TIME * 0.17);
	float drift=ripple(p*0.82+vec2(TIME*0.23,0.12*TIME));
	bend+=drift*0.82;
	float phase = dot(p, vec2(0.78, 0.31)) + 1.2 * TIME + 1.9 * bend;
	float cross_wave = dot(p, vec2(-0.47, 1.05)) - 0.84 * TIME - 1.2 * bend;
	float capillary = dot(p, vec2(3.2, 2.4)) + 1.5 * sin(cross_wave) + 2.2 * TIME;
	float detail = 1.0 - smoothstep(0.1, 1.0, fwidth(capillary));
	vec2 slope = 0.064 * vec2(0.78, 0.31) * cos(phase)
		+ 0.037 * vec2(-0.47, 1.05) * cos(cross_wave)
		+ detail * 0.016 * vec2(3.2, 2.4) * cos(capillary);
	slope += vec2(0.045,0.022)*cos(dot(p,vec2(8.1,5.4))+bend*3.+2.5*TIME)*detail;
	slope += vec2(0.018,-0.035)*cos(dot(p,vec2(5.2,-13.4))+cross_wave*2.-3.4*TIME)*detail;
	vec2 small=p*vec2(2.7,6.8)+vec2(-0.42,0.91)*TIME;
	slope=slope*0.58+0.126*(vec2(ripple(small),ripple(small.yx+drift))-0.5)*detail;
	vec2 rel=p-swimmer.xy;
	float radius=length(rel);
	float concentric=cos(radius*12.0-swimmer.w*5.2+drift*.7);
	slope+=rel/max(.08,radius)*concentric*(1.-smoothstep(.36,2.8,radius))*swimmer.z*.17;
	vec3 n = normalize(vec3(-slope.x, 1.0, -slope.y));
	vec3 eye = normalize(CAMERA_POSITION_WORLD - world_pos);
	vec3 reflection = reflect(-eye, n);
	float fresnel = 0.045 + 0.81 * pow(1.0 - clamp(dot(eye, n), 0.0, 1.0), 4.0);
	float glint = pow(max(dot(reflection, normalize(vec3(-0.326, 0.788, 0.522))), 0.0), 110.0);
	vec3 water = mix(shallows.rgb, open_water.rgb, depth_tint);
	water *= 0.81 + 0.035 * sin(phase + sin(cross_wave));
	vec3 reflected = sky.rgb * (0.82 + 0.18 * max(reflection.y, 0.0));
	if (has_reflection) {
		vec2 mirror_uv = vec2(1.0 - SCREEN_UV.x, SCREEN_UV.y) + slope * 0.082;
		reflected = texture(reflected_scene, clamp(mirror_uv, vec2(0.002), vec2(0.998))).rgb;
	}
	ALBEDO = mix(water, reflected, fresnel)
		+ vec3(0.54, 0.49, 0.38) * glint;
	if (CAMERA_POSITION_WORLD.y < world_pos.y) {
		float light_ripples = 0.065 * sin(phase + 1.2 * sin(cross_wave))
			+ 0.023 * detail * sin(capillary);
		ALBEDO = mix(vec3(0.10, 0.25, 0.20), sky.rgb, clamp(dot(eye, -n), 0.0, 1.0) * 0.65)
			+ vec3(0.56, 0.83, 0.72) * light_ripples;
	}
}
