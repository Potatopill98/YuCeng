shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
varying vec3 position_m;
varying vec3 axis;
varying vec3 finish;

void vertex() {
	position_m = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	axis = abs(normalize(MODEL_NORMAL_MATRIX * NORMAL));
	finish = INSTANCE_CUSTOM.rgb;
}

void fragment() {
	// Project at a constant physical scale, including on long extrusions.
	vec2 plane = axis.y > max(axis.x, axis.z) ? position_m.xz :
		(axis.x > axis.z ? position_m.zy : position_m.xy);
	float patina = texture(wear, plane * 0.91).r;
	float grain = texture(wear, plane * 6.75).r;
	float dirt = clamp((patina - 0.52) * 1.38 + (grain - 0.54) * 0.43, -0.4, 0.52);
	ALBEDO = COLOR.rgb * (1.02 - dirt * 0.62);
	ROUGHNESS = clamp(finish.r + dirt * 0.43, 0.16, 0.95);
	METALLIC = finish.g;
	EMISSION = COLOR.rgb * finish.b;
}
