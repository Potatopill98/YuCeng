shader_type sky;
render_mode use_quarter_res_pass;
uniform float night=0.;
uniform vec3 disc=vec3(-.512,.412,-.753);
float noise(vec2 p) {
    vec2 i=floor(p), f=fract(p);
    f=f*f*(3.-2.*f);
    vec4 h=fract(sin(dot(i,vec2(12.865,63.71))+vec4(0.,12.865,63.71,76.575))*3458.99);
    return mix(mix(h.x,h.y,f.x),mix(h.z,h.w,f.x),f.y);
}
void sky(){
    vec3 e=EYEDIR;
    float h=max(0.,e.y);
    vec3 sun=normalize(disc);
    float d=length(e-sun);
    if(AT_QUARTER_RES_PASS){
        vec2 uv=e.xz/max(.082,h+.081);
        float cloud=noise(uv*vec2(1.9,3.1)+12.7)*.62+noise(uv*vec2(5.9,7.1))*.26+noise(uv*vec2(12.,18.))*.12;
        vec3 low=mix(vec3(.917,.425,.198),vec3(.128,.113,.185),night);
        vec3 high=mix(vec3(.13,.211,.337),vec3(.009,.021,.054),night);
        vec3 skycolor=mix(low,high,smoothstep(.19,.87,h));
        skycolor+=vec3(1.,.499,.183)*exp(-d*4.17)*.68*(1.-night);
        vec3 cloudcolor=mix(vec3(.295,.256,.339)+vec3(.882,.406,.131)*exp(-d*2.31),vec3(.034,.047,.092),night);
        COLOR=mix(skycolor,cloudcolor,smoothstep(.49,.72,cloud)*.63);
    } else if (AT_CUBEMAP_PASS) {
        COLOR=mix(vec3(.299,.173,.142),vec3(.021,.034,.071),night);
    } else {
        vec3 col=QUARTER_RES_COLOR.rgb;
        col+=vec3(3.74,1.947,.64)*(1.-smoothstep(.057,.06,d))*(1.-night);
        COLOR=col;
    }
}