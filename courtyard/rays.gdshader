shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never,fog_disabled;
uniform sampler2D dust : repeat_enable, filter_linear_mipmap;
uniform float clock;
uniform float red;
void fragment(){
	vec2 uv=UV;
	float grain=texture(dust,vec2(uv.x*.55,uv.y*.022)+vec2(.01*clock,.014*clock)).r;
	float a=pow(max(.0,1.-abs(2.*uv.x-1.)),.59)*(.2+.8*grain);
	ALBEDO=mix(vec3(1.,.68,.35),vec3(1.,.046,.014),red);
	ALPHA=.036*a*pow(1.-uv.y,1.1);
}
