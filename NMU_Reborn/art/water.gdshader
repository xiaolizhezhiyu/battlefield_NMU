shader_type spatial;
render_mode cull_disabled;
// The river's bed and the three bridge approaches follow Park.height.
vec2 bed_profile(vec2 p) {
    float channel=abs(p.y-4.1*sin(p.x*.052)-2.4*sin(p.x*.095));
    float approach=min(abs(p.x),abs(abs(p.x)-82.));
    float bank=max(smoothstep(9.,22.,channel),1.-smoothstep(7.,12.,approach));
    float slope=1.2*sin(.049*p.x+.03*p.y)+.67*sin(.067*p.y-.03*p.x)+.45*cos(.105*p.x);
    slope+=2.5*smoothstep(104.,145.,abs(p.x));
    slope*=mix(.39,1.,smoothstep(7.,21.,approach))*smoothstep(14.,36.,abs(p.y));
    float depth=2.4-(3.45+max(-.37,slope))*bank;
    return vec2(max(depth,0.),p.x);
}
#include "res://art/river_surface.gdshaderinc"
