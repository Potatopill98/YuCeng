shader_type spatial;
render_mode unshaded;
void fragment(){
	// Amber rounded edge, egg-yolk core. Not a screen-space waypoint.
	float brim=.696+.304*smoothstep(.04,.72,max(0.,dot(NORMAL,VIEW)));
	float strand=.924+.077*sin(UV.x*25.133);
	vec3 ink=COLOR.rgb*strand;
	vec3 c=mix(vec3(.097,.06,.03),ink,brim);
	ALBEDO=OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
}