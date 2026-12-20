shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
uniform sampler2D grain: repeat_enable,filter_linear_mipmap;
uniform float strength=.17;
void vertex(){
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);
}
void fragment(){
	vec2 uv=UV;
	float curl=texture(grain,uv*.48+vec2(.03,.045)*TIME).r;
	float detail=texture(grain,uv*.68+vec2(curl*.092,.08*TIME)).g;
	float a=smoothstep(.28,.75,curl*.62+detail*.38);
	ALPHA=strength*a*(1.-smoothstep(.05,.5,distance(uv,vec2(.5))))*smoothstep(.1,1.7,-VERTEX.z);
	ALBEDO=vec3(.42,.55,.49);
}
