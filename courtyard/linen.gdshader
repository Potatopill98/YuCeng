shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D impression : repeat_disable, filter_linear_mipmap;
uniform float clock=0.;
uniform float force=0.;
uniform bool soft=false;
uniform float reveal=0.;
uniform float pattern=0.;
uniform float brush=0.;
varying float crease;
varying float pressure;
varying vec3 warp;
varying vec3 weft;

void vertex(){
    vec2 q=UV-.5;
    float slack=UV.y*UV.y;
    float bend=sin(UV.x*16.+clock*2.+UV.y*3.)*.067 + sin(UV.x*33.+UV.y*.9+1.4*clock)*.023;
    float drape=slack*.117*sin(3.1*clock+UV.x*6.1)+(.15+.7*slack)*bend;
    // The three doors look SOUTH (+Z). The pressure must bulge north,
    // towards the wrong-door player, not away through the actor's boots.
    float hem=smoothstep(.761,.893,UV.y)*(1.-smoothstep(.08,.25,abs(q.x)));
    drape=mix(drape,-.156+.016*bend,hem);
    float pins=min(abs(q.x-.435),abs(q.x+.435));
    VERTEX.y-=.076*smoothstep(.0,.395,pins)*(1.-UV.y);
    // The higher hand reaches the linen before the jaw does. Use the
    // existing reveal interval so the fabric cannot advance the chase.
    float reach=smoothstep(.065,.186,abs(q.x));
    pressure=smoothstep(.126,.98,force+reach*(.134+.23*q.x));
    if(soft){
        vec2 f=(q+vec2(0.,.038))*vec2(3.6,3.);
        float head=exp(-dot(f,f)*2.);
        float nose=exp(-dot(f*vec2(2.7,1.3),f*vec2(2.7,1.3))*9.);
        VERTEX.z+=drape+force*(.32*head+.11*nose);
    }else{
        float relief=textureLod(impression,UV,2.45).a*.46-.082;
        relief*=.928+.072*sin(clock*2.3+5.4*q.x);
        VERTEX.x+=.014*pressure*sin(clock*2.3-1.27+3.*q.x)*(1.-abs(q.x)*2.);
        float side=smoothstep(.289,.499,abs(q.x));
        float roll=sin(7.2*UV.y+6.4*q.x+.53*clock);
        float tug=side*(.82*UV.y+.18*slack);
        VERTEX.x-=sign(q.x)*tug*(.153+.067*roll);
        VERTEX.y+=slack*(.034*sin(17.2*q.x)-.031*cos(34.9*q.x))+.11*tug;
        VERTEX.z+=mix(drape*(1.-.53*pressure)-pressure*relief+.103*tug*roll,-.184+.006*roll,hem);
    }
    VERTEX.z+=brush*.19*exp(-18.*dot(q,q));
    warp=normalize(MODELVIEW_MATRIX[0].xyz);
    weft=normalize(MODELVIEW_MATRIX[1].xyz);
    crease=drape;
}
void fragment(){
    vec4 n=texture(grain,UV*vec2(3.,3.2));
    vec3 cloth=mix(vec3(.718,.623,.477),vec3(.439,.503,.467),n.r);
    float rim=smoothstep(.435,.496,max(abs(UV.x-.5),abs(UV.y-.5)));
    cloth*=1.-rim*.31;
    cloth*=.945+.12*n.g+.97*crease;
    if(soft){
        vec2 p=(UV-vec2(.5,.462))*vec2(3.6,3.);
        float head=exp(-dot(p,p)*2.);
        vec2 eyes=(vec2(abs(p.x),p.y)-vec2(.174,-.09))*vec2(.67,1.);
        float eye=1.-smoothstep(.024,.088,length(eyes));
        float lip=1.-smoothstep(.011,.032,length(vec2(p.x*.17,p.y-.149+2.5*p.x*p.x)));
        cloth=mix(cloth,vec3(.89,.55,.216),head*.78*force);
        cloth*=1.-force*clamp(eye+lip,0.,1.)*.93;
    }else{
        // One offline, shared relief for the raised palms, slack jaw and
        // fluted pulls. No extra pass, skeleton, moving light or shadow.
        vec4 cast=texture(impression,UV);
        vec2 grad=(cast.rg-.5)*7.24638*pressure;
        vec3 pull=normalize(vec3(-grad.x,grad.y,1.));
        NORMAL=normalize(NORMAL+(FRONT_FACING?-1.:1.)*(pull.x*warp+pull.y*weft));
        float cold=dot(pull,vec3(.564,.761,.314));
        float contact=mix(1.,cast.b,pressure);
        float edge_press=1.-smoothstep(.0,.245,min(1.-UV.x,UV.x));
        cloth*=1.-.269*edge_press;
        cloth*=mix(vec3(.623,.775,.840),vec3(.91,.89,.804),n.g);
        cloth*=mix(1.,clamp(.624+.57*cold,.135,1.36),pressure)*contact;
        // Wet pressure transfers from the fingers and brow into the fibres.
        float damp=smoothstep(.175,.51,cast.a+.104*(n.b-.5))*pressure;
        float dragged=texture(impression,UV-vec2(.004*sin(81.*UV.y),.067*n.r)).a;
        float trace=smoothstep(.27,.54,dragged+.068*n.g)*pressure;
        cloth*=mix(vec3(1.),vec3(.41,.25,.21),max(damp,.72*trace));
        cloth*=1.-.45*pressure*smoothstep(.10,.34,length(grad));
        // Worn selvedge and double-stitched red hem. Filter threads out
        // before they can strobe when the sheet is still in the distance.
        vec2 seam=min(UV,1.-UV)*vec2(2.245,1.909);
        float d=min(seam.x,seam.y)+.003*(n.b-.5);
        float px=max(.0008,.59*fwidth(d));
        float piping=1.-smoothstep(.002,.003+px,abs(d-.044));
        float edge=1.-smoothstep(.011,.013+px,abs(d-.021));
        float thread=1.-smoothstep(.001,.0018+px,abs(d-.065));
        float drying=smoothstep(.68,.99,UV.y+.085*(n.r-.5));
        cloth*=mix(vec3(1.),vec3(.39,.178,.122),(.77*edge+.48*piping)*(.8+.2*n.g));
        cloth*=1.-thread*.495;
        cloth*=mix(vec3(1.),vec3(.49,.409,.297),drying*(.68+.32*n.a));
        float thread_fade=1.-smoothstep(.0017,.0048,max(fwidth(UV.x),fwidth(UV.y)));
        float weave=sin(980.*UV.x)*sin(1170.*UV.y);
        cloth*=1.+.086*thread_fade*weave;
        NORMAL=normalize(NORMAL+thread_fade*.055*(sin(980.*UV.x)*warp+sin(1170.*UV.y)*weft));
    }
    // Two parallel hems are readable in greyscale. The false sheet has
    // one cross-shaped mend instead. These stitches deform with the linen.
    vec2 stamp=vec2((UV.x-.5)*1.28,UV.y-.47);
    float aa=clamp(fwidth(stamp.x)+fwidth(stamp.y),.0025,.020);
    float in_box=1.-smoothstep(.108-aa,.108+aa,abs(stamp.y));
    float d_par=abs(abs(stamp.x)-.108);
    float d_crs=abs(abs(stamp.x)-abs(stamp.y)*1.08);
    float d_mark=pattern<1.5?d_par:d_crs;
    float core=(1.-smoothstep(.011-aa,.015+aa,d_mark))*in_box;
    float crease_rim=(1.-smoothstep(.022-aa,.034+aa,d_mark))*in_box*(1.-core);
    // Individual running-stitch dashes + subtle dark pinhole backing for crisp contrast
    // even under direct flashlight glare or low-quality 820x540 scaling.
    float along=pattern<1.5?stamp.y:(stamp.y*1.42);
    float stitch_dash=.55+.45*smoothstep(-.20,.32,cos(along*145.));
    float pinholes=smoothstep(.60,.90,cos(along*145.+3.14159))*core;
    float needle=core*stitch_dash;
    float fabric=smoothstep(.10,.92,reveal);
    cloth*=1.-crease_rim*fabric*.84-pinholes*fabric*.45;
    cloth=mix(cloth,vec3(.065,.035,.018),needle*fabric*.99);
    ALBEDO=cloth;
    BACKLIGHT=cloth*.20;
    ROUGHNESS=mix(.956,.66,needle*fabric);
    EMISSION=cloth*(.034+.135*force)+vec3(.34,.28,.19)*needle*fabric*.05;
}