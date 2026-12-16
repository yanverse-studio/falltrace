shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D road : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D road_data : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D grit_data : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D loam : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D loam_data : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D contact : filter_linear_mipmap, repeat_disable;
uniform sampler2D treads : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D cliffs : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform int zone=0;
uniform bool original=true;
uniform float wet = 0.;
uniform vec4 ford = vec4(-300.,0.,1.,1.);
uniform float t = 0.;
varying vec3 where;
void vertex(){where = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
vec3 nmap(vec3 n, vec2 uv, vec2 bump, vec3 p){
    vec3 px = dFdx(p),py = dFdy(p);
    vec2 u = dFdx(uv),v = dFdy(uv);
    vec3 tangent = normalize(px*v.y-py*u.y), b=normalize(py*u.x-px*v.x);
    return normalize(n+(tangent*bump.x-b*bump.y)*sign(u.x*v.y-u.y*v.x));
}
void fragment(){
    vec2 q = vec2(UV.x,-UV.y);
    vec3 micro = texture(noise_tex, q*.073).rgb-.5;
    vec3 macro = texture(noise_tex,where.xz*.026).rgb-.5;
    float stretch = micro.r*.18+macro.b*.9;
    float x = UV.x + stretch;
    float edge = abs(x) - UV2.x + micro.b*.5 + micro.g*.81;
    float forest = max(smoothstep(-.69,.45,edge),smoothstep(.02,2.,UV2.y));
    float patches = smoothstep(.05,.75,micro.r+macro.r*.95+.22*COLOR.g+max(-.03,edge*.24));
    vec2 a=q*.32+macro.xy*.16;
    vec2 b=mat2(vec2(.91,.415),vec2(-.415,.91))*q*.389;
    vec2 c=q*.269+macro.xy*.32;
    vec3 al = mix(texture(road,a).rgb,texture(grit,b).rgb,patches);
    vec3 dat = mix(texture(road_data,a).rgb,texture(grit_data,b).rgb,patches);
    vec3 dirt = texture(loam,c).rgb;
    vec3 dn = texture(loam_data,c).rgb;
    float moss = smoothstep(-.2,.34,macro.r+micro.g*.5 + .43*COLOR.b);
    dirt *= mix(vec3(1.11,1.03,1.),vec3(.57,1.01,.54),moss);
    float fx = x + sin(.062*q.y)*.67 + .23*sin(.213*q.y)+macro.g*.3;
    float groove = abs(abs(fx)-.75);
    float ruts = (1.-smoothstep(.0,.29,groove))*.67+(1.-smoothstep(.0,.23,abs(fx+.23)))*.32;
    float wheelmark= texture(treads,vec2(fx*2.83+.46,q.y*1.28)).r*(1.-smoothstep(0.,.34,groove));
    float ridge=1.-smoothstep(0.,.88,groove);
    float moisture = smoothstep(.14,.79,macro.g+.35*micro.b+wet*.27);
    float puddle = smoothstep(.42,.496,micro.r*.47 + macro.g*.69 + ruts*.46 + wet*.39-.127-.053*micro.b) * (1.-forest) * (.42+wet*.58);
    al *= (1.18+micro.b*.28+macro.b*.48)*vec3(1.,.946,.91);
    al *= 1.-.18*ridge-.16*ruts-.29*wheelmark-.24*moisture;
    al = mix(al,dirt,forest) * (1.-.34*wet);
    dat = mix(dat,dn,forest);
    float alive=clamp((.89+.28*macro.r+.18*micro.g)*COLOR.r,.31,1.11);
    float block = floor(clamp(UV.y / 80.,0.,31.));
    vec2 start = vec2(mod(block,8.)*256.+128.,floor(block/8.)*1024.+66.);
    vec2 sc = start+vec2(clamp(UV.x,-11.23,11.23),clamp(UV.y-80.*block,-5.8,85.9))*11.;
    float occlude = mix(texture(contact,sc/vec2(2048.,4096.)).r,1.,smoothstep(9.7,11.,abs(q.x)));
    if(!original)occlude=1.;
    vec3 up_face=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz);
    float face=1.-smoothstep(.26,.79,up_face.y);
    if(zone==1){
        vec2 cliff_uv=vec2(where.z*.202+where.x*.15,where.y*.174+where.z*.023);
        vec3 crag=texture(cliffs,cliff_uv*.68).rgb;
        crag*=vec3(.84,.93,.98)*(.57+dot(texture(cliffs,cliff_uv*.216+micro.bg*.11).rgb,vec3(1.03)));
        vec3 rock=vec3(dot(crag,vec3(.23,.68,.09)))*vec3(.61,.74,.81);
        vec3 slope=mix(vec3(.081,.142,.056),rock*1.38,clamp(.62+macro.y+micro.r*.62,.0,1.));
        al=mix(al*vec3(1.17,1.23,1.32),mix(slope,rock,face),forest);
    }else if(zone==2){
        float track=clamp(.55*ridge+.64*ruts+wheelmark*.91,0.,1.);
        float grit_noise=dot(dat.rgb,vec3(.36,.31,.33));
        vec3 powder=vec3(.622,.752,.85)*(.99+macro.x*.21+micro.r*.23+grit_noise*.17);
        vec3 pack=vec3(.301,.45,.56)*(.97+grit_noise*.27+micro.b*.19+macro.r*.18);
        al=mix(mix(pack,powder*.93,forest),vec3(.122,.204,.284),track*.82*(1.-forest));
        float chute=smoothstep(.17,.95,face+micro.b*.3+macro.y*.49);
        al=mix(al,vec3(.127,.224,.295)+.26*dirt,chute*forest);
        alive=mix(.78,1.05,alive);
        puddle=0.;
    }else if(zone==3){
        float seam=sin(where.y*3.68+where.x*.17+micro.r+macro.g*2.47);
        vec3 sandstone=mix(vec3(.21,.056,.026),vec3(.56,.18,.068),.5+seam*.34+.21*micro.r);
        al=mix(al*vec3(2.76,1.35,.77),sandstone*clamp(.89+micro.b*.59+macro.g*.71,.33,1.13),forest*(.51+.41*face));
        puddle*=wet;
    }
    ALBEDO = mix(al,vec3(.052,.057,.054),puddle*.78)*alive*occlude;
    // A low-energy wet reflection through the forest canopy, broken by tire grooves.
    float sheen=pow(1.-abs(dot(normalize(NORMAL),VIEW)),3.);
    EMISSION = (vec3(.082,.122,.139) * sheen * puddle * (1.0 - .48*moisture)) * occlude;
    ROUGHNESS = mix(clamp(dat.z*.76+.165-.25*wet-.15*moisture,.32,.97),.18,puddle);
    SPECULAR = .34+.12*wet+.38*puddle;
    NORMAL = nmap(normalize(NORMAL),q,(dat.xy*2.-1.)*(1.06-puddle*.91),VERTEX);
    if(zone==2){
        NORMAL=nmap(normalize(NORMAL),q,(dat.xy*2.-1.)*.51,VERTEX);
        ROUGHNESS=.76;SPECULAR=.35;
    }
    // A ribbon of shallow runoff follows the camber. The centre and radii are
    // supplied by the same event that computes rolling resistance and spray.
    vec2 channel=(UV-vec2(ford.y,ford.x))/ford.zw;
    if(abs(channel.y)<1.48){
        float dist=length(channel)+micro.g*.23+micro.b*.17+sin(UV.y*2.4)*.043;
        float water=1.-smoothstep(.865,1.018,dist);
        float shore=1.-smoothstep(.94,1.21,dist);
        vec3 wave=texture(noise_tex,UV*vec2(.37,.67)+vec2(t*.043,t*.167)).rgb-.5;
        vec3 trace=texture(noise_tex,where.xz*vec2(.29,.039)+wave.rg*.096).rgb;
        float fresnel=clamp(.36+sheen*.8+.32*wave.r,.0,1.);
        float canopy=smoothstep(.32,.62,trace.r+wave.b*.3);
        float flicker=smoothstep(.61,.87,trace.g+wave.g*.49)*.31;
        vec3 reflection=mix(vec3(.035,.076,.081),vec3(.235,.349,.414),canopy)+flicker;
        ALBEDO=mix(ALBEDO,mix(ALBEDO*vec3(.35,.32,.36),vec3(.049,.066,.069),water),shore);
        EMISSION=mix(EMISSION,reflection*fresnel*(.75+.238*occlude),water);
        SPECULAR=mix(SPECULAR,.47,water);
        ROUGHNESS=mix(ROUGHNESS,.22+.11*wave.g,water);
        vec3 up=normalize((VIEW_MATRIX*vec4(wave.r*.076,1.,wave.b*.082,0.)).xyz);
        NORMAL=normalize(mix(NORMAL,up,water*.97));
        if(zone==2){
            float ice=smoothstep(.05,.8,water);
            ALBEDO=mix(ALBEDO,vec3(.042,.214,.315)+wave.r*.12,ice);
            EMISSION=mix(EMISSION,vec3(.148,.279,.391)*(.7+wave.g+sheen),ice);
            ROUGHNESS=mix(ROUGHNESS,.085,ice);
        }
    }
}
