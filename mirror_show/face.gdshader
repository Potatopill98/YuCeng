shader_type spatial;
render_mode cull_disabled;
uniform sampler2D portrait:source_color,filter_linear_mipmap,repeat_disable;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
uniform float smile=0.;
void vertex(){
	// Raise the outer lip and its cheek, leaving the upper face at rest.
	vec2 cheek=vec2((abs(UV.x-.511)-.149)/.087,(UV.y-.731)/.069);
	float pull=exp(-dot(cheek,cheek))*smile;
	VERTEX.y+=pull*(UV.x>.511?.008:.004);
	VERTEX.x+=pull*sign(UV.x-.511)*.008;
	VERTEX.z-=.003*pull;
}
void fragment(){
	vec3 c=texture(portrait,UV).rgb;
	float wear=texture(grain,UV*2.).g;
	float hood=smoothstep(.0,.216,UV.y)*(1.-smoothstep(.825,.998,UV.y)*.76);
	float edge=1.-smoothstep(.29,.422,abs(UV.x-.506));
	vec3 n=normalize(NORMAL);
	float soft=max(0.,dot(n,normalize(vec3(-.32,.25,.9))));
	vec3 base=mix(vec3(.007,.004,.003),c*vec3(.81,.89,.91),edge*(.17+.83*hood));
	ALBEDO=base*.44;
	EMISSION=base*(.28+.39*soft);
	SPECULAR=.12;
	ROUGHNESS=.57+.25*wear;
}
