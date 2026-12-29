shader_type spatial;
render_mode specular_disabled;
// The shell is opaque. A ray into a virtual room supplies parallax without
// additional draw calls or transparent, overlapping panes.
uniform sampler2D panorama : filter_linear_mipmap, repeat_enable;
varying vec3 wp;
varying flat vec3 face;
varying flat vec3 across;
varying flat vec3 dims;
varying flat float facade_key;
varying vec2 local;
float hash(vec2 v) {
    vec3 a=fract(v.xyx*vec3(.1428,.1031,.1369));
    a+=dot(a,a.yzx+31.36);
    return fract((a.x+a.y)*a.z);
}
float line(float distance_px, float width, float aa) {
    return 1.-smoothstep(width-aa,width+aa,abs(distance_px));
}
void vertex(){
    vec3 size=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
    bool side=abs(NORMAL.x)>.5;
    dims=side ? size.zyx : size;
    local=(vec2(side ? VERTEX.z : VERTEX.x,VERTEX.y)+.5)*dims.xy;
    across=normalize(side ? MODEL_MATRIX[2].xyz : MODEL_MATRIX[0].xyz);
    face=normalize(MODEL_NORMAL_MATRIX*NORMAL);
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    facade_key=hash(MODEL_MATRIX[3].xz+face.xz*4.);
}
void fragment(){
    float dist=distance(wp,CAMERA_POSITION_WORLD);
    vec3 ray=normalize(CAMERA_POSITION_WORLD-wp);
    float incidence=max(.047,dot(face,ray));
    bool atrium=dims.z<1.4 && dims.z>.39;
    bool gallery=dims.y<3.75;
    float pitch=gallery ? dims.y : 3.75;
    float bays=max(1.,round(dims.x/(atrium ? 3.4 : (dims.x<22. ? 4. : 3.3))));
    float bay=dims.x/bays;
    vec2 grid=local/vec2(bay,pitch);
    vec2 cell=floor(grid);
    vec2 uv=fract(grid);
    vec2 aa=clamp(fwidth(local)*.6,vec2(.002),vec2(.28));
    float depth=hash(cell+vec2(61.*facade_key,4.));
    float lit=smoothstep(.53,.72,hash(cell+facade_key*17.+45.));
    float near_weight=1.-smoothstep(38.,97.,dist);
    float screen=1.-smoothstep(82.,190.,dist);
    vec3 room=vec3(.023,.037,.043)*(.74+depth*.56);
    vec3 warm=mix(vec3(.63,.78,.82),vec3(1.,.67,.37),step(.41,depth));
    room+=warm*lit*.087;
    if(near_weight>.001){
        // Intersect the local view ray with a rectangular room of varying depth.
        vec3 d=vec3(-dot(ray,across)/bay,-ray.y/pitch,incidence/(3.3+2.3*depth));
        vec2 wall_dist=(step(vec2(0.),d.xy)-uv)/(sign(d.xy+vec2(.0000001))*max(abs(d.xy),vec2(.00001)));
        float back_dist=1./d.z;
        float travel=min(back_dist,min(wall_dist.x,wall_dist.y));
        vec3 hit=vec3(uv,0.)+d*travel;
        bool horizontal=wall_dist.y<min(wall_dist.x,back_dist);
        bool back=back_dist<min(wall_dist.x,wall_dist.y);
        vec3 bounce=vec3(.058,.075,.081)+lit*warm*.24;
        float wall_x=back ? hit.x : hit.z;
        float hi=hit.y;
        vec3 furnishing=bounce*(back ? .77 : .56);
        if(horizontal) {
            float grate=max(line(fract(hit.x*4.)-.5,.012,.008),line(fract(hit.z*6.)-.5,.012,.008));
            float lamp=step(.5,hi)*line(fract(hit.x*2.)-.5,.06,.025)*step(.13,hit.z)*step(hit.z,.87);
            furnishing=bounce*(.31+.23*hi)*(1.-grate*.25)+warm*lamp*(.18+lit*1.48);
        } else {
            float skirting=step(hi,.054);
            float board=step(.16,wall_x)*step(wall_x,.83)*step(.28,hi)*step(hi,.625);
            float divider=step(.82,wall_x)*step(hi,.72);
            float shelves=step(.06,wall_x)*step(wall_x,.49)*step(.055,hi)*step(hi,.62);
            if(depth<.49){
                furnishing*=1.-.69*board;
                furnishing+=vec3(.021,.027,.021)*board;
            } else {
                float spine=hash(floor(vec2(wall_x*50.,hi*7.)));
                furnishing=mix(furnishing,vec3(.119,.085,.06)*(.33+spine)*(1.+lit),shelves);
                furnishing*=1.-.69*shelves*step(.84,fract(hi*7.));
            }
            furnishing*=1.-max(divider*.63,skirting*.8);
            furnishing*=.64+.36*smoothstep(.0,.23,min(hi,1.-hi));
        }
        // Partially drawn blinds sit just inside the facade, above the furniture.
        float drop=step(.49,depth)*(.12+.64*fract(depth*7.68));
        float blind=smoothstep(1.-drop-.005,1.-drop+.005,uv.y)*step(.5,cell.y);
        float slat=cos(uv.y*226.)*(1.-smoothstep(.021,.087,aa.y));
        vec3 cloth=(vec3(.101,.123,.131)+warm*lit*.158)*(.92+.08*slat);
        room=mix(room,mix(furnishing,cloth,blind),near_weight);
    }
    vec3 reflected=reflect(-ray,face);
    vec2 hdr_uv=vec2(atan(reflected.x,reflected.z)*.15915494+.58,acos(clamp(reflected.y,-1.,1.))*.31830989);
    vec3 env=textureLod(panorama,hdr_uv,3.7+.8*depth).rgb;
    env=env/(.61+env);
    float fresnel=pow(1.-incidence,3.);
    // Narrow powder-coated mullions, a transom and an insulated spandrel.
    float xline=abs(fract(uv.x*(atrium ? 2. : 3.)+.5)-.5)*bay/(atrium ? 2. : 3.);
    float sill_dist=min(uv.y,1.-uv.y)*pitch;
    float rail=max(line(sill_dist,.066,aa.y),line((uv.y-.804)*pitch,.028,aa.y));
    float post=line(xline,.033,aa.x);
    float frame=max(rail,post)*screen;
    float insulated=(1.-smoothstep(.52-aa.y,.52+aa.y,sill_dist))*(atrium ? .72 : .44);
    float recess=.57+.43*smoothstep(.0,.22,min(sill_dist,min(uv.x,1.-uv.x)*bay));
    float sky=smoothstep(-.17,.37,reflected.y);
    float reflection_gain=mix(.49,.94,sky)*(.85+.23*depth);
    // Suppress the direct hotspot from the HDR sun while retaining the lit
    // head and shadowed sill of each inset window.
    float skyline=floor(hdr_uv.x*72.);
    float silhouette=hash(vec2(skyline,71.71))*.21+.06;
    float street=1.-smoothstep(silhouette-.012,silhouette+.009,reflected.y);
    reflection_gain*=1.-street*.43;
    vec3 glass=vec3(.008,.019,.028)*(.64+depth*.53);
    glass+=env*vec3(.057,.096,.135)*(.45+fresnel*1.23)*reflection_gain;
    glass=mix(glass,vec3(.012,.024,.032),insulated);
    glass*=recess;
    vec3 metal=vec3(.032,.045,.055)+vec3(.073,.081,.091)*line(xline-.026,.008,aa.x)*near_weight;
    ALBEDO=mix(glass,metal,frame);
    EMISSION=(room*.61*recess*(1.-insulated)+env*vec3(.036,.061,.081)*(.52+fresnel)*reflection_gain)*(1.-frame);
    ROUGHNESS=mix(.40,.57,frame);
    SPECULAR=.115;
    METALLIC=.24;
}
