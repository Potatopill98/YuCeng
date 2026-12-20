shader_type spatial;
render_mode cull_disabled;
uniform vec4 paint : source_color = vec4(.195,.29,.27,1.);
uniform vec4 fleck : source_color = vec4(.2,.24,.18,1.);
uniform float coarseness = 5.;
uniform float rough = .71;
uniform float metal = .05;
varying vec3 world;
void vertex(){ world=(MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float hash3(vec3 p){
	p=fract(p*vec3(.1031,.1030,.0973));
	p+=dot(p,p.yzx+33.33);
	return fract((p.x+p.y)*p.z);
}
void fragment(){
	vec3 q=world*coarseness;
	float rub = .55+.45*sin(q.z*.48+q.x*.29+sin(q.x*.83+q.y));
	float salt = hash3(floor(q*12.));
	float finish = .82 + .26*rub + .12*salt;
	ALBEDO=mix(paint.rgb,fleck.rgb,smoothstep(.49,.69,rub)*(.11+.21*salt))*finish;
	ROUGHNESS=rough+.10*(1.-rub);
	METALLIC=metal;
}
