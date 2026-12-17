shader_type sky;

uniform sampler2D mountain : source_color, filter_linear_mipmap, repeat_enable;
uniform int zone = 0;
uniform float cloud = 0.0;
uniform float offset = 0.0;
uniform vec3 sunlight = vec3(0.54,0.55,-0.635);
void sky(){
    vec3 d = normalize(EYEDIR);
    vec2 uv = vec2(atan(d.x,-d.z)*.159154943+.5+offset,clamp(.525-.61*asin(clamp(d.y,-.999,.999)),.002,.998));
    vec3 c = textureLod(mountain,uv,0.).rgb;
    float facing=max(.0,dot(d,normalize(sunlight)));
    float halo=pow(facing,21.);
    float disc=smoothstep(.99962,.99988,facing);
    vec3 veil=zone==3?vec3(.82,.354,.141):vec3(.445,.644,.768);
    c=mix(c,veil,.031+smoothstep(-.1,.63,-d.y)*.47);
    vec3 glow=zone==3 ? vec3(1.,.48,.121) : vec3(1.,.824,.576);
    c+=glow*((zone==3?.59:.36)*halo+1.64*pow(halo,9.)+disc*8.)*(1.-cloud);
    c=mix(c,vec3(.355,.459,.538),cloud*.81);
    COLOR = c;
}
