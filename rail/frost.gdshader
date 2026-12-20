shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform float frost=.5;
uniform float lift=0.;
void fragment(){
	if(UV.y>1.-lift)discard;
	vec4 n=texture(grain,UV*vec2(2.,1.));
	vec4 g=texture(grain,UV*vec2(6.,.5));
	float rim=1.-smoothstep(.01,.19,min(min(UV.x,1.-UV.x),min(UV.y,1.-UV.y)));
	float stripe=smoothstep(.971,1.,sin(UV.x*511.));
	float dirt=smoothstep(.38,.69,.64*g.r+.36*n.b);
	float cut=smoothstep(.91,1.,sin(74.*UV.y+UV.x*12.+n.g*.4));
	ALBEDO=vec3(.28,.35,.32)*(.32+.39*n.g+.23*dirt+stripe*.26+cut*.12);
	ALPHA=min(.93,frost*(.54+.46*g.b)+rim*.31+stripe*.08+.21*dirt);
}
