shader_type spatial;
render_mode unshaded, cull_disabled;

// Dusk is a single projected strip per thread, not a second light or
// shadow map. The little cut-outs are visibly oriented even on pause.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float clock = 0.0;
uniform float dusk = 0.0;
uniform bool quiet = false;
// 0 = window cast, 1 = false return, 2 = going out, 3 = gathered hem,
// 4 = loose knot, 5 = bell flash, 6 = seated knot.
instance uniform float stitch = 0.0;
varying vec2 local;
varying float span;

void vertex(){
    local = vec2(VERTEX.x, -VERTEX.z);
    span = length(MODEL_MATRIX[2].xyz);
}

void fragment(){
    float x = local.x;
    float along = (local.y + .5) * span;
    vec3 fibre = texture(grain,vec2(x * .87, along * .49)).rgb;
    float exposure = mix(1.0,.68,dusk);
    vec3 soot = vec3(.017,.026,.033);
    vec3 copper = vec3(.98,.47,.095);
    vec3 flax = vec3(1.13,.91,.54);
    vec3 zinc = vec3(.41,.54,.56);
    vec3 finish;
    if(stitch > 3.5){
        vec2 p = vec2(x,local.y*.724);
        // A folded figure-of-eight with two binding threads and a rivet.
        vec2 hoop = vec2(abs(p.x)-.182,p.y+.06*sin(7.3*p.x));
        float seam = abs(length(hoop*vec2(1.,1.24))-.176);
        float band = 1.-smoothstep(.041,.052,seam);
        float welt = 1.-smoothstep(.007,.017,abs(seam-.027));
        float pin = 1.-smoothstep(.023,.036,abs(abs(p.x)-.04));
        float border = max(abs(p.x)*1.35,abs(p.y)*1.85);
        float cut = 1.-smoothstep(.012,.028,abs(border-.578));
        vec3 pigment = stitch > 5.5 ? zinc : stitch > 4.5 ? copper : vec3(.75,.60,.38);
        finish = mix(soot, pigment * .39,cut);
        finish = mix(finish,pigment*(.64+welt*.77),band);
        finish = mix(finish,flax,pin*(1.-smoothstep(.083,.102,abs(p.y))));
        if(stitch > 4.5 && stitch < 5.5) finish += copper*(.17+.48*band);
    }else{
        float side = abs(x+(fibre.r-.5)*.026);
        if(side>.457+.036*fibre.b) discard;
        bool outgoing = stitch > 1.5 && stitch < 2.5;
        bool returned = stitch > .5 && stitch < 1.5;
        bool joined = stitch > 2.5;
        float travel = (returned ? -along : along);
        float motion = joined ? 0. : clock * (quiet ? .47 : .96);
        float d = abs(fract((travel-motion+side*.68)*1.148+.5)-.5);
        float aa = clamp(fwidth(d)*.51,.01,.12);
        float arrow = (1.-smoothstep(.067-aa,.068+aa,d))*(1.-smoothstep(.236,.306,side));
        float hem = 1.-smoothstep(.014,.035,abs(side-.361));
        float line = 1.-smoothstep(.012,.032,abs(side-.422));
        float woven = .59+.41*smoothstep(-.34,.23,sin(along*42.));
        vec3 trim = outgoing ? copper : returned ? zinc*.47 : joined ? zinc*.35 : flax*.74;
        finish = mix(soot,trim,(hem* woven + line*.58));
        finish = mix(finish, outgoing ? flax*1.17 : trim,arrow*(joined?.19:1.));
        if(outgoing) finish += copper*.15*(1.-side);
        if(stitch<.5) finish += vec3(.28,.102,.015)*(1.-side);
    }
    ALBEDO = finish * (.794+.173*fibre.g+.09*fibre.r) * exposure;
}
