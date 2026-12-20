shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;
void fragment(){
	// One thin oblique streak catches the eye on the inspection panes.
	float t=UV.x+.307*UV.y;
	float mark=1.-smoothstep(.0,.031,abs(t-.411));
	float haze=1.-smoothstep(.0,.101,min(UV.x,1.-UV.x));
	float caulk=1.-smoothstep(.0,.017,min(UV.y,1.-UV.y));
	ALBEDO=vec3(.583,.751,.788);
	ALPHA=.027+.095*mark+.21*haze+.085*caulk;
}
