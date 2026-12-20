shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
uniform float presence;
void fragment(){
	vec2 p=abs(UV-.5)*vec2(2.55,5.14);
	float body=1.-smoothstep(.0,.46,length(max(p-vec2(.68,1.96),vec2(0.))));
	float wheels=1.-smoothstep(.04,.36,length((p-vec2(.777,1.30))*vec2(1.27,1.)));
	ALBEDO=vec3(.002,.007,.008);
	ALPHA=presence*(.32*body+.48*wheels);
}
