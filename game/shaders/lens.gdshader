shader_type canvas_item;
render_mode unshaded;
uniform sampler2D viewport_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform sampler2D noise_tex : repeat_enable, filter_linear;
uniform float velocity=0.;
uniform float burst=0.;
uniform float crash=0.;
uniform float rain=0.;
uniform float blink=0.;
uniform float t=0.;
uniform float splash=0.;
uniform float age=0.;
uniform float lean=0.;
uniform float skid=0.;
uniform float fade=0.;
uniform float park=0.;
uniform float blur_amount=1.;
uniform vec2 sun_uv=vec2(.65,-.15);
uniform float shaft=0.;
vec2 h22(vec2 a){return fract(sin(vec2(dot(a,vec2(72.989,29.235)),dot(a,vec2(21.672,91.1))))*4234.141);}
void fragment(){
    vec2 uv=SCREEN_UV;
    vec2 ray=uv-vec2(.50,.434);
    vec2 metric=vec2(ray.x*1.23,ray.y);
    float r=length(metric);
    float edge=smoothstep(.21,.72,r);
    float peripheral=edge*(1.-smoothstep(.64,.94,uv.y));
    // Peaks barely move against the sky. Concentrate the rush at wheel height.
    float amount=blur_amount*clamp(velocity*.81+burst*.64,0.,1.3)*peripheral*(.22+.78*smoothstep(.19,.55,uv.y));
    float drops=0.;
    if(rain>.015){
        vec2 rain_uv=vec2(uv.x*13.+uv.y*.53,(uv.y-.025*t)*7.35);
        vec2 rr=h22(floor(rain_uv));
        vec2 dv=fract(rain_uv)-.125-.75*rr;
        dv.y*=.87;
        float a=smoothstep(.895,1.,rr.y)*(.042+rr.x*.096);
        float drop=1.-smoothstep(a*.4,a+.017,length(dv));
        uv+=dv*drop*rain*.093;
        vec2 dr=vec2(uv.x*3.6+uv.y*.45,uv.y*.21-t*.44);
        float streak=smoothstep(.862,.98,texture(noise_tex,dr).g)+smoothstep(.885,.99,texture(noise_tex,dr*1.62+vec2(.13,t*.31)).g);
        drops=rain*(streak*.179+drop*(.041-2.86*dv.y));
    }
    // Large drops are thrown from the front tyre, hit the edge of the lens,
    // refract the scene and run down. Keep the vanishing point clean.
    float spray=0.;
    float dirt=0.;
    if(splash>.001){
        float fan=(1.-smoothstep(.05,.51,age))*splash;
        vec2 jet=uv-vec2(.5+lean*.09,1.047-age*.33);
        float arc=sin(atan(abs(jet.x),-jet.y)*2.);
        vec3 grain=texture(noise_tex,vec2(atan(jet.y,jet.x)*2.2,length(jet)*2.3-age*3.8)).rgb;
        spray=fan*arc*arc*smoothstep(.31,.92,grain.r+grain.g*.52)*(.13+edge*.7);
        for(int k=0;k<2;k++){
            float scale=k==0?1.:2.38;
            vec2 pos=vec2(uv.x+uv.y*.046,(uv.y-.063*age*age))*vec2(10.6,6.)*scale+float(k)*.28;
            vec2 rn=h22(floor(pos)+vec2(1.33,2.53)+floor(lean*3.));
            vec2 z=fract(pos)-.24-.52*rn;
            z.y*=.76;
            float a=.032+.153*rn.y;
            float mask=(1.-smoothstep(a*.81,a+.016,length(z)))*smoothstep(.46,.8,rn.x)*splash*smoothstep(.17,.46,r);
            uv+=mask*(z*.154/scale+vec2(0.,.008));
            drops+=mask*(.12-.71*z.y+.33*smoothstep(.62,.97,-z.y/a));
            dirt+=mask*smoothstep(.79,.91,rn.y)*.48;
        }
    }
    vec3 col=texture(viewport_tex,uv).rgb;
    if(amount>.014){
        vec2 v=(ray+vec2(skid*1.65,0.))*(.0085*amount);
        col=(col*2.+texture(viewport_tex,uv+v).rgb+texture(viewport_tex,uv+v*2.).rgb+texture(viewport_tex,uv+v*3.3).rgb+texture(viewport_tex,uv+v*4.5).rgb)/6.;
    }
    // Small, warm glints and shallow rays from bright sky gaps, kept above the bars.
    if(shaft>.012 && uv.y<.65){
        vec2 step0=(sun_uv-uv)*.052;
        vec2 w=uv+step0*fract(52.982*fract(dot(FRAGCOORD.xy,vec2(.0671,.005837))));
        float scatter=0.;
        for(int i=0;i<7;i++){
            w+=step0;
            scatter+=smoothstep(.74,.98,texture(viewport_tex,clamp(w,.006,.992)).g);
        }
        float glow=clamp(1.05-distance(uv,sun_uv)*1.32,0.,1.);
        col+=shaft*vec3(1.,.812,.516)*(.012*scatter+.046*glow*glow)*(1.-smoothstep(.49,.65,uv.y));
    }
    float l=dot(col,vec3(.25,.65,.10));
    col=(col-vec3(.402,.41,.408))*vec3(1.046,1.074,1.061)+vec3(.395,.409,.412);
    col+=vec3(.002,.011,.014)*(1.-l)+vec3(.022,.009,-.015)*l;
    col*=1.-(.24+park*.27)*edge;
    col+=vec3(.77,.94,.21)*.091*edge*blink+vec3(.084,.09,.055)*burst*peripheral;
    col+=drops;
    col=mix(col,vec3(.744,.861,.872),spray);
    col=mix(col,vec3(.158,.118,.071),dirt);
    col=mix(col,vec3(.59,.087,.036),edge*.57*crash);
    col=mix(col,vec3(.025,.045,.051),fade);
    COLOR=vec4(col,1.);
}
