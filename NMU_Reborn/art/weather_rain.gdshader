shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
uniform float weather_clock;
uniform float shower;
varying float strength;
void vertex() {
    vec4 seed = INSTANCE_CUSTOM;
    float span = mix(14., 40., step(.39, seed.w));
    vec3 size = vec3(span, 15., span);
    vec3 eye = CAMERA_POSITION_WORLD;
    float t = weather_clock;
    vec3 travel = vec3(2.05*t + .83*sin(t*1.23), -(8.7 + 3.1*seed.w)*t, .91*t + .51*sin(t*1.57));
    vec3 delta = mod(seed.xyz*size + travel - eye + size*.5, size) - size*.5;
    vec3 axis = normalize(vec3(2.05 + 1.02*cos(t*1.23), -8.7 - 3.1*seed.w, .91 + .80*cos(t*1.57)));
    vec3 side = cross(delta, axis);
    side /= max(length(side), .001);
    float d = length(delta);
    float fade = smoothstep(.88, 2.4, d) * (1. - smoothstep(span*.34, span*.50, d));
    fade *= 1. - smoothstep(5.2,7.46,abs(delta.y));
    strength = fade * shower * (.26 + .32*seed.z);
    float width = .006 + d * .00163;
    float streak = .106 + .14 * seed.x;
    VERTEX = eye + delta + (side * VERTEX.x * width + axis * VERTEX.y * streak) * step(.0001,strength);
}
void fragment(){
    float body = 1. - smoothstep(.01, .5, abs(UV.x-.5));
    ALBEDO = vec3(.56,.69,.80);
    ALPHA = strength * body * (1. - smoothstep(.038,.5,abs(UV.y-.5)));
}
