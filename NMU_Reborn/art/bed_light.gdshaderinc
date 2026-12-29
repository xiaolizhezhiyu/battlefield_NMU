// Crossed wave fields concentrate sunlight on the sloped bed.
vec3 river_light(vec2 p,float depth,float t) {
    vec2 q=p*2.21 + vec2(.20,-.15)*depth;
    vec2 flow=vec2(sin(q.x*.72+q.y*.34+t*.69),cos(q.y*.97-q.x*.51-t*.56));
    q+=flow*.74;
    vec2 k=sin(q*vec2(1.56,1.8)+vec2(.31,-.47)*t + cos(q.yx*.74+t*.37));
    float a=abs(k.x+.67*k.y-.29*sin(q.y+q.x+t*.48));
    float b=abs(k.y-.58*k.x+.39*cos(1.41*q.x-.51*t));
    float focus=1.-smoothstep(.015,.164,min(a,b));
    float shimmer=(.64+.36*sin(q.x*.47+flow.y-q.y*.3))*(.4+.6*focus);
    return vec3(.14,.25,.21)*shimmer*exp(-.22*depth);
}
