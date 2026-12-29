shader_type spatial;
uniform sampler2D grain:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D relief:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform bool oak=false;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float tile_hash(vec2 z){return fract(sin(dot(z,vec2(52.13,171.7)))*1824.36);}
void fragment(){
 vec2 p=wp.xz;
 vec2 grid=oak?p*vec2(.46,5.35):p/1.16;
 if(oak)grid.x+=.38*floor(grid.y);
 vec2 f=fract(grid);
 vec2 aa=max(vec2(.0001),fwidth(grid)*.8);
 vec2 edge=min(f,1.-f);
 vec2 border=1.-smoothstep(vec2(.0),aa+(oak?vec2(.002,.011):vec2(.003)),edge);
 float joint=max(border.x,border.y);
 float n=tile_hash(floor(grid));
 vec2 coord=(p+(n-.5)*.135)/(oak?2.1:3.6);
 vec3 sample_col=texture(grain,coord).rgb;
 vec3 base=oak?mix(sample_col*vec3(.85,.55,.33),vec3(.315,.178,.105),.41):mix(sample_col,vec3(.48,.475,.434),.61);
 float wear=.02*sin(.94*p.x+.56*sin(p.y))+.04*(n-.5);
 ALBEDO=base*(1.+wear)*(1.-joint*.47);
 ROUGHNESS=(oak?.47:.36)+joint*.31+wear;
 vec2 slope=(texture(relief,coord).rg-.5)*.15;
 NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(slope.x,0.,-slope.y));
}
