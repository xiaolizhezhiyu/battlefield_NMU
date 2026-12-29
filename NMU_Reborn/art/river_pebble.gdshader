shader_type spatial;
uniform sampler2D stone:source_color, repeat_enable,filter_linear_mipmap;
varying vec3 loc;
varying vec3 tint;
#include "res://art/bed_light.gdshaderinc"
void vertex(){
	VERTEX*=1.+.135*sin(5.9*VERTEX.z+2.53*VERTEX.x)*cos(3.2*VERTEX.y+VERTEX.z);
	loc=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	tint=COLOR.rgb;
}
void fragment(){
	vec3 rock=texture(stone,loc.xz*.55+loc.y*vec2(.14,.21)).rgb;
	ALBEDO=(rock*.64+vec3(.084,.102,.075))*tint;
	EMISSION=river_light(loc.xz,1.8,TIME)*.46;
	ROUGHNESS=.72;
}
