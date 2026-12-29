shader_type spatial;
render_mode cull_disabled;
uniform vec3 color:source_color;
void vertex(){
 VERTEX.z+=UV.x*(.32*sin(TIME*4.-UV.x*6.3)+.1*sin(9.*UV.y+TIME*3.-UV.x*10.));
 VERTEX.y+=UV.x*(.11*cos(TIME*3.-UV.x*5.)-.27);
}
void fragment(){
 vec2 p=abs(UV-.5);
 float mark=1.-smoothstep(.018,.028,abs(p.x*.9+p.y*.58-.143));
 ALBEDO=mix(color,vec3(.87),max(mark,step(.89,UV.x)*step(UV.x,.922)));
 EMISSION=ALBEDO*.24;
 ROUGHNESS=.82;
}
