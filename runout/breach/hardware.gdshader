shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Unified commercial PBR shader for Chapter 8 industrial machinery, doors,
// trolleys, pipes, barricades, and beacons. Eliminates untextured greybox look
// with triplanar grime, chipped-paint metal wear, and screen-derivative normal relief.
uniform sampler2D grime : filter_linear_mipmap, repeat_enable;
uniform vec3 tint : source_color = vec3(0.32, 0.38, 0.40);
uniform vec3 accent : source_color = vec3(0.95, 0.62, 0.16);
uniform int kind = 0;
uniform float glow = 0.0;
uniform float power_loss = 0.0;
uniform float plush = 0.0;

varying vec3 wp;
varying vec3 wn;
varying vec3 lp;

void vertex() {
	lp = VERTEX;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 an = abs(wn);
	vec2 st = an.y > 0.65 ? wp.xz : (an.x > 0.65 ? wp.zy : wp.xy);
	vec3 g1 = texture(grime, st * 0.58).rgb;
	vec3 g2 = texture(grime, st * vec2(1.45, 0.42) + vec2(0.27, 0.63)).rgb;
	float dirt = smoothstep(0.36, 0.78, g1.r * 0.62 + g2.g * 0.38);
	float scratch = smoothstep(0.68, 0.86, g2.r * 0.7 + g1.b * 0.3);

	vec3 col = tint;
	float rough = 0.46;
	float metal = 0.35;
	float height_mm = 0.0;
	vec3 em = vec3(0.0);

	if (kind == 0) {
		// Bolted & painted industrial armor steel with recessed panel seams & chipped edges.
		vec2 cell = fract(st / vec2(0.85, 0.85));
		vec2 sep = min(cell, 1.0 - cell) * 0.85;
		float edge = min(sep.x, sep.y);
		float seam = smoothstep(0.008, 0.022, edge);
		float bolt = 1.0 - smoothstep(0.014, 0.030, length(min(cell, 1.0 - cell) * 0.85 - vec2(0.06)));
		col *= (0.72 + 0.34 * g1.b) * (0.48 + 0.52 * seam);
		col = mix(col, col * vec3(0.56, 0.36, 0.24), dirt * 0.52);
		col = mix(col, vec3(0.66, 0.70, 0.72), scratch * 0.38 + bolt * 0.32);
		metal = mix(0.34, 0.78, scratch * 0.6 + bolt * 0.5);
		rough = mix(0.34, 0.74, dirt) - scratch * 0.14;
		height_mm = 2.4 * seam + 1.8 * bolt + 0.75 * g1.g;
	} else if (kind == 1) {
		// Weathered diagonal industrial hazard chevron steel (black & amber/red paint).
		float band = fract((st.x + st.y) * 2.35);
		float stripe = smoothstep(0.45, 0.50, band) * (1.0 - smoothstep(0.95, 1.0, band));
		vec3 stripe_col = mix(vec3(0.09, 0.11, 0.12), accent, stripe);
		stripe_col *= 0.76 + 0.30 * g1.b;
		stripe_col = mix(stripe_col, vec3(0.36, 0.34, 0.32), scratch * 0.35);
		stripe_col *= 1.0 - dirt * 0.34;
		col = stripe_col;
		metal = mix(0.24, 0.62, scratch);
		rough = mix(0.36, 0.72, dirt);
		height_mm = 0.85 * stripe + 1.1 * g2.b;
		em += accent * stripe * glow * 0.45;
	} else if (kind == 2) {
		// Corrugated horizontal blast-door / heavy shutter ribs.
		float rib = sin(st.y * 28.0);
		float ridge = smoothstep(-0.35, 0.45, rib);
		col *= (0.62 + 0.44 * ridge) * (0.74 + 0.32 * g1.r);
		col = mix(col, col * vec3(0.55, 0.34, 0.22), dirt * 0.48);
		metal = 0.52 + 0.22 * scratch;
		rough = mix(0.32, 0.68, dirt);
		height_mm = 3.2 * ridge + 0.65 * g2.r;
	} else if (kind == 3) {
		// Brushed machined metal / pressure pipe / hydraulic chrome rod.
		float streak = g2.g * 0.55 + g1.r * 0.45;
		float weld = 1.0 - smoothstep(0.02, 0.055, abs(fract(st.x * 0.8) - 0.5));
		col *= 0.78 + 0.35 * streak;
		col = mix(col, col * vec3(0.62, 0.40, 0.26), dirt * 0.36 + weld * 0.25);
		metal = 0.72 - dirt * 0.25;
		rough = clamp(0.18 + dirt * 0.42 + weld * 0.2, 0.14, 0.82);
		height_mm = 1.6 * weld + 0.55 * streak;
	} else if (kind == 4) {
		// Weathered industrial timber planks & crate wood.
		float grain = texture(grime, st * vec2(0.45, 3.6)).r;
		float plank = smoothstep(0.015, 0.04, abs(fract(st.y * 2.55) - 0.5));
		col *= (0.66 + 0.48 * grain) * (0.45 + 0.55 * plank);
		col *= 1.0 - dirt * 0.32;
		metal = 0.04;
		rough = clamp(0.68 + 0.24 * dirt - 0.12 * grain, 0.42, 0.96);
		height_mm = 2.6 * plank + 1.4 * grain;
	} else if (kind == 5) {
		// Vulcanized tread rubber / diamond-plate deck.
		vec2 dgrid = fract(st * 6.5) - 0.5;
		float nub = 1.0 - smoothstep(0.16, 0.28, abs(dgrid.x) + abs(dgrid.y));
		col *= (0.72 + 0.32 * nub) * (0.80 + 0.24 * g1.b);
		metal = 0.08;
		rough = clamp(0.48 + 0.32 * dirt - 0.14 * nub, 0.28, 0.92);
		height_mm = 2.2 * nub + 0.5 * g1.r;
	} else {
		// Kind 6: Ribbed industrial beacon / emissive guide strip.
		float rib = 0.76 + 0.24 * abs(sin(st.y * 64.0 + st.x * 24.0));
		float fres = 0.65 + 0.35 * (1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0));
		vec3 base_c = mix(col, mix(vec3(0.95, 0.78, 0.45), vec3(0.45, 0.88, 0.78), step(col.r, col.g)), plush * 0.65);
		col = base_c * 0.35;
		metal = 0.1;
		rough = 0.22;
		float feed = 1.0 - power_loss * 0.38;
		em = base_c * max(0.35, glow) * rib * fres * feed;
	}

	if (kind != 6 && glow > 0.001) {
		float feed = 1.0 - power_loss * 0.42;
		em += col * glow * feed * (0.82 + 0.25 * g1.b);
	}

	// Ground contact grime darkening near floor level.
	float foot_ao = 1.0 - (1.0 - smoothstep(0.0, 0.42, wp.y)) * (1.0 - an.y) * 0.35;
	ALBEDO = col * foot_ao;
	EMISSION = em;
	ROUGHNESS = clamp(rough, 0.12, 0.96);
	METALLIC = clamp(metal, 0.0, 0.95);
	SPECULAR = 0.48;

	if (kind != 6) {
		vec3 dx = dFdx(VERTEX);
		vec3 dy = dFdy(VERTEX);
		vec3 u = cross(dy, NORMAL);
		vec3 v = cross(NORMAL, dx);
		float det = dot(dx, u);
		float w = 1.0 - smoothstep(0.02, 0.09, max(length(dx), length(dy)));
		vec3 slope = dFdx(height_mm) * u + dFdy(height_mm) * v;
		NORMAL = normalize(max(0.0000001, abs(det)) * NORMAL - 0.0012 * w * sign(det) * slope);
	}
}
