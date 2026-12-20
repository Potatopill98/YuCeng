shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 where;
uniform float tide_time;
void vertex(){
	where=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	float r=.0081*sin(where.x*3.138+where.z*1.317+tide_time*.312)+.0061*sin(where.x*7.24-where.z*5.31+tide_time*.841);
	float falloff=1.-smoothstep(6.7,17.,abs(where.x));
	float reach=1.-smoothstep(.025,.15,abs(fract((where.z+.056*sin(where.x*7.91+.211*tide_time))*.251+.39)-.5));
	vec3 out0=vec3(.035,.065,.079)+vec3(reach*falloff*.031+r);
	ALBEDO=OUTPUT_IS_SRGB?out0:pow(max(vec3(.001),out0),vec3(2.2));
}
