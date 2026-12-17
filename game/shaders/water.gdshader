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
    if(zone==2){ALBEDO=vec3(.156,.364,.52)+.21*crest;ROUGHNESS=.173;}
    if(zone==3){ALBEDO*=vec3(.98,.68,.45);}
    if(lake){
        float ripple=texture(noise_tex,UV*vec2(.83,5.6)+TIME*vec2(.021,-.11)).g;
        vec3 deep=zone==0?vec3(.004,.059,.089):vec3(.004,.101,.207);
        vec3 shoal=zone==0?vec3(.009,.233,.226):vec3(.012,.371,.359);
        if(zone==2){deep=vec3(.027,.157,.324);shoal=vec3(.197,.615,.84);}
        if(zone==3){deep=vec3(.028,.108,.126);shoal=vec3(.127,.28,.264);}
        vec3 reach=texture(noise_tex,UV*.079+n.rb*.014).rgb;
        vec3 pool=mix(deep,shoal,smoothstep(.29,.87,reach.b+.17*COLOR.g));
        float shadow=smoothstep(.12,1.,COLOR.r+.51*reach.r-.28);
        pool*=.41+.59*shadow;
        float glint=smoothstep(.74,.96,ripple+.26*roll.b);
        ALBEDO=pool*(.73+.25*ripple)+.048*crest;
        EMISSION=pool*(.14+.28*ripple)+vec3(.073,.109,.135)*glint;
        ROUGHNESS=.42;
        SPECULAR=.21;
    }
}
