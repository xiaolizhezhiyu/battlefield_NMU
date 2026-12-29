shader_type spatial;
// Muted cloth bindings with rounded spines, gilt rules, short lines of
// lettering and paper library tickets. UVs remain in local units per batch.
varying vec3 local;
varying flat vec3 side;
varying flat vec3 size_m;
varying flat float serial;
float hash(float v){
    vec3 a=fract(vec3(v)*vec3(.1117,.1241,.1719));
    a+=dot(a,a.zxy+31.38);
    return fract((a.x+a.y)*a.z);
}
float rect(vec2 p,vec2 r,vec2 aa){
    vec2 mask=1.-smoothstep(r-aa,r+aa,abs(p));
    return mask.x*mask.y;
}
void vertex(){
    local=VERTEX+.5;
    side=NORMAL;
    size_m=vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
    serial=dot(MODEL_MATRIX[3].xyz,vec3(165.17,73.44,91.27));
}
void fragment(){
    float count=max(1.,round(size_m.x/(.031+.024*hash(serial))));
    float idx=local.x*count;
    float r=hash(floor(idx)+serial);
    float code=hash(floor(idx)*2.17+serial+4.);
    vec2 q=vec2(fract(idx)-.5,local.y);
    vec2 aa=clamp(fwidth(vec2(idx,local.y))*.51,vec2(.002),vec2(.34,.19));
    vec3 ink=mix(vec3(.031,.074,.093),vec3(.074,.193,.171),fract(5.*r));
    if(r<.18)ink=mix(vec3(.093,.031,.027),vec3(.344,.087,.037),code);
    else if(r<.32)ink=mix(vec3(.364,.259,.139),vec3(.598,.496,.305),code);
    else if(r<.49)ink=mix(vec3(.043,.057,.095),vec3(.069,.142,.243),code);
    else if(r>.81)ink=mix(vec3(.086,.079,.066),vec3(.254,.112,.051),code);
    vec3 paper=vec3(.644,.565,.407);
    vec3 gold=vec3(.622,.418,.143);
    float ridge=smoothstep(.245,.521,abs(q.x));
    float fade=1.-smoothstep(.126,.351,aa.x);
    if(abs(side.y)>.5){
        float page=rect(vec2(q.x,local.z-.5),vec2(.39,.46),aa);
        ink=mix(ink,paper*(.83+.15*code),page);
    }else if(abs(side.z)>.5){
        float rule=rect(vec2(q.x,q.y-.818),vec2(.419,.008),aa);
        rule+=rect(vec2(q.x,q.y-.869),vec2(.419,.009),aa);
        rule+=rect(vec2(q.x,q.y-.247),vec2(.419,.008),aa);
        float glyphs=rect(vec2(q.x,q.y-.614),vec2(.127,.155),aa);
        glyphs*=step(.184,fract(q.y*23.+r))*step(.2,hash(floor(q.y*23.+r)+serial));
        float ticket=rect(vec2(q.x,q.y-.132),vec2(.41,.068),aa)*step(.13,code);
        float barcode=rect(vec2(q.x,q.y-.132),vec2(.253,.021),aa);
        ink=mix(ink,mix(gold,paper,step(.5,code)),max(rule,glyphs)*fade*.84);
        ink=mix(ink,paper*.93,ticket*fade);
        ink*=1.-ticket*barcode*fade*.69;
        ink*=.95+.07*code-ridge*.58*fade;
    }
    ALBEDO=ink;
    ROUGHNESS=.69;
}
