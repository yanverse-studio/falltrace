shader_type spatial;
render_mode cull_disabled;
uniform vec4 tint : source_color = vec4(.105,.121,.118,1.);
uniform vec2 bend=vec2(0.);
void vertex(){
    // Lines fixed at the ferrules can bow under inertia, but never shift at the ends.
    float k=sin(UV.y * PI);
    VERTEX.xy += bend*k*k;
}
void fragment(){
    ALBEDO=tint.rgb;
    ROUGHNESS=.53;
    SPECULAR=.46;
}
