shader_type spatial;
render_mode diffuse_burley, specular_disabled;
uniform sampler2D press : source_color, filter_linear_mipmap, repeat_disable;
uniform float stride = 0.;
uniform float amount = 0.;
uniform float veiled = 1.;
uniform float pursuer = 0.;
varying float y;
void vertex() {
	y=VERTEX.y;
	float s=sign(VERTEX.x);
	float leg=(1.-smoothstep(.09,.95,y))*(1.-smoothstep(.26,.428,abs(VERTEX.x)));
	float arm=smoothstep(.32,.466,abs(VERTEX.x))*(1.-smoothstep(.49,1.713,y));
	float stepwave=sin(stride+s*1.571);
	VERTEX.z+=amount*stepwave*(.394*leg-.314*arm);
	VERTEX.y+=amount*(max(.0,cos(stride+s*1.571))*.197*leg+.08*arm*stepwave);
	VERTEX.x+=.016*sin(stride*.5+.18)*smoothstep(1.4,2.4,y);
}
void fragment() {
	float edge=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	vec3 body=OUTPUT_IS_SRGB?COLOR.rgb:pow(COLOR.rgb,vec3(2.2));
	vec3 ink=body*texture(press,UV).rgb;
	ALBEDO=ink*mix(.716,.129,veiled);
	EMISSION=ink*COLOR.a*(1.-veiled)+vec3(.066,.13,.12)*edge*edge*mix(.67,.429,veiled);
	EMISSION+=pursuer*vec3(.38,.031,.005)*edge*edge*edge*(.75+.25*sin(stride*.42+12.*y));
	ROUGHNESS=.894;
}
