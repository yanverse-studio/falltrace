shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
void fragment(){
    float a=length(UV*2.-1.);
    ALBEDO=vec3(.94,.991,1.);
    ALPHA=(1.-smoothstep(.27,1.,a))*COLOR.a;
}
