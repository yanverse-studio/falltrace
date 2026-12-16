shader_type spatial;
render_mode cull_disabled,unshaded,blend_mix,depth_draw_never;
uniform sampler2D noise_tex: repeat_enable,filter_linear_mipmap;
uniform float t=0.;
varying vec2 seed;
void vertex(){
    seed=INSTANCE_CUSTOM.xy;
}
void fragment(){
    vec2 delta=UV-.5;
    float cloud=texture(noise_tex,UV*.25+seed+vec2(.047*t,-.048*t)).r;
    float core=clamp(1.-dot(delta,delta)*4.,0.,1.);
    ALBEDO=COLOR.rgb;
    ALPHA=COLOR.a*core*core*smoothstep(.07,.74,cloud)*smoothstep(.14,.63,-VERTEX.z);
}
