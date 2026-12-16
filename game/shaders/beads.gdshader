shader_type spatial;
render_mode cull_disabled,unshaded;
void fragment(){
    float k=pow(1.-abs(dot(NORMAL,VIEW)),1.7);
    ALBEDO=COLOR.rgb*(.47+.92*k)+vec3(.26,.27,.29)*smoothstep(.61,.88,NORMAL.y);
}
