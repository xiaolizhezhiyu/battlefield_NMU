shader_type spatial;
render_mode cull_disabled;
varying vec3 tint;
varying vec3 location;
void vertex(){
	vec3 p=MODEL_MATRIX[3].xyz;
	float h=clamp(UV.y,0.,1.);
	float wave=sin(TIME*1.52+p.z*1.2+p.x*.6+h*1.44)+.53*sin(TIME*.84-p.x*.7+p.z*.4);
	VERTEX.x+=h*h*(.103*wave+.164);
	VERTEX.z+=h*h*.046*sin(TIME*.76-p.z+h*2.26);
	tint=COLOR.rgb*mix(vec3(.46,.47,.36),vec3(.84,1.,.78),h);
	location=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
#include "res://art/bed_light.gdshaderinc"
void fragment(){
	ALBEDO=tint*(.83+.17*cos(UV.x*6.283));
	EMISSION=tint*(.21+.2*UV.y)+river_light(location.xz,1.4,TIME)*.28;
	ROUGHNESS=.86;
}
