shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
uniform sampler2D green : source_color, filter_linear_mipmap, repeat_disable;
uniform int zone=0;
uniform float wet=0.;
uniform float depth=0.;
varying vec3 n;
void vertex(){
    vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    float br=.47*sin(p.z*.62+p.x*.17+TIME*1.83)+.32*sin(p.x*.7+p.y*1.7+TIME*1.24)+.21*sin(p.z*1.57-TIME*.75);
    float strength = (.012+.012*wet)*min(2.2,abs(VERTEX.y));
    VERTEX.xz+=vec2(.89,.31)*br*strength;
    n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    vec4 tex=texture(green,UV);
    ALPHA=tex.a;
    ALPHA_SCISSOR_THRESHOLD=.39;
    vec3 c=tex.rgb*COLOR.rgb*vec3(.87,1.08,.94)*(1.-wet*.25);
    NORMAL=normalize((VIEW_MATRIX*vec4(normalize(n+vec3(0.,.65,0.)),0.)).xyz);
    if(zone==2){
        float frost=clamp((tex.r+tex.g*1.51+tex.b*.73)*2.31+.52*n.y-.32+.25*depth,.0,1.);
        vec3 needle=vec3(.009,.052,.074)+.41*c;
        c=mix(needle,vec3(.713,.836,.894),frost*.92);
    }else if(zone==3){
        c=vec3(.82,.48,.128)*clamp(c.g*2.4,.064,.77);
    }
    ALBEDO=c*(1.08-depth*.09);
    EMISSION=c*(.13+.15*depth);
    BACKLIGHT=c*.43;
    ROUGHNESS=1.;
}
