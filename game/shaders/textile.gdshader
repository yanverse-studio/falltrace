shader_type spatial;
render_mode cull_disabled;
uniform sampler2D weave: filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_tex: filter_linear_mipmap, repeat_enable;
uniform float texture_depth=.4;
uniform float gloss=.23;
uniform float wet=0.;
uniform float silty=0.;
varying vec3 location;
void vertex(){location=VERTEX;}
void fragment(){
    float n=texture(weave,UV*vec2(.57,.38)).r;
    vec2 st=vec2(location.x+.26*location.z,location.y-.48*location.z);
    vec3 marks=texture(noise_tex,st*3.44).rgb;
    float dirt=smoothstep(.71,.86,marks.b*.71+marks.g*.22+n*.1)*clamp(silty*1.47,.0,1.);
    float water=wet*(.42+.58*smoothstep(.4,.87,marks.r));
    vec3 surface=COLOR.rgb*(1.+(n-.5)*texture_depth);
    ALBEDO=mix(surface*(1.-wet*.22),vec3(.165,.096,.054)*marks.r,dirt);
    ROUGHNESS=mix(1.-gloss+.16*(n-.5),.12,water);
    SPECULAR=.28+.12*gloss+water*.49;
    RIM=.1;
    RIM_TINT=.71;
}
