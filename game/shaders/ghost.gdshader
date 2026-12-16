shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
uniform float strength=1.;
void fragment(){
    float edge=pow(1.-abs(dot(normalize(NORMAL),VIEW)),1.8);
    float trace=.43+.15*sin(FRAGCOORD.y*2.1);
    ALBEDO=vec3(.31,.915,1.);
    ALPHA=strength*(trace*.33+.71*edge);
}
