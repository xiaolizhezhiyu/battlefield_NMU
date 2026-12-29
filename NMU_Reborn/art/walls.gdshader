shader_type spatial;
uniform sampler2D tex:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D relief:hint_normal,repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec3 tint=vec3(1.);
uniform float scale_uv=3.;
uniform bool glazing=false;
varying vec3 p; varying vec3 n;
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;n=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
 vec2 uv=abs(n.y)>.65?p.xz:vec2(abs(n.z)>.6?p.x:p.z,-p.y);
 if(glazing){
  vec2 t=uv/vec2(1.65,3.75);
  float r=fract(sin(dot(floor(t),vec2(15.321,87.17)))*4573.);
  vec2 q=abs(fract(t)-.5);
  float frame=smoothstep(.466,.485,max(q.x,q.y));
  float blind=step(.74,r)*smoothstep(.45,.47,fract(t.y));
  ALBEDO=mix(mix(vec3(.018,.042,.061)*(.68+.75*r),vec3(.24,.19,.12),blind),vec3(.031),frame);
  METALLIC=.66-frame*.26;
  ROUGHNESS=.12+frame*.47;
  EMISSION=vec3(1.,.5,.19)*smoothstep(.89,.98,r)*(.21+.34*blind)*(1.-frame);
 }else{
  vec2 q=uv/scale_uv;
  vec2 j=abs(fract(uv/vec2(1.24,.62))-.5);
  float seam=smoothstep(.481,.5,max(j.x,j.y))*(1.-smoothstep(.01,.24,length(fwidth(uv))));
  ALBEDO=texture(tex,q).rgb*tint*(1.-.25*seam);
  ROUGHNESS=.78;
  vec2 b=texture(relief,q).xy-.5;
  vec3 tangent=abs(n.z)>.6?vec3(1.,0.,0.):vec3(0.,0.,1.);
  NORMAL=normalize(NORMAL+mat3(VIEW_MATRIX)*(tangent*b.x+vec3(0.,b.y,0.))*.52);
 }
}
