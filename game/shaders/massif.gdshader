shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D base_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float wet = 0.;
uniform int zone = 1;
uniform bool ice = false;
varying vec3 wp;
varying vec3 wn;
void vertex(){
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    vec3 n=normalize(wn);
    vec3 w=pow(abs(n),vec3(4.)); w/=max(.001,w.x+w.y+w.z);
    vec3 p=wp*vec3(.205,.189,.204);
    vec3 c=w.x*texture(base_map,p.zy).rgb+w.y*texture(base_map,p.xz).rgb+w.z*texture(base_map,p.xy).rgb;
    vec3 ridge=texture(noise_tex,wp.xz*.014+vec2(wp.y*.008,wp.y*.041)).rgb-.5;
    float slope=wp.y+ridge.x*1.82+wp.z*.058+wp.x*.153;
    vec3 grain=texture(noise_tex,vec2(wp.z*.043+wp.x*.028,slope*.49)+ridge.zy*.035).rgb-.5;
    float luminance=dot(c,vec3(.4,.47,.13));
    float cracks=clamp(.62+grain.b*.26+ridge.r*.46+luminance*1.94,.34,1.34);
    vec3 stone=mix(c,vec3(luminance),.47)*vec3(.82,.91,.99)*1.22;
    if(zone==1){
        float alpine=smoothstep(.38,.79,n.y+ridge.y*.38+grain.x*.32);
        stone=mix(stone,vec3(.072,.117,.051),alpine*.77);
    }else if(zone==2){
        float cover=smoothstep(.18,.48,n.y+ridge.y*.38+grain.y*.19);
        vec3 snow=vec3(.73,.88,.99)*(1.+grain.g*.214+ridge.y*.21);
        stone=mix(stone*vec3(.65,.79,.94),snow,cover);
        if(ice){
            float vein=smoothstep(.38,.465,grain.x*.76+ridge.z*.88+grain.b*.32);
            stone=mix(vec3(.029,.259,.42),vec3(.26,.62,.76),clamp(.47+ridge.b+grain.b*.4,.0,1.));
            stone=mix(stone,snow,clamp(cover+.65*vein,.0,1.));
            EMISSION=stone*vec3(.12,.22,.28);
        }
    }else{
        float seam=sin(slope*3.87+grain.g*1.23)+.52*sin(slope*.966)+grain.r*.41;
        float band=smoothstep(-1.,1.,seam);
        stone=mix(vec3(.251,.059,.03),vec3(.487,.153,.058),band);
        stone*=.48+3.61*luminance+.33*grain.g;
        stone=mix(stone,vec3(.68,.32,.143)*(.6+luminance),smoothstep(.49,.85,n.y)*.67);
        cracks*=.83+.13*floor(2.+sin(slope*17.+ridge.r+grain.b*2.2));
    }
    ALBEDO=stone*cracks*(1.-.21*wet)*(.53+.47*COLOR.rgb);
    ROUGHNESS=(ice?.32:.89)-wet*.16;
    SPECULAR=ice?.63:.28;
    vec3 chipped=n+vec3(grain.b,ridge.g,grain.r)*.258;
    NORMAL=normalize((VIEW_MATRIX*vec4(chipped,0.)).xyz);
}
