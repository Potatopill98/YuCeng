shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, blend_mix;
uniform sampler2D tread : filter_linear_mipmap, repeat_disable;
uniform float clock;
varying vec4 data;
void vertex(){data=INSTANCE_CUSTOM;}
void fragment(){
	vec2 uv=vec2(data.x>.5?1.-UV.x:UV.x,UV.y);
	float stamp=texture(tread,uv).r;
	float onset=smoothstep(0.,.101,clock-data.z-.055*(1.-uv.y));
	float wet=data.y;
	float second=data.w;
	// Same imperfect shoe. Dry tile gets a sooty mark; dark water carries pale silt.
	vec3 colour=mix(vec3(.011,.016,.014),vec3(.57,.55,.391),wet);
	ALBEDO=OUTPUT_IS_SRGB?pow(colour,vec3(.455)):colour;
	ALPHA=onset*min(1.,stamp*1.23)*mix(.852,1.,second);
}
