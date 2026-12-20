shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// One inherited noise field for the whole room. No light, screen or depth reads.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform int stock = 0; // 0 steel fixtures; 1 stamped deck; 2 formwork; 3 roof; 4 sills
uniform bool duty_surfaces = false; // Only set on the old well copies.
varying vec3 wp;
varying vec3 wn;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

// Fade details that project smaller than a pixel, rather than letting seams crawl.
float seam(float d, float radius, float pixel) {
	return (1.0 - smoothstep(radius - pixel, radius + pixel, d))
		* (1.0 - smoothstep(radius * 1.45, radius * 5.0, pixel));
}

void fragment() {
	vec3 axis = abs(wn);
	vec2 p = axis.y > .60 ? wp.xz : (axis.x > .60 ? wp.zy : wp.xy);
	vec2 foot = max(fwidth(p), vec2(.0005));
	float px = max(foot.x, foot.y);
	vec4 fleck = texture(grain, p * .352 + vec2(.44, .15));
	vec4 damp = texture(grain, p * (stock == 2 ? vec2(.113, .023) : vec2(.085, .067)));
	float grit = fleck.b - .50;
	float patina = smoothstep(.53, .81, damp.r * .39 + damp.g * .37 + fleck.r * .24);
	float luma = .92 + .135 * grit + .17 * (damp.b - .36) + .10 * (fleck.a - .45);
	float height = .00052 * grit;
	float rough = .70;
	float metal = .06;
	vec3 dye = COLOR.rgb;
	float h = wp.y;
	float duty_front = duty_surfaces ? smoothstep(-6.0, 8.2, wp.z) : 0.0;
	// Local pools line up with the old overhead bulbs, not with the camera.
	float span = abs(mod(wp.z - 1.40 + 3.25, 6.5) - 3.25);
	span = min(span, min(abs(wp.z - 13.4), abs(wp.z + 22.3)));
	float pool = 1.0 - smoothstep(.06, 3.12, span);
	vec3 temperature = mix(vec3(1., .86, .64), vec3(.73, .94, 1.), smoothstep(-4.6, 2.4, wp.z));
	float reflected = .006;
	if (stock == 1) {
		// Separately clamped heel plates: dark seams, worn double treads, recessed fasteners.
		vec2 panel = vec2(1.70, 1.535);
		vec2 cell = (.50 - abs(fract((p + vec2(.0, .32)) / panel) - .50)) * panel;
		float joint = max(seam(cell.x, .009, foot.x), seam(cell.y, .009, foot.y));
		float d = length(cell - vec2(.065));
		float countersink = seam(d, .024, px);
		float fastener = seam(d, .015, px);
		float aisle = 1.0 - smoothstep(.56, 1.48, abs(wp.x));
		vec2 row = p * 8.5;
		float stagger = mod(floor(row.y), 2.);
		vec2 lug = fract(row + vec2(stagger * .5, .0)) - .50;
		float side = mix(-1., 1., stagger);
		vec2 skew = vec2(lug.x + lug.y * side, lug.y - lug.x * side) * .707;
		float pad = 1.0 - smoothstep(.051, .118, abs(skew.x) + .57 * max(0., abs(skew.y) - .20));
		pad *= 1.0 - smoothstep(.008, .032, px);
		pad *= smoothstep(.025, .10, min(cell.x, cell.y));
		dye = mix(vec3(.304, .361, .342), vec3(.404, .430, .385), .54 * aisle + .46 * fleck.g);
		// Near the duty desk, foot polish is neutral steel, not blue floor paint.
		dye = mix(dye, mix(vec3(.382,.407,.389),vec3(.525,.510,.453),aisle), duty_front * .92);
		dye *= 1.0 - .39 * joint - .38 * countersink + .43 * fastener + .19 * pad;
		float wipe = smoothstep(.53, .70, damp.r * .58 + fleck.g * .25 + damp.g * .17);
		dye *= 1.0 - .20 * wipe;
		rough = mix(.66, .40, wipe) + .10 * pad;
		metal = .17;
		height += .00155 * pad - .0022 * joint - .0012 * countersink;
		reflected = (.009 + pool * (.057 + .039 * wipe)) * (.36 + .64 * aisle) * (1. - joint);
		if (axis.y < .6 || wn.y < -.5) {
			dye = vec3(.218, .265, .261);
			reflected = .002;
		}
	} else if (stock == 2) {
		// Damp cast concrete; shuttering lines and paired tie holes continue across pillars.
		vec2 bay = vec2(2.32, 1.16);
		vec2 edge = (.50 - abs(fract((p + vec2(.32, .19)) / bay) - .50)) * bay;
		float line = max(seam(edge.x, .014, foot.x), seam(edge.y, .012, foot.y));
		float tie = seam(length(edge - vec2(.24, .17)), .036, px);
		float streak = smoothstep(.58, .84, damp.r * .72 + damp.g * .28 + .073 * grit);
		dye = mix(vec3(.26, .334, .322), vec3(.439, .466, .406), smoothstep(1.11, 1.13, h));
		// The dry upper concrete had old lime paint. A dark damp splash band
		// survives below it; this is albedo and not a second light source.
		vec3 lime = mix(vec3(.349,.389,.364),vec3(.572,.529,.444),smoothstep(1.11,1.13,h));
		dye = mix(dye,lime,duty_front);
		dye = mix(dye, vec3(.526, .421, .266), seam(abs(h - 1.136), .032, foot.y) * .67);
		dye *= (1.0 - .27 * line - .49 * tie) * (1.0 - .27 * streak) * (.41 + .59 * smoothstep(-4.40, .80, h));
		rough = .88 - streak * .22;
		metal = .0;
		height += .0016 * (fleck.g - .50) - .0025 * line - .006 * tie;
		reflected = (.008 + .043 * pool) * smoothstep(-2., 1.81, h) * (1. - smoothstep(3.9, 5.48, h));
	} else if (stock == 3) {
		float strake = seam(abs(fract(p.x * 2.45) - .5), .081, foot.x * 2.45);
		dye = mix(vec3(.214,.271,.273),vec3(.390,.387,.331),duty_front) * (1. - .21 * strake);
		height -= .004 * strake;
		reflected = .017 * pool;
	} else if (stock == 4) {
		dye = vec3(.311, .395, .384);
		rough = .49;
		metal = .18;
		reflected = .013;
	} else {
		// Instance RGB is visible paint. Alpha controls passive reflected light, NOT opacity.
		dye *= .84 + .16 * max(0., wn.y) + .08 * axis.x;
		reflected = COLOR.a * (.13 + .16 * pool) * (.62 + .38 * max(0., wn.y));
		metal = .19;
		rough = .52 + .27 * patina;
	}
	dye *= luma;
	dye *= mix(vec3(1.), vec3(.87, .695, .54), patina * (.22 + .50 * (1. - axis.y)));
	dye = clamp(dye, vec3(.01), vec3(.95));
	vec3 paint = OUTPUT_IS_SRGB ? dye : pow(dye, vec3(2.2));
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 along = cross(dy, NORMAL);
	vec3 across = cross(NORMAL, dx);
	float det = dot(dx, along);
	vec3 tilt = sign(det) * (dFdx(height) * along + dFdy(height) * across);
	NORMAL = normalize(max(1e-7, abs(det)) * NORMAL - tilt);
	ALBEDO = paint;
	METALLIC = metal;
	ROUGHNESS = rough;
	SPECULAR = .35;
	EMISSION = paint * reflected * temperature;
}