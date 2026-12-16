shader_type sky;

uniform sampler2D mountain : source_color, filter_linear_mipmap, repeat_enable;
uniform int zone = 0;
uniform float cloud = 0.0;
uniform vec3 sunlight = vec3(0.54,0.55,-0.635);
void sky(){
    vec3 d = normalize(EYEDIR);
    vec2 uv = vec2(fract(atan(d.x,-d.z)*0.15915494+0.490),clamp(.837 - asin(clamp(d.y,-.999,.999))*0.63662,.01,.848));
    vec3 base = textureLod(mountain,uv,0.).rgb;
    float y = (1.-smoothstep(-.11,.145,d.y));
    vec3 haze = mix(vec3(.70,.80,.83),vec3(.36,.465,.52),cloud);
    float glare = pow(max(0.,dot(d,normalize(sunlight))),8.0);
    haze += (1.-cloud*.8) * vec3(.41,.214,.048)*glare;
    vec3 c = (base * vec3(.82,1.05,1.12) * 1.32 + vec3(.035,.056,.076)) * (1.-.53*cloud);
    c = mix(c,haze,(.16+.83*y)*(.96+cloud*.17));
    c += (vec3(1.0,.74,.49)*.85*glare+vec3(7.,5.,3.3)*pow(glare,14.))*(1.-cloud*.94);
    if(zone>0){
        vec2 horizon=vec2(atan(d.x,-d.z)*.159154943+.5,clamp(.525-.61*asin(clamp(d.y,-.999,.999)),.002,.998));
        vec3 pano=textureLod(mountain,horizon,0.).rgb;
        float facing=max(.0,dot(d,normalize(sunlight)));
        float halo=pow(facing,17.);
        float disc=smoothstep(.99962,.99988,facing);
        vec3 veil=zone==3?vec3(.95,.449,.18):vec3(.61,.774,.892);
        c=pano*(zone==3?1.28:1.04);
        c=mix(c,veil,(.034+smoothstep(-.1,.69,-d.y)*.48));
        if(zone==3)c+=vec3(1.,.472,.126)*(1.54*halo+4.*pow(halo,9.)+disc*14.);
        else c+=vec3(1.,.824,.576)*(.43*halo+1.2*pow(halo,9.)+disc*5.);
        c=mix(c,vec3(.47,.566,.615),cloud*.61);
    }
    COLOR = c;
}
