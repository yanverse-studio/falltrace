shader_type spatial;
render_mode cull_disabled, unshaded;
uniform sampler2D digits : filter_linear, repeat_disable;
uniform bool power = false;
uniform float value = 0.;
uniform float boost = 0.;
void fragment(){
    vec2 p = UV-.5;
    float r=length(p);
    vec3 bg=vec3(.012,.022,.029) + (1.-UV.y)*.02;
    vec3 col=vec3(1.,.39,.15);
    float lit=0.;
    if(power){
        if(r>.5) discard;
        col=mix(vec3(.68,.37,1.),vec3(.82,1.,.14),boost);
        float a=(atan(p.x,-p.y)+2.52)/5.04;
        if(r>.376 && r<.469 && a>0. && a<1. && fract(a*28.)<.77){
            lit = (a<value*.01 ? 1. : .133);
        }
        p*=vec2(1.42,2.38);
        if(abs(p.x)<.035 && abs(p.y+.71)<.081)lit=1.;
    }
    vec2 q=vec2((p.x+.5)*3.,p.y+.5);
    if(q.x>=0. && q.x<3. && q.y>0. && q.y<1.){
        float n=mod(floor((value+.5)/pow(10.,2.-floor(q.x))),10.);
        float txt=texture(digits,vec2((n+fract(q.x))*.1,q.y)).r;
        lit=max(lit,txt);
    }
    ALBEDO=bg+lit*col*1.63;
}
