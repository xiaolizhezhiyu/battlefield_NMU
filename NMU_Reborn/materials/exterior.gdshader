shader_type spatial;

uniform vec4 base_tint : source_color = vec4(0.8, 0.8, 0.78, 1.0);
uniform bool glazed = false;
uniform bool rooftop = false;
uniform float stone_scale = 1.0;
uniform sampler2D stone_surface : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stone_relief : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 world_pos;
varying vec3 world_normal;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

// Subpixel joints fade out in distant views.
float joint(float coord, float spacing, float half_width) {
	float d = abs(fract(coord / spacing + 0.5) - 0.5) * spacing;
	float footprint = max(fwidth(coord), 0.001);
	return (1.0 - smoothstep(half_width, half_width + footprint, d))
		* (1.0 - smoothstep(half_width, 0.35 * spacing, footprint));
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float texture_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	vec2 w = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), w.x),
		mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0)), w.x), w.y);
}

void fragment() {
	vec3 n = normalize(world_normal);
	vec2 uv = world_pos.xz;
	if (abs(n.y) < 0.8) {
		vec3 horizontal = normalize(cross(vec3(0.0, 1.0, 0.0), n));
		uv = vec2(dot(world_pos, horizontal), world_pos.y);
	}
	vec3 tint = base_tint.rgb;
	if (glazed) {
		float frame = max(joint(uv.x, 1.42, 0.019), joint(uv.y, 1.85, 0.018));
		float seal = max(joint(uv.x, 1.42, 0.035), joint(uv.y, 1.85, 0.029));
		vec2 tile = uv/vec2(1.42,1.85);
		vec2 window = fract(tile);
		float pane = hash(floor(tile));
		float room = hash(floor(tile*0.5));
		vec3 eye = normalize(CAMERA_POSITION_WORLD-world_pos);
		vec3 tangent = normalize(cross(vec3(0.,1.,0.),n)+vec3(0.0001,0.,0.));
		vec2 offset = vec2(dot(eye,tangent),eye.y)/max(abs(dot(eye,n)),0.18);
		vec2 inner = fract(tile*0.5)-0.5-offset*0.28;
		float alcove = smoothstep(0.38,0.51,max(abs(inner.x),abs(inner.y)));
		float shade = smoothstep(0.55+0.45*room,0.57+0.45*room,window.y);
		float curtain = (1.-smoothstep(0.14,0.18,window.x))*step(0.68,room);
		float fold = 0.8+0.2*sin(uv.x*52.);
		float detail = 1.-smoothstep(0.025,0.21,length(fwidth(tile)));
		vec3 r = reflect(normalize(world_pos - CAMERA_POSITION_WORLD), n);
		float horizon = smoothstep(-0.15, 0.55, r.y + 0.045 * sin(8.0 * r.x));
		float blinds = 0.5 + 0.5 * sin(uv.y * 168.0);
		float blind_visibility = step(0.66, pane) * (1.0 - smoothstep(0.7, 3.0, fwidth(uv.y * 168.0)));
		tint *= 0.19 + 0.35*room + 0.18*pane + 0.10*alcove;
		tint = mix(tint,vec3(0.41,0.38,0.33),detail*max(0.58*shade,0.65*curtain*fold));
		tint += vec3(0.08,0.075,0.062)*blinds*blind_visibility;
		tint *= 0.72+0.28*smoothstep(0.,0.13,1.-window.y);
		float fresnel = pow(1.0 - abs(dot(normalize(CAMERA_POSITION_WORLD - world_pos), n)), 3.0);
		tint = mix(tint, vec3(0.51, 0.67, 0.75), (0.15 + fresnel * 0.47) * horizon);
		ALBEDO = mix(mix(tint,tint*0.18,seal),vec3(0.055,0.067,0.078),frame);
		METALLIC = mix(0.27,0.58,frame);
		SPECULAR = 0.38;
		ROUGHNESS = mix(0.28, 0.61, seal);
	} else {
		vec2 module_size = rooftop ? vec2(3.0, 1.2) : vec2(1.15, 0.58) * stone_scale;
		float row = floor(uv.y / module_size.y + 0.5);
		vec2 panel_uv = vec2(uv.x + mod(row, 2.0) * module_size.x * 0.5, uv.y);
		float seam = max(joint(panel_uv.x, module_size.x, 0.008), joint(uv.y, module_size.y, 0.006));
		float panel = hash(floor(panel_uv / module_size + 0.5));
		vec2 grain_uv = uv * 87.0;
		float grain_visibility = 1.0 - smoothstep(0.23, 0.95, length(fwidth(grain_uv)));
		float grain = (texture_noise(grain_uv) - 0.5) * grain_visibility;
		float mineral = texture_noise(uv * 8.3) - 0.5;
		float streak = texture_noise(uv * vec2(4.1, 0.29));
		ALBEDO = tint * (0.98 + 0.11 * (panel - 0.5) + 0.13 * mineral + 0.31 * grain - 0.20 * seam - 0.075 * streak);
		vec2 mineral_uv=uv/3.72;
		vec3 surface=texture(stone_surface,mineral_uv).rgb;
		ALBEDO*=mix(vec3(0.83),vec3(1.18),clamp(surface*1.38,vec3(0.),vec3(1.)));
		vec2 pores=texture(stone_relief,mineral_uv).rg-0.5;
		vec3 facing=normalize(cross(vec3(0.,1.,0.),n)+vec3(0.0001,0.,0.));
		NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*(facing*pores.x+vec3(0.,pores.y,0.))*.32);
		ROUGHNESS = clamp(0.78 + 0.17 * mineral + 0.25 * seam, 0.60, 0.98);
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		vec3 gradient = cross(dy, NORMAL) * dFdx(grain) + cross(NORMAL, dx) * dFdy(grain);
		float area = dot(dx, cross(dy, NORMAL));
		NORMAL = normalize(NORMAL - sign(area) * gradient * (0.0011 / max(abs(area), 0.000001)));
	}
}
