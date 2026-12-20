shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform float dread = 0.0;
uniform float shock = 0.0;
uniform float grain_strength = 0.042;
uniform float blackout = 0.0;
uniform float pulse = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
	vec2 uv = SCREEN_UV;
	vec2 centered = uv - 0.5;
	float r2 = dot(centered, centered);

	// Subtle bodycam / found-footage wide-angle barrel distortion
	vec2 buv = 0.5 + centered * (1.0 + r2 * (0.048 + shock * 0.095));

	// Horizontal VHS/signal tear during sudden monster ambushes or shocks
	float tear = 0.0;
	if (shock > 0.04) {
		float band = floor(buv.y * 28.0);
		float n = hash12(vec2(band, floor(TIME * 38.0)));
		tear = (n - 0.5) * 0.045 * shock * step(0.68, n);
	}
	buv.x = clamp(buv.x + tear, 0.001, 0.999);
	buv.y = clamp(buv.y, 0.001, 0.999);

	// Optical chromatic aberration (minimal baseline, violent spike on terror/jumpscare)
	float ca = 0.0012 + dread * 0.0032 + shock * 0.011;
	vec2 dir = centered * ca;
	float cr = texture(screen_tex, clamp(buv + dir, vec2(0.001), vec2(0.999))).r;
	float cg = texture(screen_tex, buv).g;
	float cb = texture(screen_tex, clamp(buv - dir, vec2(0.001), vec2(0.999))).b;
	vec3 col = vec3(cr, cg, cb);

	// High-ISO bodycam shadow film grain (stronger in deep blacks, crisp in flashlight cone)
	float lum = dot(col, vec3(0.2126, 0.7152, 0.0722));
	float g = hash12(FRAGCOORD.xy + vec2(fract(TIME * 61.3) * 197.0, fract(TIME * 37.9) * 311.0)) - 0.5;
	float iso = mix(1.45, 0.45, smoothstep(0.04, 0.45, lum));
	col += g * (grain_strength + dread * 0.028 + shock * 0.055) * iso;

	// Found-footage horror film grade: slightly crushed blacks, cold desaturated dread, blood-crimson highlights
	vec3 gray = vec3(lum);
	float desat = clamp(0.18 + dread * 0.24 + blackout * 0.16, 0.0, 0.58);
	col = mix(col, gray, desat);
	col = max(col - vec3(0.006), vec3(0.0)) * 1.07;

	// Oppressive peripheral darkness + crimson arterial terror pulse
	float vig = smoothstep(0.16, 0.74, r2);
	col *= 1.0 - vig * (0.34 + dread * 0.28 + blackout * 0.16);
	col += vec3(0.28, -0.06, -0.07) * vig * (pulse * 0.52 + shock * 0.65);

	// Faint CRT/bodycam micro scanlines
	float scan = 0.985 + 0.015 * sin(FRAGCOORD.y * 3.14159);
	col *= scan;

	COLOR = vec4(clamp(col, vec3(0.0), vec3(1.0)), 1.0);
}
