shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform bool outside=false;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
void fragment(){
	float wet=texture(grain,UV*vec2(1.4,6.5)).r;
	float bank=smoothstep(.472,.965,UV.y);
	float edge=1.-smoothstep(.015,.062,min(UV.x,1.-UV.x));
	float scuff=(1.-smoothstep(.0,.034,abs(UV.x+.283*UV.y-.442)))*.067;
	ALBEDO=vec3(.267,.444,.509);
	ALPHA=.077+.18*bank*wet+.138*edge+.052*wet+scuff;
	if(outside){
		vec3 weather=vec3(.186,.313,.364);
		ALBEDO=OUTPUT_IS_SRGB?weather:pow(weather,vec3(2.2));
		ALPHA=.036+.17*bank*wet+.194*edge+.063*wet+scuff*.823;
	}
}
