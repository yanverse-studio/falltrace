shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;

uniform sampler2D noise_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D base_map : source_color, filter_linear_mipmap, repeat_enable;
uniform int zone = 0;
varying vec3 wp;
varying vec3 wn;

void vertex(){
    wp = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
    wn = MODEL_NORMAL_MATRIX * NORMAL;
}

void fragment(){
    // The same bank continues across many trail sections. Use world space
    // for the erosion, snow line, strata and fine grit to avoid tile seams.
    vec3 n = normalize(wn);
    vec2 uv = wp.xz + wp.y * vec2(.32,.57);
    vec3 drainage = texture(noise_tex,uv * .008).rgb - .5;
    vec3 brush = texture(noise_tex,uv * .081 + drainage.rb * .13).rgb - .5;
    vec2 wall = vec2(wp.z * .073 + wp.x * .061, wp.y * .051);
    float stone = texture(base_map,wall + drainage.rb * .27).g;
    float up = n.y + drainage.r * .59 + brush.g * .42;
    vec3 rock = vec3(.089,.115,.127) * (.46 + 4.7 * stone);
    float line = COLOR.g + drainage.g * .41;
    vec3 c;
    if (zone == 3) {
        float layer = wp.y * .39 + wp.z * .026 + drainage.g * 1.19;
        float strata = sin(layer) * .31 + sin(layer * 3.1) * .13;
        c = mix(vec3(.196,.045,.025),vec3(.47,.15,.054),.51+strata);
        c *= .92 + drainage.b + 1.4 * stone;
        c = mix(c,vec3(.69,.327,.14),smoothstep(.76,.97,up) * .67);
    } else {
        vec3 pine = mix(vec3(.008,.049,.041),vec3(.067,.167,.072),COLOR.b);
        pine *= .77 + brush.b * 1.49 + drainage.g * .69;
        vec3 low = mix(rock,pine,smoothstep(.42,.77,up));
        float snow = zone == 2 ? .85 : smoothstep(.41,.81,line);
        if (zone == 1) snow *= .15;
        if (zone == 0) snow = 0.;
        c = mix(low,vec3(.72,.85,.91) * (.96+brush.b*.17),snow*smoothstep(.25,.64,up));
    }
    vec3 scree = zone == 2 ? vec3(.54,.79,.89) : vec3(.34,.29,.215);
    c = mix(scree,c,smoothstep(.01,.6,COLOR.r + brush.r*.4));
    ALBEDO = c * (.92 + .36*drainage.r);
    ROUGHNESS = 1.;
    NORMAL = normalize((VIEW_MATRIX*vec4(n+.19*brush+.23*drainage,0.)).xyz);
}
