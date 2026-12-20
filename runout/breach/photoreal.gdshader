shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D albedo_tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D normal_tex : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D rough_tex : filter_linear_mipmap, repeat_enable;
uniform sampler2D grime_tex : filter_linear_mipmap, repeat_enable;

uniform vec3 tint : source_color = vec3(1.0);
uniform float uv_scale = 0.42;
uniform float normal_strength = 1.15;
uniform float rough_bias = 0.0;
uniform float metallic_base = 0.0;
uniform float wet_amount = 0.25;
uniform float blood_amount = 0.0;
uniform float grime_dark = 0.42;
uniform float floor_ao_height = 0.72;
uniform float power_loss = 0.0;
uniform float plush = 0.0;

varying vec3 w_pos;
varying vec3 w_nrm;

void vertex() {
	w_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	w_nrm = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

vec3 unpack_nrm(vec3 enc) {
	vec3 n = enc * 2.0 - 1.0;
	n.xy *= normal_strength;
	return normalize(n);
}

void fragment() {
	vec3 an = abs(w_nrm);
	vec3 w = pow(an, vec3(5.0));
	w /= max(w.x + w.y + w.z, 0.0001);

	vec2 uv_x = w_pos.zy * uv_scale;
	vec2 uv_y = w_pos.xz * uv_scale;
	vec2 uv_z = w_pos.xy * uv_scale;

	// Triplanar photogrammetry albedo & roughness
	vec3 col_x = texture(albedo_tex, uv_x).rgb;
	vec3 col_y = texture(albedo_tex, uv_y).rgb;
	vec3 col_z = texture(albedo_tex, uv_z).rgb;
	vec3 col = col_x * w.x + col_y * w.y + col_z * w.z;

	float r_x = texture(rough_tex, uv_x).r;
	float r_y = texture(rough_tex, uv_y).r;
	float r_z = texture(rough_tex, uv_z).r;
	float rough = clamp(r_x * w.x + r_y * w.y + r_z * w.z + rough_bias, 0.05, 0.98);

	// Triplanar world-space normal reconstruction (Whiteout-style blending)
	vec3 nx = unpack_nrm(texture(normal_tex, uv_x).rgb);
	vec3 ny = unpack_nrm(texture(normal_tex, uv_y).rgb);
	vec3 nz = unpack_nrm(texture(normal_tex, uv_z).rgb);

	vec3 wn_x = vec3(w_nrm.x, nx.y + w_nrm.y, nx.x * sign(w_nrm.x) + w_nrm.z);
	vec3 wn_y = vec3(ny.x + w_nrm.x, w_nrm.y, ny.y * sign(w_nrm.y) + w_nrm.z);
	vec3 wn_z = vec3(nz.x * sign(w_nrm.z) + w_nrm.x, nz.y + w_nrm.y, w_nrm.z);
	vec3 world_n = normalize(wn_x * w.x + wn_y * w.y + wn_z * w.z);

	// Macro non-repeating institutional dirt, damp water leaks & decay
	vec2 st = (an.y > 0.65 ? w_pos.xz : (an.z > 0.65 ? w_pos.xy : w_pos.zy));
	vec3 macro1 = texture(grime_tex, st * 0.115 + vec2(0.17, 0.41)).rgb;
	vec3 macro2 = texture(grime_tex, st * vec2(0.38, 0.095) + vec2(0.63, 0.21)).rgb;
	float decay = smoothstep(0.28, 0.82, macro1.r * 0.58 + macro2.g * 0.42);
	float streak = smoothstep(0.45, 0.84, macro2.r * 0.72 + macro1.b * 0.28) * (1.0 - an.y);

	col *= tint;
	col *= mix(1.0, 1.0 - grime_dark, decay * (1.0 - plush * 0.75));
	col *= 1.0 - streak * 0.34 * (1.0 - plush * 0.85);

	// Rising damp & baseboard contact occlusion (anchors walls realistically to floors)
	float rel_y = mod(max(w_pos.y, 0.0), 3.3);
	float foot_ao = 1.0 - (1.0 - smoothstep(0.0, floor_ao_height, rel_y)) * (1.0 - an.y) * 0.58;
	col *= foot_ao;

	// Realistic specular water puddles on horizontal surfaces (and damp streaks on walls)
	float puddle_noise = texture(grime_tex, w_pos.xz * 0.145 + vec2(0.31, 0.77)).r * 0.62
		+ texture(grime_tex, w_pos.xz * 0.33 + vec2(0.84, 0.12)).g * 0.38;
	float puddle = smoothstep(0.58 - wet_amount * 0.34, 0.74 - wet_amount * 0.26, puddle_noise) * smoothstep(0.55, 0.9, w_nrm.y) * step(0.01, wet_amount);
	col *= 1.0 - puddle * 0.42;
	rough = mix(rough, 0.055, puddle);
	// Flatten water surface normals inside puddles for mirror-like specular reflection!
	world_n = normalize(mix(world_n, w_nrm, puddle * 0.88));

	// Coagulated dark crimson horror stains / drag marks (100% disabled in cotton plush mode!)
	if (blood_amount > 0.01 && plush < 0.5) {
		float b_macro = texture(grime_tex, st * vec2(0.24, 0.085) + vec2(0.51, 0.19)).r;
		float b_detail = texture(grime_tex, st * 0.78 + vec2(0.22, 0.67)).b;
		float drag = smoothstep(0.76 - blood_amount * 0.28, 0.88 - blood_amount * 0.20, b_macro * 0.68 + b_detail * 0.32);
		float low_mask = mix(smoothstep(1.35, 0.0, w_pos.y), 1.0, smoothstep(0.5, 0.9, w_nrm.y));
		float b_mask = drag * low_mask * blood_amount;
		col = mix(col, vec3(0.055, 0.004, 0.003), clamp(b_mask * 1.15, 0.0, 0.92));
		rough = mix(rough, 0.12, clamp(b_mask, 0.0, 0.85));
	}

	// Cozy bright override in cotton plush mode
	if (plush > 0.5) {
		col = mix(col, vec3(0.76, 0.72, 0.66), 0.35);
		rough = mix(rough, 0.82, 0.4);
	}

	ALBEDO = col * (1.0 - power_loss * 0.18);
	ROUGHNESS = rough;
	METALLIC = metallic_base * (1.0 - puddle * 0.7);
	SPECULAR = mix(0.45, 0.92, puddle);
	NORMAL = normalize((VIEW_MATRIX * vec4(world_n, 0.0)).xyz);
}
