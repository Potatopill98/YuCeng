shader_type sky;
render_mode use_quarter_res_pass;

uniform float tension : hint_range(0.0, 1.0) = 0.0;
uniform float quiet : hint_range(0.0, 1.0) = 0.0;

void sky() {
	vec3 d = normalize(EYEDIR);
	float up = clamp(d.y, 0.0, 1.0);
	float h = pow(1.0 - up, 3.1);
	float mist = pow(1.0 - up, 7.5);
	float alarm = tension * (1.0 - 0.72 * quiet);

	// Deep overcast rain-night sky with muted sodium-teal horizon haze.
	vec3 zenith = vec3(0.028, 0.056, 0.092);
	vec3 mid = vec3(0.068, 0.128, 0.168);
	vec3 horizon = mix(vec3(0.118, 0.188, 0.214), vec3(0.245, 0.118, 0.098), alarm * 0.78);
	vec3 col = mix(zenith, mid, pow(1.0 - up, 1.55));
	col = mix(col, horizon, h * 0.85);

	// Procedural layered overcast cloud strata (zero texture fetches).
	vec2 uv = d.xz / max(d.y + 0.19, 0.19);
	float c1 = sin(uv.x * 1.45 + uv.y * 0.85 + TIME * 0.012) * cos(uv.y * 1.65 - uv.x * 0.65);
	float c2 = sin(uv.x * 3.1 - uv.y * 2.4 - TIME * 0.018) * 0.5 + 0.5;
	float cloud = smoothstep(-0.35, 0.62, c1 * 0.65 + (c2 - 0.5) * 0.55) * smoothstep(0.01, 0.28, up);
	vec3 cloud_col = mix(vec3(0.088, 0.145, 0.178), vec3(0.215, 0.096, 0.082), alarm * 0.65);
	col = mix(col, cloud_col, cloud * 0.42);

	// Subtle veiled pale moon behind high clouds (upper north-west).
	vec3 moon_dir = normalize(vec3(-0.34, 0.44, -0.83));
	float m = max(dot(d, moon_dir), 0.0);
	col += vec3(0.18, 0.23, 0.24) * pow(m, 26.0) * (1.0 - cloud * 0.45) * (1.0 - alarm * 0.45);
	col += vec3(0.32, 0.36, 0.34) * pow(m, 340.0) * (1.0 - cloud * 0.65);

	// Faint distant city sodium band along the far southern/horizon ridge.
	col += mix(vec3(0.095, 0.072, 0.044), vec3(0.16, 0.055, 0.042), alarm) * mist * 0.65;

	// Ground reflection below horizon.
	float below = smoothstep(0.0, -0.25, d.y);
	col = mix(col, vec3(0.024, 0.042, 0.052), below);
	COLOR = col;
}
