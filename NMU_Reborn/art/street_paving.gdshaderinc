// Distances are in world metres. Keep the relief of tiny inlays below pixel scale.
void street_finish(float along, float d, float curb, float junction, float aa,
                   float noise_value, inout vec3 asphalt, inout vec3 paving_color) {
    float micron=1.-smoothstep(.03,.16,aa);
    float fade=1.-smoothstep(.095,.39,aa);
    float walk=d-curb;
    float edge=softline(walk-.145,.12,aa);
    float margin=softline(walk-1.91,.07,aa);
    paving_color*=1.-(.29*edge+.23*margin)*fade;
    float approach=softline(junction-6.46,1.14,aa);
    float band=softline(walk-.827,.163,aa);
    float pad=softline(walk-.45,.345,aa)*approach;
    float grip=softline(fract((walk-.827)*12.)-.5,.245,min(.34,aa*10.));
    vec2 dots=fract(vec2(walk,along)*12.5)-.5;
    float dot_relief=1.-smoothstep(.21,.34,length(dots));
    float relief=mix(grip,dot_relief,approach);
    float joint=softline(fract(along*3.1)-.5,.027,min(.24,aa*3.1));
    vec3 tile=vec3(.48,.316,.116)*(.77+noise_value*.33+(.19*relief-.21*joint)*micron);
    paving_color=mix(paving_color,tile,max(band,pad)*.78*fade);
    // Concrete gutter, slotted drain and cast circular maintenance covers.
    float gutter=softline(walk+.104,.107,aa);
    float gate=softline(fract(along*.0917)-.5,.051,aa*.0917)*softline(walk+.156,.131,aa);
    float slit=softline(fract(along*6.7)-.5,.19,min(.24,aa*6.7));
    asphalt*=1.-.30*gutter;
    asphalt=mix(asphalt,vec3(.051,.048,.045)*(1.-.8*slit),gate*fade);
    vec2 q=vec2(mod(along+6.45,24.)-12.,d-(curb-1.04));
    float r=length(q);
    float cover=softline(r,.364,aa)*smoothstep(7.5,9.2,junction)*fade;
    float stamp=softline(r-.31,.013,aa)+softline(r-.117,.011,aa);
    float stud=softline(abs(q.y)-.203,.018,aa)*softline(q.x,.034,aa);
    vec2 checks=fract(vec2(q.x+q.y,q.y-q.x)*14.6)-.5;
    float mesh=softline(min(abs(checks.x),abs(checks.y)),.132,min(.19,aa*14.6));
    vec3 iron=vec3(.069,.067,.058)*(.92+.24*mesh*micron-.63*stamp-.71*stud);
    asphalt=mix(asphalt,iron,cover);
}

vec3 plaza_stone(vec2 p,float r,float aa,vec3 tex,float grain) {
    // Three sizes of stone laid in fan-shaped courses around the pole.
    float a=atan(p.y,p.x+.00001)*.159154943;
    float course=floor(r/.79);
    float count=8.*max(1.,floor((course+1.)*.523));
    float arc=a*count+.5*mod(course,2.);
    float dist=abs(fract(arc+.5)-.5)*6.28318*max(.1,r)/count;
    float seam=min(abs(fract(r/.79+.5)-.5)*.79,dist);
    float gap=softline(seam,.008,aa)*(1.-smoothstep(.035,.12,aa));
    float block=h(vec2(mod(floor(arc),count),course));
    vec3 stone=mix(vec3(.288,.285,.265),tex*vec3(.96,1.16,1.34),.29);
    stone*=.802+block*.16+grain*.15;
    float trim=max(softline(r-3.88,.27,aa),softline(r-12.62,.41,aa));
    trim=max(trim,max(softline(r-9.91,.323,aa),softline(r-15.65,.37,aa)));
    float spoke=softline(sin(a*25.13274)*r,.15,aa)*smoothstep(3.84,4.39,r)*(1.-smoothstep(12.6,12.85,r));
    float inset=softline(r-2.05,1.74,aa);
    vec3 basalt=vec3(.077,.107,.119)*(.97+.125*block);
    stone=mix(stone,basalt,max(max(trim,spoke),inset*.88));
    float metal=max(softline(r-4.17,.034,aa),softline(r-12.61,.033,aa));
    metal=max(metal,softline(r-9.91,.047,aa));
    float tick=softline(sin(a*100.53096)*r,.173,aa)*softline(r-12.62,.243,aa);
    stone=mix(stone,vec3(.477,.304,.108),max(metal,tick)*.88);
    return stone*(1.-.39*gap);
}
