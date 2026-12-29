// Match time, rather than TIME, keeps a paused shower still.
uniform float weather_clock = 0.;
uniform float shower = 0.;
uniform float wetness = 0.;

void wet_surface(vec2 p, float field, float grass, float eye_distance,
                 inout vec3 tint, inout float rough, inout vec2 slope) {
    if (wetness > .001) {
        float basin = 1. - smoothstep(.30, .5, field + .042*(fb(p*2.75) - .5));
        float sealed = 1. - grass;
        float film = wetness * sealed;
        tint *= 1. - wetness * (.12 + sealed * (.23 + basin * .13));
        rough = mix(rough, .318 - .225 * basin, film);
        slope *= 1. - film * (.17 + .76 * basin);
        float reflection = film * basin * smoothstep(1.6,7.5,eye_distance);
        tint += vec3(.014,.021,.032) * reflection;
        if (shower > .005 && eye_distance < 21. && sealed > .01) {
            // A whole expanding ring fits in one cell, so no neighbour taps.
            vec2 grid = mat2(vec2(.8,.6),vec2(-.6,.8)) * p * 2.3;
            vec2 id = floor(grid);
            float seed = h(id);
            float tick = weather_clock * (1.54 + .42 * seed) + seed * 12.;
            float age = fract(tick);
            vec2 shift = vec2(h(id + floor(tick)), h(id.yx - floor(tick) + 27.));
            vec2 offset = fract(grid) - .5 - (shift - .5) * .35;
            float radius = length(offset);
            float wave = radius - age * .31;
            float ring = sin(wave * 60.) * (1. - smoothstep(.006, .103, abs(wave)));
            float fade = (1. - smoothstep(6., 21., eye_distance)) * (1. - age);
            fade *= smoothstep(.02,.13,age) * smoothstep(.05,.65,basin);
            tint += vec3(.10,.135,.17) * max(ring,0.) * fade * shower * film;
            slope += vec2(dot(offset,vec2(.8,.6)),dot(offset,vec2(.6,-.8)))
                   * (ring * fade * shower * sealed * .16 / max(radius,.01));
        }
    }
}
