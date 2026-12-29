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
 float x=abs(p.x),z=abs(p.y);
 float road_x=min(abs(p.x-8.),min(abs(x-132.),min(abs(p.x-33.),abs(p.x+42.))));
 float road_z=min(abs(z-42.),abs(z-102.));
 float d=min(road_x,road_z);
 float circle=length(p-vec2(8.,0.));
 float field=fb(p*.091)*.68+fb(p*.57)*.32;
 float path_d=min(abs(z-28.),abs(x-124.));
 path_d=min(path_d,abs(p.y)+max(0.,x-42.));
 path_d=min(path_d,abs(p.x+82.)+max(0.,abs(p.y-42.)-20.));
 float aa=clamp(length(fwidth(p))*.36,.007,.35);
 float junction=max(road_x,road_z);
 float along=road_x<road_z?p.y:p.x;
 float outside=smoothstep(7.9,8.3,junction);
 float stripe=softline(d,.053,aa)*smoothstep(.38,.46,fract(along/5.))*outside;
 float k=softline(d-3.27,.052,aa)*smoothstep(7.03,7.38,junction);
 vec3 asphalt=texture(road,p/3.7).rgb*.66;
 asphalt*=1.-.093*softline(abs(d-1.75)-.71,.29,.27);
 float crossmark=softline(junction-5.4,1.21,aa)*softline(d,3.24,aa);
 crossmark*=softline(fract((d+.374)/.747)-.5,.257,min(.29,aa*1.3));
 float stop_bar=softline(junction-7.35,.135,aa)*softline(d-1.74,1.61,aa);
 float wear=clamp(.4+field*.53+fb(p*7.3)*.186,.25,.98);
 asphalt=mix(asphalt,vec3(.72,.495,.14),stripe*wear);
 asphalt=mix(asphalt,vec3(.74,.73,.65),max(max(k,crossmark),stop_bar)*wear);
 float puddle=(1.-smoothstep(.22,.34,field))*smoothstep(16.8,18.2,circle);
 float grass=smoothstep(5.55,5.78,d+.22*field)*smoothstep(18.,18.2,circle)*smoothstep(1.97,2.18,path_d)*smoothstep(-.70,-.16,w.y);
 float paving=mix(smoothstep(3.48,3.57,d),1.,1.-smoothstep(17.7,18.0,circle));
 vec3 paving_color=texture(path,p/3.).rgb*vec3(1.18,1.24,1.34);
 vec3 clean_stone=paving_color;
 street_finish(along,d,3.52,junction,aa,field,asphalt,paving_color);
 if(circle<18.15){
   vec3 plaza=plaza_stone(p-vec2(8.,0.),circle,aa,clean_stone,field);
   paving_color=mix(plaza,paving_color,smoothstep(17.57,18.15,circle));
 }
 vec3 base=mix(asphalt,paving_color,paving);
 vec3 l=mix(texture(lawn,p/2.9).rgb*vec3(.59,.96,.48),texture(dirt,p/2.67).rgb,smoothstep(.55,.75,field));
 vec2 a=mix(texture(nr,p/3.7).xy,texture(np,p/3.).xy,paving);
 vec2 b=texture(nd,p/2.5).xy;
 vec2 rel=(mix(a,b,grass)-.5)*mix(.39,1.1,smoothstep(16.8,18.2,circle));
 ALBEDO=mix(texture(bank,p/2.4).rgb*.76,mix(base*(1.-puddle*.22),l,grass),smoothstep(-.82,-.15,w.y))*(.8+field*.37);
 ROUGHNESS=mix(mix(.67,.27,puddle),.9,grass);
 wet_surface(p,field,grass,distance(CAMERA_POSITION_WORLD,w),ALBEDO,ROUGHNESS,rel);
 if (w.y < -1.05) {
   float depth=-1.05-w.y;
   ALBEDO=mix(ALBEDO,texture(bank,p*.47).rgb*vec3(.43,.62,.49),smoothstep(.0,.45,depth));
   EMISSION=river_light(p,depth,TIME)*(1.-shower*.56);
 }
 NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*vec3(rel.x,0.,-rel.y));
}
