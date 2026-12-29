shader_type spatial;
uniform sampler2D lawn:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D dirt:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D road:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D path:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D bank:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D nd:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D nr:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D np:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
varying vec3 w;
void vertex(){w=VERTEX;}
float h(vec2 p){vec3 a=fract(p.xyx*vec3(.113,.151,.153));a+=dot(a,a.yzx+33.);return fract((a.x+a.y)*a.z);}
float fb(vec2 p){vec2 a=floor(p),s=smoothstep(vec2(0),vec2(1),fract(p));return mix(mix(h(a),h(a+vec2(1,0)),s.x),mix(h(a+vec2(0,1)),h(a+1.),s.x),s.y);}
float softline(float d,float half_size,float aa){
 return 1.-smoothstep(half_size-aa,half_size+aa,abs(d));
}
#include "res://art/weather_ground.gdshaderinc"
#include "res://art/bed_light.gdshaderinc"
#include "res://art/street_paving.gdshaderinc"
void fragment(){
 vec2 p=w.xz;
 float u=abs(p.x),v=abs(p.y);
 float side=min(u,abs(u-82.));
 float row=abs(v-42.);
 float d=min(side,row);
 float junction=max(side,row);
 float along=side<row?p.y:p.x;
 float across=side<row?p.x-82.*clamp(round(p.x/82.),-1.,1.):p.y-sign(p.y)*42.;
 float aa=clamp(length(fwidth(p))*.36,.007,.35);
 float field=fb(p*.091)*.68+fb(p*.57)*.32;
 float grass=smoothstep(6.4,6.65,d+field*.27);
 float paving=smoothstep(4.14-aa,4.14+aa,d);
 float outside=smoothstep(9.2,9.6,junction);
 float k=softline(d-3.85,.052,aa)*smoothstep(7.8,8.1,junction);
 float stripe=softline(d,.057,aa)*smoothstep(.36,.42,fract(along/5.))*outside;
 float blocks=softline(fract((across+.11)/.82)-.5,.274,min(.27,aa*1.2));
 float zebra=blocks*softline(junction-6.18,1.41,aa)*softline(d,3.83,aa);
 float stop_bar=softline(junction-8.55,.142,aa)*softline(d-1.99,1.75,aa);
 float wear=clamp(.44+field*.49+fb(p*7.3)*.14,.3,.97);
 vec3 wheel=texture(road,p/4.).rgb*.73;
 wheel*=1.-.086*softline(abs(d-1.94)-.79,.34,.28);
 vec3 asphalt=mix(wheel,vec3(.72,.48,.113),stripe*wear);
 asphalt=mix(asphalt,vec3(.72,.71,.62),max(max(k,zebra),stop_bar)*wear);
 float puddle=1.-smoothstep(.25,.35,field);
 vec3 paving_color=texture(path,p/3.).rgb*1.22;
 street_finish(along,d,4.14,junction,aa,field,asphalt,paving_color);
 float expansion=softline(abs(p.y)-17.4,.064,aa)*(1.-smoothstep(5.95,6.34,side));
 asphalt*=1.-.56*expansion;
 paving_color*=1.-.39*expansion;
 vec3 base=mix(asphalt,paving_color,paving);
 vec3 l=mix(texture(lawn,p/2.8).rgb*vec3(.68,.94,.49),texture(dirt,p/2.5).rgb,smoothstep(.53,.78,field));
 l=mix(texture(bank,p/3.).rgb,l,smoothstep(-.82,-.31,w.y+field*.21));
 l*=mix(.46,1.,smoothstep(-1.1,-.65,w.y));
 vec2 a=mix(texture(nr,p/4.).xy,texture(np,p/3.).xy,paving);
 vec2 b=texture(nd,p/2.5).xy;
 vec2 rel=(mix(a,b,grass)-.5)*1.1;
 ALBEDO=mix(base*(1.-puddle*.22),l,grass)*(.82+field*.32);
 ROUGHNESS=mix(mix(.67,.275,puddle),.91,grass);
 wet_surface(p,field,grass,distance(CAMERA_POSITION_WORLD,w),ALBEDO,ROUGHNESS,rel);
 if (w.y < -1.05) {
   float depth=-1.05-w.y;
   ALBEDO=mix(ALBEDO,texture(bank,p*.47).rgb*vec3(.43,.62,.49),smoothstep(.0,.45,depth));
   EMISSION=river_light(p,depth,TIME)*(1.-shower*.56);
 }
 NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(rel.x,0.,-rel.y));
}
