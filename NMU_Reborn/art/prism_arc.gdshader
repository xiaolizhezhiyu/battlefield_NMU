shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, skip_vertex_transform;

varying vec2 tile;
varying float gain;
varying flat vec3 hue;
varying flat float shape;
varying flat float phase;
const float CIRCLE = 6.2831853;

vec3 direction(vec3 v) {
    return v * inversesqrt(max(dot(v,v),.000001));
}

void vertex() {
    vec3 src = MODEL_MATRIX[3].xyz;
    vec3 span = MODEL_MATRIX[2].xyz;
    vec3 right = normalize(MODEL_MATRIX[0].xyz);
    vec3 up = normalize(MODEL_MATRIX[1].xyz);
    vec3 axis = normalize(span);
    vec3 dst = src + span;
    vec3 eye = CAMERA_POSITION_WORLD;
    vec3 cam_r = INV_VIEW_MATRIX[0].xyz;
    vec3 cam_u = INV_VIEW_MATRIX[1].xyz;
    float reach = length(span);
    float t = INSTANCE_CUSTOM.r;
    float kind = INSTANCE_CUSTOM.g;
    float seed = INSTANCE_CUSTOM.a;
    float id = VERTEX.z;
    float u = VERTEX.x;
    float v = VERTEX.y;
    tile = vec2(u,v);
    phase = t;
    bool heal = kind == 1.;
    bool gold = kind == 2.;
    bool faint = kind == 3.;
    hue = mix(vec3(.052,.69,1.),vec3(1.,.224,.048),INSTANCE_CUSTOM.b);
    if (heal) hue = vec3(.062,1.,.444);
    if (gold) hue = vec3(1.,.565,.096);
    float arrival = reach < .1 ? .0 : (faint ? .44 : .235);
    float progress = min(t/max(.001,arrival),1.);
    float age = clamp((t-arrival)/(1.-arrival),0.,1.);
    float pulse = (1.-smoothstep(.24,.815,t)) * (faint ? .34 : 1.);
    float burst = smoothstep(0.,.065,age) * (1.-smoothstep(.21,1.,age));
    float scale = clamp(distance(dst,eye)*.48,.12,1.);
    vec3 world = src;
    gain = 0.;
    shape = 0.;
    if (id < 2.5) {
        // Two oppositely placed ribbons travel round the same 3D path.
        // The narrow centre line remains readable from a distance.
        float s = u*progress;
        world = src + span*s;
        float d = distance(world,eye);
        vec3 side = direction(cross(axis,eye-world));
        if (dot(side,side)<.5) side = cam_r;
        float waves = clamp(reach*.315,1.4,8.);
        float a = CIRCLE*(s*waves - 1.19*t + seed + (id-1.)*.5);
        float taper = smoothstep(0.,.145,s)*(1.-smoothstep(.84,1.,s));
        float rad = min(.026 + .009*reach, .007 + .031*d);
        float strength = (1.-smoothstep(.09,.81,t));
        if (id > .5) {
            world += (right*cos(a) + up*sin(a)) * taper * min(rad,.16) * (.52+.48*strength);
        }
        float width = clamp(.006+d*.0022,.003,.067) * (id<.5 ? 1.6 : 1.);
        world += side * v * width;
        float flash = 1.-smoothstep(.0,.102,abs(u - fract(2.21*t + .025)));
        gain = pulse * smoothstep(0.,.055,u) * (.84 + .78*flash);
        gain *= (id<.5 ? 1.15 : .77) * smoothstep(.05,.38,reach);
        if (faint && id > .5) gain = 0.;
    } else if (id < 4.5) {
        // Offset, turning ring pair. A recovering signal contracts and rises.
        shape = 1.;
        float s = id < 3.5 ? 0. : 1.;
        float life = clamp((age-s*.107)*1.12,0.,1.);
        float radius = .105 + (1.-pow(1.-life,2.))* (gold ? .86 : .58);
        if (heal) radius = mix(.69,.16,life);
        radius *= scale * (1.-.21*s);
        float a = CIRCLE*(u + seed + (.17-.32*s)*age);
        vec3 r = cam_r;
        vec3 h = cam_u;
        if (s>.5) {
            r = direction(cam_r + .56*cam_u);
            h = direction((cam_u - .56*cam_r)*.51 + INV_VIEW_MATRIX[2].xyz);
        }
        float width = (.012 + .013*(1.-life) + distance(eye,dst)*.0009) * scale;
        world = dst + (cos(a)*r + sin(a)*h) * (radius + v*width);
        if (heal) world.y += age*(.63+s*.31)*scale;
        gain = burst * smoothstep(.0,.067,life) * (1.05-.33*s);
        if (faint) gain = 0.;
    } else if (id < 7.5) {
        // Moving bead, soft glow and a more concentrated white contact point.
        shape = 2.;
        float radius = .13;
        if (id<5.5) {
            world = src + span*progress;
            radius = min(.17,.057*distance(eye,world));
            gain = (1.-smoothstep(.9,1.,progress)) * (faint ? .24 : 1.1);
        } else {
            world = dst;
            if (heal) world.y += age*.53*scale;
            radius = (id<6.5 ? .51 : .158) * scale * (1.-age*.44);
            gain = burst * (id<6.5 ? .68 : 1.9) * (faint ? .11 : 1.);
        }
        world += ((u*2.-1.)*cam_r + v*cam_u)*radius;
    } else {
        // Facets spiral apart in three dimensions. Gold fragments fly farther;
        // green ones lift upwards through the recovering rings.
        shape = 3.;
        float q = id-8.;
        float hash = fract((q+.7)*.7548777 + seed);
        float turn = q*2.399963 + seed*CIRCLE;
        float z = hash*1.88-.94;
        vec3 ray = (cos(turn)*cam_r + sin(turn)*cam_u) * sqrt(1.-z*z) + z*INV_VIEW_MATRIX[2].xyz;
        float life = clamp(age*(1. + .47*fract(q*.327+seed)),0.,1.);
        float spread = (.27 + .54*fract(q*.391+seed))*(gold ? 1.47 : 1.);
        world = dst + ray * ((1.-pow(1.-life,3.))*spread*scale);
        world.y += (heal ? life*(.59 + .42*hash) : -.39*life*life)*scale;
        float roll = turn + (hash-.5)*life*5.;
        vec3 long_axis = cam_r*cos(roll)+cam_u*sin(roll);
        vec3 short_axis = cam_u*cos(roll)-cam_r*sin(roll);
        float width = (.016 + .019*hash + .0008*distance(eye,dst)) * (1.-.6*life) * scale;
        world += (long_axis*(u*2.-1.)*(gold ? 2.44 : 1.81) + short_axis*v)*width;
        gain = burst * (1.-smoothstep(.55,.98,life)) * (gold ? 1.96 : 1.26);
        if (faint || (!gold && q>13.)) gain = 0.;
    }
    gain *= smoothstep(.145,.56,distance(eye,world)) * (1.-smoothstep(45.,88.,distance(eye,world)));
    VERTEX = (VIEW_MATRIX * vec4(world,1.)).xyz;
}

void fragment() {
    float y = abs(tile.y);
    float mask;
    float core;
    if (shape < 1.5) {
        mask = (1.-smoothstep(.0,1.,y));
        core = 1.-smoothstep(.04,.36,y);
        if (shape > .5) {
            float gap = abs(fract(tile.x*6.+phase*.62)-.5);
            mask *= 1.-smoothstep(.40,.477,gap);
        }
    } else if (shape < 2.5) {
        float r = length(vec2(tile.x*2.-1.,tile.y));
        mask = pow(max(0.,1.-r),2.35);
        core = 1.-smoothstep(.0,.31,r);
    } else {
        float edge = abs(tile.x*2.-1.) + y;
        mask = 1.-smoothstep(.51,1.,edge);
        core = (1.-smoothstep(.1,.72,edge)) * .62;
    }
    ALBEDO = (hue * (1.05+core*.77) + vec3(.26)*core*core) * gain;
    ALPHA = mask;
}
