shader_type spatial;
#include "res://art/bed_light.gdshaderinc"

uniform sampler2D bank_color : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D bank_normal : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D bank_rough : filter_linear_mipmap,repeat_enable;
varying vec3 world_pos;
void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
float hash(vec2 p) {
	return fract(sin(dot(p, vec2(43.15, 29.53))) * 1957.1);
}
void fragment() {
	vec2 cells = world_pos.xz * 19.0;
	float grains = hash(floor(cells));
	float visible_grains = 1.0 - smoothstep(0.2, 1.2, max(fwidth(cells.x), fwidth(cells.y)));
	float sediment = sin(world_pos.x * 1.8 + sin(world_pos.z * 2.4)) * cos(world_pos.z * 1.57);
	float shore = smoothstep(-1.0, 0.0, world_pos.y);
	float light_ribbons = pow(max(sin(world_pos.x * 4.2 + cos(world_pos.z * 3.6 + TIME) * 1.8 + TIME * 0.7), 0.0), 9.0);
	float light_patches = 0.5 + 0.5 * sin(world_pos.z * 4.8 - TIME);
	ALBEDO = mix(vec3(0.18, 0.19, 0.12), vec3(0.43, 0.38, 0.23), shore)
		* (1.0 + 0.17 * sediment + 0.35 * (grains - 0.5) * visible_grains);
	EMISSION = vec3(0.23, 0.37, 0.23) * light_ribbons * light_patches * 0.23;
	if(world_pos.y<-.32) EMISSION+=river_light(world_pos.xz,-.32-world_pos.y,TIME)*.8;
	vec2 uv=world_pos.xz/2.5;
	float wet=1.-smoothstep(-0.32,-0.10,world_pos.y+0.04*sediment);
	vec3 bank=texture(bank_color,uv).rgb*mix(vec3(0.90,0.96,0.84),vec3(0.39,0.46,0.38),wet);
	ALBEDO=mix(bank,ALBEDO*0.58,0.06+0.41*(1.-shore));
	vec2 n=texture(bank_normal,uv).rg*2.-1.;
	NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(n.x,0.,-n.y)*0.72);
	ROUGHNESS=mix(texture(bank_rough,uv).r,0.34,0.76*wet);
}
