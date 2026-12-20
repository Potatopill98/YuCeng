shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
varying vec3 wp;
varying vec3 wn;
varying vec4 finish;
void vertex(){
    finish=INSTANCE_CUSTOM;
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
    vec3 a=abs(wn);
    vec2 plane=a.y>.61?wp.xz:(a.z>.61?wp.xy:wp.zy);
    vec4 n=texture(grain,plane*.081+vec2(.033,.62));
    vec4 grit=texture(grain,plane*.714);
    int k=int(finish.a+.25);
    float height=wp.y;
    float weather=n.r*.58+n.g*.23+grit.b*.19;
    float fade=smoothstep(.18,.82,weather);
    vec3 c=finish.rgb*(.82+.22*n.b+.072*grit.a);
    ROUGHNESS=.79;
    SPECULAR=.32;
    if (k==0 || k==1) {
        vec2 dim=(k==0?vec2(.298,.122):vec2(1.33,1.086));
        vec2 uv=(plane+.002*(grit.rb-.5))/dim;
        if (k==0) uv.x+=.5*mod(floor(uv.y),2.);
        vec2 seam=(.5-abs(fract(uv)-.5))*dim;
        float d=min(seam.x,seam.y);
        float px=max(.0004,fwidth(d)*.58);
        float tile=smoothstep(.003-px,.006+px,d);
        float h=fract(sin(dot(floor(uv),vec2(45.82,21.57)))*16632.8);
        float relief=1.-smoothstep(.003,.032,d);
        c*=.82+.19*h;
        c*=mix(.73,1.,tile);
        if(k==0) {
            // Rainwater gathers below the zinc ledges.
            float leak=texture(grain,plane*vec2(.52,.037)).g;
            float band=1.-smoothstep(.08,1.49,mod(3.37-height,2.92));
            c*=1.-.35*band*smoothstep(.39,.71,leak);
            c=mix(c,c*vec3(.77,.71,.68),.72*fade);
            c*=.7+.30*smoothstep(1.52,2.22,height);
            c*=1.-.24*band-.19*relief;
            c*=1.-.1*smoothstep(.48,.76,leak+grit.r*.07);
        } else {
            float wet=smoothstep(.51,.66,weather);
            ROUGHNESS=mix(.79,.26,wet);
            c*=1.-.25*wet;
            float pile=smoothstep(10.,15.5,abs(wp.x))+smoothstep(7.93,11.85,-wp.z);
            c*=1.-.32*clamp(pile,0.,1.);
            // Painted winding shadow break, always legible in shadowless mode.
            float edge=wp.x+.65*wp.z+1.62;
            float sun=smoothstep(-.07,.04,edge)*(1.-smoothstep(6.65,6.84,edge));
            c*=mix(vec3(.93,.945,.97),vec3(1.13,1.047,.97),sun);
            c*=1.-.14*relief;
            if(wp.z< -7.45){
                float x=abs(mod(wp.x+4.5,9.)-4.5);
                float eave=1.-smoothstep(.55,2.48,x);
                float recess=1.-smoothstep(.0,3.86,wp.z+11.45);
                c*=1.-.37*eave*recess;
                EMISSION=vec3(.046,.031,.014)*eave*eave*recess*(.28+.72*wet);
            }
        }
    } else if (k==3) {
        ROUGHNESS=.42+.28*fade;
        METALLIC=.56;
        c=mix(c,c*vec3(1.16,.64,.44),smoothstep(.57,.8,weather));
    } else if(k==4) {
        c*=.7+.43*texture(grain,plane*vec2(.28,2.9)).b;
        ROUGHNESS=.58;
    } else if(k==5) {
        // Old wired glass. Frost catches the cool sky; each lower gate
        // gets a little warm spill from the practical under its canopy.
        vec3 r=reflect(-normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz),normalize(wn));
        float frost=.62*n.r+.38*grit.g;
        float roof=smoothstep(-.1,.56,r.y);
        float sill=smoothstep(.75,2.4,height);
        float streak=smoothstep(.27,.71,n.g+grit.a*.12);
        c*=.39+.29*frost;
        EMISSION=vec3(.079,.114,.149)*roof*(.38+.46*frost)*(.6+.4*sill);
        ROUGHNESS=.21+.31*streak;
        SPECULAR=.48;
        if(wp.z< -11.18 && wp.z> -11.26 && height<2.42){
            float x=mod(wp.x+4.5,9.)-4.5;
            vec2 cell=fract((vec2(x,height)+.003*(grit.rb-.5))*vec2(19.,21.));
            vec2 dist=abs(cell-.5);
            float d=min(dist.x,dist.y);
            float px=max(.008,fwidth(d)*.57);
            float line=(1.-smoothstep(.012-px,.028+px,d))*(1.-smoothstep(.13,.41,px));
            float fog=.21+.43*n.g+.32*grit.a;
            float run=texture(grain,vec2(wp.x*1.6,height*.065)).r;
            float droplets=smoothstep(.38,.69,.72*run+.28*grit.r);
            float welt=1.-smoothstep(.0,.117,min(2.375-height,height-1.243));
            float under=smoothstep(1.643,2.42,height);
            float warm=(1.-smoothstep(.0,1.32,abs(x)))*smoothstep(1.54,2.41,height);
            EMISSION=vec3(.025,.053,.064)*(fog+.39*roof)*(.56+.38*under)+vec3(.091,.054,.026)*warm;
            EMISSION*=(.79-.155*line+.48*droplets)*(1.-.29*welt);
            ROUGHNESS=.33+.27*droplets;
            c*=1.-.18*line;
        }

    } else if(k==6) {
        float flake=smoothstep(.622,.71,weather);
        c=mix(c,c*vec3(.56,.49,.41),flake);
        ROUGHNESS=.61+.24*flake;
    } else if(k==7) {
        EMISSION=c*2.32;
    } else if(k==8) {
        ROUGHNESS=.93;
        BACKLIGHT=c*.36;
    } else if(k==9){
        // Vitreous enamel with dark pebbled pits, not a luminous HUD panel.
        float crack=smoothstep(.75,.81,.55*grit.a+.45*n.r);
        c*=.75+.24*grit.g+.21*n.a;
        c=mix(c,vec3(.104,.052,.025),crack*.7);
        ROUGHNESS=.48+.18*grit.g;
        SPECULAR=.23;
        EMISSION=c*.22;
    } else if(k==10){
        float tarnish=smoothstep(.45,.7,weather*.6+.4*grit.a);
        c*=mix(vec3(1.),vec3(.55,.36,.185),tarnish);
        ROUGHNESS=.39+.33*tarnish;
        METALLIC=.39;
        EMISSION=c*.138;
    } else if(k==11){
        EMISSION=c*(1.73+.4*n.g);
        ROUGHNESS=.84;
        SPECULAR=.13;

    }
    if (k==0||k==2||k==6) {
        float vertical=1.-smoothstep(.6,.8,a.y);
        c*=1.-vertical*(.18*fade+.28*(1.-smoothstep(0.,.45,height)));
    }
    ALBEDO=c;
}