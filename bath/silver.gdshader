shader_type spatial;
render_mode unshaded, cull_disabled;

// A grime layer shared by all the cut depths in the cabinet. No framebuffer
// copy, transparent sort, second camera, TIME or independent animation clock.
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec2 centre;
uniform float cleared : hint_range(0., 1.) = 0.;
varying vec2 pane;
void vertex() {
	pane = (MODEL_MATRIX * vec4(VERTEX, 1.)).xy - centre;
}
void fragment() {
	vec2 p = pane / vec2(.634, .758);
	vec2 ray = VIEW.xy;
	vec3 ink = pow(max(COLOR.rgb, vec3(.0)), vec3(2.2));
	vec3 wet = texture(grain, p * vec2(.48, .58) + vec2(.24, .61)).rgb;
	vec3 drag = texture(grain, p * vec2(1.16, .14) + vec2(.54, .37)).rgb;
	float border = max(abs(p.x), abs(p.y));
	float salt = smoothstep(.32, .52, border + .07 * (drag.g - .5));
	float wipe = 1. - smoothstep(.31, .52, length((p - vec2(-.024, -.09)) * vec2(.94, .97)) + .13 * (wet.g - .48));
	float condensation = .08 + .29 * salt + (.53 - .49 * cleared) * (1. - .47 * wipe);
	condensation *= clamp(.36 + .8 * drag.r + .35 * wet.g, .25, 1.36);
	vec3 mist = vec3(.115, .203, .185) * (.56 + .55 * wet.b);
	float stripe = abs(p.x - p.y * .46 + .21 - ray.x * .23 + ray.y * .09);
	float gleam = (1. - smoothstep(.04, .25, stripe)) * (.054 + .059 * drag.b);
	vec3 result = mix(ink * (.66 + .46 * wet.r), mist, condensation);
	result += vec3(.53, .82, .73) * (gleam + .082 * smoothstep(.70, .84, wet.b * .62 + drag.r * .38));
	result *= 1. - .55 * salt;
	result = mix(result, ink, smoothstep(.495, .51, border));
	ALBEDO = result;
}
