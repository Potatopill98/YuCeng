shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_back;
void fragment(){
	float t=UV.x+.371*UV.y;
	float stripe=(1.-smoothstep(.0,.088,abs(t-.342)))*.103;
	stripe+=(1.-smoothstep(.0,.013,abs(t-.426)))*.078;
	float edge=1.-smoothstep(.0,.077,min(UV.x,1.-UV.x));
	float caulk=1.-smoothstep(.0,.023,min(UV.y,1.-UV.y));
	ALBEDO=vec3(.472,.688,.759);
	ALPHA=.027+stripe+.28*edge+.154*caulk;
}