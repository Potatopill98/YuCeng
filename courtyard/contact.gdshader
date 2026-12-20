shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
void fragment(){
	vec2 q=(UV-.5)*2.;
	ALBEDO=vec3(.008,.007,.006);
	ALPHA=.71*pow(max(0.,1.-dot(q,q)),2.);
}
