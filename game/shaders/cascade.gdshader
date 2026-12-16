shader_type spatial;
render_mode cull_disabled,unshaded,depth_draw_never;
uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform float t;
void fragment(){
    float age=UV.y;
    float ww=abs(UV.x-.5)*2.;
    vec3 n=texture(noise_tex,vec2(UV.x*.89,age*.88-t*.514)).rgb;
    vec3 sparkle=texture(noise_tex,vec2(UV.x*3.67,age*1.41-t*.98)).rgb;
    float op=(1.-smoothstep(.75,1.,ww+.2*n.g-.1))*(1.-smoothstep(.81,1.,age));
    ALBEDO=mix(vec3(.32,.67,.75),vec3(.93,1.,1.),n.r*.73+sparkle.b*.31);
    ALPHA=op*clamp(n.g*.67+sparkle.b*.53-.12,.0,.86);
}
