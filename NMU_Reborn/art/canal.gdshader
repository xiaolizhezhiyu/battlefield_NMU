shader_type spatial;
render_mode cull_disabled;
// Use the same winding centre line and changing width as Lake.height.
vec2 bed_profile(vec2 p) {
    float axis=-19.+6.5*sin(.059*p.y)+3.5*sin(.122*p.y);
    float width=7.+3.*smoothstep(37.,85.,abs(p.y))+1.35*sin(.148*p.y);
    float approach=min(abs(p.y),abs(abs(p.y)-42.));
    float bank=max(smoothstep(width-3.,width+3.8,abs(p.x-axis)),1.-smoothstep(5.6,9.2,approach));
    float slope=(.35*sin(.118*p.x)*cos(.075*p.y)+.18*sin(.117*p.y+.06*p.x))*smoothstep(15.,35.,length(p));
    return vec2(max(2.3-(3.35+slope)*bank,0.),p.y);
}
#include "res://art/river_surface.gdshaderinc"
