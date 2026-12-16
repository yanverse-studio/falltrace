shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D packed : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float wet=0.;
uniform int zone=0;
uniform int kind=0;
void fragment(){
    vec3 al=texture(albedo_map,UV).rgb;
    vec3 dat=texture(packed,UV).rgb;
    vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);vec2 du=dFdx(UV),dv=dFdy(UV);
    vec3 t=normalize(dx*dv.y-dy*du.y),b=normalize(dy*du.x-dx*dv.x);
    vec2 n=(dat.xy*2.-1.)*sign(du.x*dv.y-du.y*dv.x);
    vec3 no=normalize(NORMAL+(t*n.x-b*n.y)*.96);
    if(kind==2){
        float moss = smoothstep(.28,.76,(INV_VIEW_MATRIX*vec4(no,0.)).y);
        al *= mix(vec3(.91,.94,.92),vec3(.74,.93,.58),moss);
    }
    float ny=(INV_VIEW_MATRIX*vec4(no,0.)).y;
    if(zone==1 && kind==2)al=mix(al,vec3(dot(al,vec3(.29,.52,.19))),.86)*vec3(.86,.959,.991);
    if(zone==2){
        float frost=smoothstep(.34,.63,ny+dat.x*.16-.08);
        if(kind==2)al=mix(al*vec3(.7,.93,1.3),vec3(.72,.84,.94),frost);
        else al=mix(al*vec3(.81,.88,1.14),vec3(.37,.51,.62),frost*clamp((al.g+dat.y*.29)*1.42,0.,.55));
    }
    if(zone==3 && kind==2)al=al*vec3(3.05,1.05,.56)+vec3(.096,.017,.004);
    ALBEDO=al * COLOR.rgb * (1.-wet*.23);
    NORMAL=no;
    ROUGHNESS=clamp(dat.z*.78+.17-wet*.21,.24,.96);
    SPECULAR=.34;
}
