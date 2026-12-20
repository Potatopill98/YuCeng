shader_type spatial;
render_mode world_vertex_coords,unshaded,cull_disabled,depth_draw_never,blend_mix;
uniform float clock;
uniform vec3 limit;
varying float cutoff;
varying float branch;
void vertex(){
	branch=round(COLOR.r*2.);
	cutoff=branch<.5?limit.x:(branch<1.5?limit.y:limit.z);
	vec3 bitangent=normalize(cross(NORMAL,CAMERA_POSITION_WORLD-VERTEX));
	float pulse=sin(31.*UV.x-13.*clock+branch*1.19)+.54*cos(61.*UV.x-21.*clock);
	float width=(.078+UV.x*.082)*(1.+pulse*.157);
	VERTEX+=bitangent*((UV.y-.5)*width+.012*pulse*UV.x);
}
void fragment(){
	float across=UV.y-.5;
	float ripple=sin(57.*UV.x-18.*clock+branch+UV.y*.14);
	float centre=abs(across+.078*ripple);
	float sheen=1.-smoothstep(.09,.42,centre);
	float filament=1.-smoothstep(.02,.129,abs(across-.261-.041*ripple));
	float cut=1.-smoothstep(cutoff-.012,cutoff,UV.x);
	vec3 water=vec3(.49,.834,.91)+vec3(.33,.132,.07)*max(0.,ripple);
	ALBEDO=OUTPUT_IS_SRGB?pow(water,vec3(.455)):water;
	ALPHA=cut*(.511*sheen+.273*filament+.077)*(1.-smoothstep(.39,.5,abs(across)));
}
