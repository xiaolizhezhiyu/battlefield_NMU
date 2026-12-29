// Opaque water retains the environment's SSR, depth occlusion and fog. The
// optical depth comes from the river bed rather than a screen-space copy.
uniform sampler2D waves : hint_normal,repeat_enable,filter_linear_mipmap;
uniform vec4 swimmer = vec4(0.0); // world XZ, disturbance strength, elapsed seconds
uniform float shower = 0.0;
varying vec3 wp;

float water_hash(vec2 p) {
    vec3 a=fract(p.xyx*vec3(.1291,.1337,.1031));
    a+=dot(a,a.yzx+31.27);
    return fract((a.x+a.y)*a.z);
}
float water_noise(vec2 p) {
    vec2 b=floor(p);
    vec2 q=smoothstep(vec2(0.),vec2(1.),fract(p));
    return mix(mix(water_hash(b),water_hash(b+vec2(1.,0.)),q.x),
               mix(water_hash(b+vec2(0.,1.)),water_hash(b+1.),q.x),q.y);
}

void vertex() {
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment(){
    vec2 p=wp.xz;
    vec3 view=CAMERA_POSITION_WORLD-wp;
    float distance_m=length(view);
    view/=max(.0001,distance_m);
    float t=TIME;
    float far_fade=1.-smoothstep(17.,83.,distance_m);
    float footprint=length(fwidth(p));
    float detail=1.-smoothstep(.035,.28,footprint);
    vec2 depth_pair=bed_profile(p);
    float depth=depth_pair.x;
    float along=depth_pair.y;
    float shore=1.-smoothstep(.04,1.53,depth);
    vec2 a=texture(waves,p*vec2(.055,.089)+vec2(.009,-.004)*t).rg-.5;
    vec2 b=texture(waves,p.yx*vec2(.33,.11)+vec2(-.021,.018)*t+a*.041).gr-.5;
    vec2 c=texture(waves,p*vec2(.34,.81)+vec2(.021,.049)*t+b*.045).rg-.5;
    float gust=water_noise(p*.61+vec2(-.089,.17)*t);
    float crest=dot(p,vec2(1.84,3.37)) + 5.6*gust + .74*sin(dot(p,vec2(.71,-.55))+.43*t) - 1.91*t;
    float cross_sea=dot(p,vec2(5.66,-2.1)) - 4.13*gust + .61*sin(dot(p,vec2(.72,1.2))-t*1.01) + 2.42*t;
    vec2 tilt=vec2(.49,.875)*(.012*sin(crest)+.008*sin(crest*2.1));
    tilt+=vec2(.934,-.361)*(.011*sin(cross_sea));
    tilt+=(a*.163+b*.21+c*.108*detail)*(1.+shower*.31);
    tilt*=mix(.31,1.,far_fade)*(1.-.31*shore);
    float wake=0.;
    float splash=0.;
    vec2 delta=p-swimmer.xy;
    float radius=length(delta);
    if(swimmer.z>.001 && radius<3.65) {
        // A continuous train of ripples leaves the swimmer, separating as
        // it expands. All contributions vanish smoothly at the outer radius.
        vec2 dir=delta/max(.001,radius);
        float amp=swimmer.z*smoothstep(.106,.34,radius)*(1.-smoothstep(.44,3.61,radius));
        float bend=dot(a,vec2(.64,.39))+.028*sin(8.*dot(p,vec2(.87,.54))+swimmer.w);
        bend+=.215*(gust-.5)+.19*dir.x*dir.y;
        amp*=.59+.41*smoothstep(.14,.92,gust+dir.x*dir.y*.46);
        float pulse=12.5*log(1.+1.83*max(.01,radius+bend*.35))-swimmer.w*7.18;
        float train=.73*sin(pulse)+.29*sin(2.*pulse+.49);
        float fine=sin(27.8*radius-11.03*swimmer.w+4.*bend);
        tilt+=dir*(train*.116+fine*.021*detail)*amp;
        wake=amp*(smoothstep(.09,.98,train)*.59+smoothstep(.29,1.,fine)*.14);
    }
    if(shower>.002 && distance_m<24. && detail>.001) {
        // Variable drop times and positions in a rotated grid keep every
        // complete ring inside a single cell. No neighbour texture lookups.
        vec2 g=mat2(vec2(.8,.6),vec2(-.6,.8))*p*2.31;
        vec2 id=floor(g);
        float seed=water_hash(id);
        float clock=t*(1.83+seed*.67)+seed*19.;
        float age=min(1.,fract(clock)*(1.08+.93*seed));
        vec2 offset=vec2(water_hash(id+floor(clock)),water_hash(id.yx-floor(clock)+27.));
        vec2 q=fract(g)-.5-(offset-.5)*.31;
        float r=length(q)+.047*b.x;
        float wave=r-age*.292;
        float fade=detail*(1.-smoothstep(8.,24.,distance_m))*(1.-age)*smoothstep(.02,.13,age);
        float ring=sin(61.*wave)*(1.-smoothstep(.004,.089,abs(wave)))*shower*fade;
        tilt+=vec2(dot(q,vec2(.8,.6)),dot(q,vec2(-.6,.8)))*(.146*ring/max(.004,r));
        splash=max(ring,0.);
    }
    vec3 n=normalize(vec3(tilt.x,1.,tilt.y));
    float incidence=clamp(abs(dot(view,n)),0.,1.);
    float grazing=pow(1.-incidence,4.);
    float sparkle=clamp(1.8*length(tilt),0.,.32);
    if(CAMERA_POSITION_WORLD.y<wp.y){
        // Refraction through a moving surface: the clear sky occupies
        // Snell's window and the grazing region reflects the dark water.
        float horizon=smoothstep(.618,.72,incidence);
        float out_y=sqrt(max(.0,1.-1.777*(1.-incidence*incidence)));
        vec3 air=refract(view,n,1.333);
        float sun=clamp(dot(-air,normalize(vec3(.57,.63,.527))),0.,1.);
        float caustic=1.-smoothstep(.0,.026,abs(tilt.x+.64*tilt.y-.012));
        float streaks=clamp(.5+2.1*(a.g+b.x)+.19*sin(crest+3.*tilt.y),0.,1.);
        vec3 window=mix(vec3(.225,.412,.397),vec3(.102,.319,.427),out_y);
        window+=vec3(.71,.663,.456)*(pow(sun,78.)*.86+pow(sun,10.)*.19);
        window*=.61+.25*streaks+.21*caustic;
        vec3 mirror=vec3(.009,.068,.078)*(.64+streaks*.54+sparkle);
        vec3 beam=vec3(.019,.081,.086)*(caustic*.23+streaks*.37+sparkle);
        EMISSION=(mix(mirror,window,horizon)+beam+vec3(.047,.087,.078)*(wake+splash))*(1.-.25*shower);
        ALBEDO=vec3(.001,.003,.004);
        METALLIC=0.;
        ROUGHNESS=.99;
        SPECULAR=0.;
        NORMAL=mat3(VIEW_MATRIX)*(-n);
    } else {
        // Depth-dependent attenuation and refracted silty bed in the shallows.
        vec2 floor_uv=p-(view.xz*.42+tilt*.67)*min(1.16,depth);
        float silt=water_noise(floor_uv*vec2(1.24,1.45))*.7+.3*water_noise(floor_uv*4.8);
        float absorption=exp(-depth*(1.39+.88*grazing));
        float caustic=1.-smoothstep(.005,.027,abs(tilt.x+.61*tilt.y));
        float surf=depth+.035*sin(3.9*along-1.67*t)+.091*b.y;
        float edge=(1.-smoothstep(.025,.175,surf))*(.33+.51*silt);
        vec3 bottom=mix(vec3(.072,.103,.065),vec3(.247,.238,.147),silt);
        bottom*=.83+.24*caustic+.14*a.x;
        vec3 deep=mix(vec3(.009,.055,.067),vec3(.025,.104,.103),.29+.28*silt+sparkle);
        vec3 water=mix(deep,bottom,absorption);
        water*=.86+.25*smoothstep(.01,1.75,depth);
        water+=vec3(.072,.093,.078)*edge;
        ALBEDO=water*(1.+.015*sin(crest)+.31*b.x-.17*shower);
        EMISSION=vec3(.073,.149,.158)*wake+vec3(.068,.125,.138)*splash;
        NORMAL=mat3(VIEW_MATRIX)*n;
        METALLIC=.246+.082*grazing;
        ROUGHNESS=.123+.073*shore+.053*shower+.039*(1.-far_fade);
        SPECULAR=.54;
    }
}
