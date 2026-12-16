shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap;
uniform sampler2D sign_tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
void fragment(){
    vec3 tex=texture(sign_tex,UV).rgb;
    ALBEDO=tex*.93;
    EMISSION=tex*.22;
    ROUGHNESS=.75;
    SPECULAR=.18;
}
