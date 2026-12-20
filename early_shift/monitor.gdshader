shader_type spatial;
render_mode unshaded, cull_back, fog_disabled;
// A tiny field monitor, not a second camera. The unexpected image is local
// presentation only: this shader cannot modify the list of connected people.
uniform float takeover : hint_range(0.,1.) = 0.;
uniform float walking : hint_range(0.,1.) = 0.;
uniform float sector : hint_range(0.,2.) = 0.;
uniform bool cotton=false;
uniform vec3 reply=vec3(0.);
uniform float sweep : hint_range(0.,1.) = 0.;
uniform float reporting : hint_range(0.,1.) = 0.;
uniform float quiet : hint_range(0.,1.) = 0.;
uniform float off : hint_range(0.,1.) = 0.;
float pane(vec2 p,vec2 s){
    vec2 q=abs(p)-s;
    return 1.-smoothstep(-.004,.004,max(q.x,q.y));
}
float head(vec2 q){
    float hat=pane(q-vec2(0.,-.026),vec2(.055,.008));
    float face=1.-smoothstep(.048,.055,length(q*vec2(1.18,.76)));
    float body=pane(q-vec2(0.,.105),vec2(.071,.055));
    return max(body,max(hat,face));
}
void fragment(){
    vec2 p=UV-.5;
    p*=1.+.22*dot(p,p);
    float offset=.042*(sector-1.);
    float hz=mix(.055,.008,quiet);
    float scan=1.-hz*(1.+sin((p.y+TIME*.006)*215.));
    float floor_line=smoothstep(.035,.055,p.y);
    float l=.10+.10*floor_line+.17*step(.94,fract((p.x+.50)*8.));
    l+=.28*pane(p-vec2(offset,-.172),vec2(.16,.013));
    l+=.11*pane(p-vec2(0.,.117),vec2(.5,.024));
    vec2 a=p-vec2(-.242+walking*.34,0.);
    vec2 b=p-vec2(-.078+walking*.34,.021);
    float silhouette=max(head(a),head(b));
    float intrusion=head((p-vec2(.205,-.032))*.39);
    l=mix(l,.022,silhouette);
    l+=.64*(pane(a-vec2(0.,.092),vec2(.054,.01))+pane(b-vec2(0.,.092),vec2(.054,.01)));
    l=mix(l,.006,takeover*intrusion);
    vec2 eye=p-vec2(.205,-.032);
    eye.x=abs(eye.x)-.046;
    l+=takeover*pane(eye,vec2(.021,.009))*.93*(1.-quiet);
    if (cotton) {
        vec2 q=p-vec2(.205,-.032);
        float ears=1.-smoothstep(.94,1.,length((vec2(abs(q.x),q.y)-vec2(.062,-.108))*vec2(33.,12.)));
        float bunny=max(ears,1.-smoothstep(.11,.116,length(q*vec2(.92,1.15))));
        float smile=1.-smoothstep(.003,.007,abs(length(q-vec2(0.,.016))-.025));
        float ink=1.-smoothstep(.009,.014,length(eye));
        l=mix(l,.89-.72*max(ink,smile*step(.019,q.y)),bunny*takeover);
    }
    // Left and right feeds are patch lines, not player portraits. The short
    // center tick is the hardwired field contact (also drawn on the paper HUD).
    float mains=pane(p-vec2(0.,-.234),vec2(.075,.015));
    float west=pane(p-vec2(-.255,-.234),vec2(.11,.015));
    float east=pane(p-vec2(.255,-.234),vec2(.11,.015));
    float intensity=mix(1.,.58,quiet);
    l+=.17*(west+east+mains)+intensity*dot(vec3(mains,west,east),reply);
    float strip=pane(p-vec2(.70*(walking-.5),.224),vec2(.014,.021));
    l+=reporting*(.20*pane(p-vec2(0.,.224),vec2(.36,.007))+strip*.76);
    vec3 glow=mix(vec3(.35,.92,.62),vec3(1.,.42,.18),takeover*(1.-.65*quiet));
    glow=mix(glow,vec3(1.,.75,.38),sweep*.70);
    float rim=1.-smoothstep(.44,.53,max(abs(p.x),abs(p.y)));
    ALBEDO=mix(vec3(.008,.014,.011),glow*l*scan,rim*(1.-off));
}
