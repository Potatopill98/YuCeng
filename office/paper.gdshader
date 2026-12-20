shader_type spatial;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 pigment;
uniform int kind;
varying vec3 world;
varying vec3 orientation;

void vertex() {
    world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
    orientation = MODEL_NORMAL_MATRIX * NORMAL;
}
float line(float x, float width) {
    float px = max(.00001,fwidth(x));
    return 1.-smoothstep(width-px,width+px,abs(fract(x+.5)-.5));
}
void fragment() {
    vec3 n = abs(normalize(orientation));
    vec2 p = n.y > .6 ? world.xz : (n.x > .6 ? world.zy : world.xy);
    vec4 a = texture(grain,p*.107);
    vec4 b = texture(grain,p*.85);
    float y = world.y;
    vec3 c = pow(pigment,vec3(1.8));
    float rough = .84;
    float bump = b.g*.0005;
    if (kind==14 || kind==15) {
        vec4 fiber=texture(grain,UV*vec2(3.0,2.0));
        if (kind==14) {
            float threads=sin(1200.0*UV.x+sin(780.0*UV.y));
            c*=.65+.35*fiber.b+.3*fiber.a+.06*threads;
            rough=.86;
            bump+=fiber.g*.00085;
        } else {
            c*=.64+.38*fiber.r+.28*fiber.b;
            METALLIC=.63;
            rough=.29+.32*fiber.g;
        }
    } else if (kind==10) {
        // Faded paper with paired wheat stalks and irregular seams.
        float x = p.x+.0015*(b.g-.5);
        float v = y*8.;
        float u = abs(fract(x*6.)-.5);
        float stalk = line(x*6.-.5,.023);
        float tooth = line(v-u*1.6,.115)*(1.-smoothstep(.27,.37,u));
        float second = line(v-u*1.6+.30,.031)*(1.-smoothstep(.23,.28,u));
        float print_ink = max(stalk,max(tooth,second))*(1.-smoothstep(.09,.48,fwidth(v)));
        float seam = line(x/.5,.0025);
        c *= 1.-.20*print_ink-.34*seam;
        c *= .68+.39*a.r+.22*b.a;
        float damp = texture(grain,vec2(x*.31,y*.047)).g;
        float grime = smoothstep(.51,.83,damp*.65+a.r*.35+max(.0,.6-y)*.31);
        c *= mix(vec3(1.),vec3(.55,.42,.27),grime);
        c *= .56+.44*smoothstep(.0,.44,min(y,3.05-y));
        bump += print_ink*.00046-seam*.001;
    } else if (kind==11) {
        vec2 uv = p*2.;
        float joint = max(line(uv.x,.004),line(uv.y,.004));
        float weave = mod(floor(uv.x)+floor(uv.y),2.);
        vec4 floss = texture(grain,mix(p,p.yx,weave)*vec2(.72,.27));
        float stain = smoothstep(.60,.74,a.r*.67+a.b*.23+b.r*.1);
        c *= (.45+.46*b.a+.5*floss.b+.21*floss.r-.14*joint+.047*weave);
        c *= 1.-.32*stain;
        rough = .91-.32*stain;
        bump = floss.a*.0011+b.g*.0016;
    } else if (kind==12) {
        vec2 uv = p/.6;
        float gap = max(line(uv.x,.013),line(uv.y,.013));
        float edge = max(line(uv.x,.024),line(uv.y,.024));
        float spots = smoothstep(.76,.90,b.a);
        c *= .8+.21*a.g+.19*b.r-.48*gap-.29*spots+.15*edge;
        c *= mix(vec3(1.),vec3(.49,.34,.21),smoothstep(.725,.96,a.r+.08*b.g));
        bump -= gap*.003+spots*.001;
    } else if (kind==13) {
        vec2 wood = vec2(p.x*.062,p.y*.94);
        c *= .57+.73*texture(grain,wood).g+.14*b.a;
        rough = .43;
    } else {
        c *= .83+.18*b.g+.12*a.g;
        rough = .52;
    }
    vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX);
    vec3 h = cross(dy,NORMAL), k = cross(NORMAL,dx);
    float d = dot(dx,h);
    NORMAL = normalize(max(1.e-8,abs(d))*NORMAL-sign(d)*(dFdx(bump)*h+dFdy(bump)*k));
    ROUGHNESS = rough;
    ALBEDO = c;
}

