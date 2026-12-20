shader_type spatial;
// One opaque, local finish for the registry desk. The shared grain is already
// resident in this level. RGB = pigment, A = integer stock code (not opacity).
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 local_pos;
varying vec3 face;

void vertex() {
    local_pos = VERTEX;
    face = NORMAL;
}

void fragment() {
    int stock = int(255.0 * COLOR.a + 0.5);
    vec3 n = abs(face);
    vec2 p = n.y > .7 ? local_pos.xz : (n.x > .7 ? local_pos.zy : local_pos.xy);
    vec4 tooth = texture(grain, p * .72);
    vec3 paint = COLOR.rgb * COLOR.rgb;
    float rough = .65;
    float spec = .25;
    vec3 lit = vec3(0.);
    float metal = 0.;
    if (stock == 1 || stock == 2) {
        // Grain follows the cut of each rail, not the world or a stretched UV.
        vec2 cut = (stock == 1 ? p : p.yx) * vec2(.19,2.95);
        cut.y += .057 * tooth.g + .014 * sin(cut.x * 20.);
        vec4 fiber = texture(grain,cut);
        paint *= .61 + .52*fiber.g + .20*fiber.b + .11*tooth.a;
        rough = .47 + .12*tooth.g;
        spec = .34;
    } else if (stock == 3) {
        // Brushed, oxidised brass. Keep a broad highlight under the torch.
        vec4 brush = texture(grain,p*vec2(.35,4.2));
        paint *= .80 + .34*brush.r + .09*tooth.g;
        rough = .36 + .18*brush.b;
        metal = .49;
        spec = .42;
    } else if (stock == 4) {
        // Etched letters sit on a non-glossy, baked enamel face.
        paint *= .87 + .18*tooth.b + .07*tooth.r;
        lit = .19*paint;
        spec = .06;
        rough = .9;
    } else if (stock == 5) {
        // Warm opal registration strip, no added light sources.
        paint *= .96 + .07*tooth.g;
        lit = paint * .49;
        rough = .8;
        spec = .11;
    } else if (stock == 6) {
        // Phosphor behind bowed glass. Filter the raster as distance increases.
        vec2 uv = vec2(local_pos.x / .633, (1.574-local_pos.y) / .201);
        float rim = clamp(pow(abs(uv.x),6.)+pow(abs(uv.y),6.),0.,1.);
        float scan = uv.y*(1.+.017*uv.x*uv.x)*47.;
        float filter_width = max(.001,fwidth(scan));
        float lines = .055*cos(scan*6.283185)*(1.-smoothstep(.18,.62,filter_width));
        float halo = exp(-dot(uv*vec2(1.32,1.18),uv*vec2(1.32,1.18)));
        float upper = 1.-smoothstep(.0,.24,abs(uv.y+.79-.11*uv.x*uv.x));
        lit = paint*(.17 + .32*halo - .12*rim + lines) + vec3(.005,.011,.009)*upper;
        paint *= .22;
        spec = .095;
        rough = .59;
    } else if (stock == 7) {
        paint *= .91+.19*tooth.b;
        rough = .9;
        spec = .08;
    } else if (stock == 8) {
        // Clock face and faded phenolic labels. Low enough for alarm light to tint.
        lit = paint*.105;
        rough = .77;
        spec = .12;
    } else if (stock == 9) {
        paint *= .97+.09*tooth.g;
        rough = .4+.12*tooth.a;
        spec = .34;
    } else {
        float wear = smoothstep(.59,.84,.65*tooth.g+.35*tooth.a);
        paint = mix(paint*(.87+.20*tooth.b+.056*tooth.g),vec3(.14,.117,.081),wear*.25);
        rough = .59+.21*tooth.a;
    }
    ALBEDO = paint;
    METALLIC = metal;
    SPECULAR = spec;
    ROUGHNESS = rough;
    EMISSION = lit;
}
