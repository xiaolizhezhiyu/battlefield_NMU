shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform float weather_clock;
uniform float cover;
varying vec3 sky_dir;

float noise_hash(vec2 p) {
    vec3 a = fract(p.xyx*vec3(.1031,.11369,.13787));
    a += dot(a, a.yzx+31.32);
    return fract((a.x+a.y)*a.z);
}
float noise_2d(vec2 p) {
    vec2 a = floor(p);
    vec2 f = smoothstep(vec2(0.),vec2(1.),fract(p));
    return mix(mix(noise_hash(a),noise_hash(a+vec2(1,0)),f.x),
               mix(noise_hash(a+vec2(0,1)),noise_hash(a+1.),f.x),f.y);
}
void vertex() {
    sky_dir = VERTEX;
    VERTEX = CAMERA_POSITION_WORLD + VERTEX * 1850.;
}
void fragment() {
    vec3 dir = normalize(sky_dir);
    vec2 p = 2.2*dir.xz/(max(dir.y,0.)+.22) - vec2(.056,.021)*weather_clock;
    mat2 swirl = mat2(vec2(1.64,1.22),vec2(-1.22,1.64));
    float body = noise_2d(p)*.53;
    p = swirl*p + 9.;
    body += noise_2d(p)*.27;
    p = swirl*p + .004*weather_clock;
    body += noise_2d(p)*.14 + noise_2d(swirl*p)*.06;
    float horizon = smoothstep(-.04, .45, dir.y);
    vec3 base = mix(vec3(.44,.5,.56),vec3(.115,.158,.217),horizon);
    ALBEDO = base * (.66 + .65*body);
    ALPHA = cover * (.59 + .39*smoothstep(.22,.78,body)) * smoothstep(-.065,.12,dir.y);
}
