shader_type spatial;
uniform vec4 light_tint : source_color;
uniform float strength;
uniform float breaker = -96.;
varying float row_z;

void vertex() {
	row_z = MODEL_MATRIX[3].z;
}
void fragment() {
	float feed = smoothstep(breaker - .27, breaker + .27, row_z);
	ALBEDO = light_tint.rgb * mix(.23, 1., feed);
	ROUGHNESS = .34;
	EMISSION = light_tint.rgb * strength * feed;
}
