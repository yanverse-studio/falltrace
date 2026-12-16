shader_type spatial;
render_mode cull_disabled;
uniform int zone=0;
uniform bool lake=false;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
void fragment(){
    vec3 n=texture(noise_tex,UV*vec2(.41,.65)+vec2(.112*TIME, .0)).rgb;
    vec3 roll=texture(noise_tex,.331*UV+vec2(.08*TIME,.067*TIME)).rgb;
    float crest=smoothstep(1.23,1.55,roll.b+n.r);
    ALBEDO=mix(vec3(.018,.128,.17),vec3(.48,.61,.58),crest);
    vec3 wave=vec3((n.r-.5)*.24,1.,(roll.b-.5)*.28);
    NORMAL=normalize((VIEW_MATRIX*vec4(wave,0.)).xyz);
    ROUGHNESS=.32;
    SPECULAR=.77;
    if(lake){
        ALBEDO=vec3(.017,.211,.245)+.18*crest;
        EMISSION=vec3(.006,.101,.114)*(.73+n.r);
    }
    if(zone==2){ALBEDO=vec3(.156,.364,.52)+.21*crest;ROUGHNESS=.173;}
    if(zone==3){ALBEDO*=vec3(.98,.68,.45);}
}
