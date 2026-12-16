shader_type spatial;
render_mode cull_disabled;
uniform float t=0.;
void vertex(){
    float x=max(0.,VERTEX.x-.47);
    VERTEX.y+=x*(.053*sin(t*10.-6.1*x)+.027*cos(t*14.-9.6*x)-.049*x);
    VERTEX.z+=x*(.109*cos(t*5.4-3.33*x)+.067*sin(t*6.82-x*2.79));
}
void fragment(){
    ALBEDO=COLOR.rgb;
    EMISSION=COLOR.rgb*.29;
    ROUGHNESS=.85;
}
