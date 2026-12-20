shader_type spatial;
render_mode cull_disabled;
uniform vec4 clay : source_color = vec4(.548,.305,.194,1.);
uniform vec4 waterdark : source_color = vec4(.235,.118,.082,1.);
uniform float damp_height = .764;
float ash(vec2 p) {
	vec3 q=fract(vec3(p.xyx)*.1031);
	q+=dot(q,q.yzx+33.33);
	return fract((q.x+q.y)*q.z);
}
void fragment(){
	vec2 p=UV;
	float u=fract(UV.x);
	float y=UV.y;
	float salt=ash(floor(vec2(u*487.,y*127.)));
	float clay_fiber=sin(120.*y+sin(u*51.)*.45);
	float normal_wave=sin(25.13274*u+.67)*.024+sin(69.115*u+.25)*.015+sin(144.513*u)*.008;
	float height=damp_height+normal_wave;
	float dark=1.-smoothstep(height-.044,height+.018,y);
	float edge=1.-smoothstep(.004,.023,abs(y-height));
	float old=1.-smoothstep(.003,.031,abs(y-(.764+normal_wave*.79)));
	float exterior=1.-step(1.01,p.x);
	float flecks=.15+.85*salt;
	vec3 dry=clay.rgb*(.86+.118*clay_fiber+.237*salt);
	vec3 wet=waterdark.rgb*(.91+.08*clay_fiber+.21*salt);
	ALBEDO=mix(dry,wet,dark*exterior*.87) + clay.rgb*.116*edge*flecks*exterior + clay.rgb*.08*old*exterior;
	ROUGHNESS=mix(.90,.72,dark*exterior);
	METALLIC=0.;
}
