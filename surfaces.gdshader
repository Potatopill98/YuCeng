shader_type spatial;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap_anisotropic;
uniform vec3 pigment : source_color;
uniform int kind;
varying vec3 wp;
varying vec3 wn;
void vertex(){
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
 vec3 a=abs(wn);
 vec2 p=a.y>.6?wp.xz:(a.z>.65?wp.xy:wp.zy);
 vec4 n=texture(grain,p*.113);
 vec4 m=texture(grain,p*.55+vec2(.13,.28));
 float h=wp.y;
 float top=abs(wn.y);
 vec3 col=pigment;
 float rough=.66;
 float metal=0.;
 float bump=(m.b-.5)*.00085;
 float occ=1.;
 float wet=0.;
 float dirt=n.r*.42+n.g*.38+m.g*.20;
 if(kind==1||kind==2||kind==3){
    vec2 scale=kind==1?vec2(.78):kind==2?vec2(.302,.153):vec2(1.25,.42);
    vec2 cell=(p+.013)/scale;
    vec2 edge=(.5-abs(fract(cell)-.5))*scale;
    float d=min(edge.x,edge.y)+.0012*(m.b-.5);
    float px=max(.0007,fwidth(d)*.65);
    float sep=smoothstep(.002-px,.003+px,d);
    float seed=fract(sin(dot(floor(cell),vec2(17.12,52.23)))*2353.46);
    float bevel=smoothstep(.001,.008,d);
    bump+=bevel*.0011;
    if(kind==1){
        wet=smoothstep(.54,.59,n.r*.6+n.g*.25+m.r*.15);
        col*=.67+seed*.14+.26*m.a+.24*n.b;
        col+=vec3(.07)*smoothstep(.74,.8,m.b);
        col*=1.-.42*wet;
        rough=.36+.2*(m.r-.5)-wet*.22;
        bump*=1.-.8*wet;
    }else if(kind==2){
        if(h<1.26)col=vec3(.039,.127,.126);
        else if(h>1.42&&h<1.57)col=vec3(.021,.066,.063);
        if(h<.15)col=vec3(.028,.04,.04);
        col*=.77+.28*seed+.12*n.g;
        rough=.28+.21*n.r;
        bump*=.85;
    }else{
        col*=.63+.38*n.r+.19*n.g;
        rough=.79;
    }
    col*=mix(.22,1.,sep);
    rough=mix(.87,rough,sep);
 }else if(kind==4){
    rough=.26+n.g*.25;
    metal=.64;
    col*=.8+n.b*.24;
 }else if(kind==5){
    float d=abs(fract(h*12.)-.5);
    col*=.35+.65*smoothstep(.01,.16,d);
    metal=.42;
    rough=.43;
    bump+=smoothstep(.0,.23,d)*.004;
 }else{
    col*=.67+.39*n.r+.24*n.b+.19*m.b;
 }
 if(kind==2||kind==0||kind==5){
    vec4 leak=texture(grain,p*vec2(.68,.046));
    float rust=smoothstep(.52,.73,.43*leak.r+.29*leak.g+.23*n.r+.05*m.g+.1*max(0.,h-2.45));
    col=mix(col,col*vec3(.46,.34,.2),rust*(1.-top));
    occ=.5+.5*smoothstep(0.,.36,h);
 }
 if(kind!=4){
    col*=1.-.42*smoothstep(.55,.77,dirt);
    col*=.94+.12*m.a;
 }
 vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
 vec3 r1=cross(dy,NORMAL),r2=cross(NORMAL,dx);
 float det=dot(dx,r1);
 vec3 grad=sign(det)*(dFdx(bump)*r1+dFdy(bump)*r2);
 NORMAL=normalize(max(1e-7,abs(det))*NORMAL-grad);
 ALBEDO=col*occ;
 METALLIC=metal;
 ROUGHNESS=rough;
 SPECULAR=.44;
}
