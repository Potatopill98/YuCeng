shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float travel = .0;
uniform float belt_x = .0;
varying vec3 point;
void vertex(){
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	float along=point.z-travel;
	float x=abs(point.x-belt_x);
	float z=abs(fract(along/.18)-.5);
	float v=abs(fract(x/.107)-.5);
	float aa=max(.001,fwidth(along));
	float r=texture(grain,vec2(point.x*1.73,along)*.66).r;
	float seam=(1.-smoothstep(.069,.117+3.1*aa,z))*(1.-smoothstep(.018,.083,aa));
	float notch=(1.-smoothstep(.053,.143,v))*(1.-smoothstep(.011,.037,aa));
	float mark=(1.-smoothstep(.023,.056,abs(fract(along/1.44)-.5)))*smoothstep(.561,.675,x)*(1.-smoothstep(.793,.817,x));
	float gilt=(1.-smoothstep(.033,.072,abs(fract(along/1.44+.16+sign(point.x-belt_x)*.04)-.5)))*smoothstep(.059,.284,x)*(1.-smoothstep(.435,.462,x));
	float ink=(mark+.348*gilt)*(.59+.41*r);
	float worn=.055*r+.034*seam-.028*notch;
	vec3 s=vec3(.102,.117,.117)+worn;
	vec3 c=mix(s,vec3(.618,.521,.336),ink*.819);
	ALBEDO=OUTPUT_IS_SRGB?c:pow(max(vec3(.001),c),vec3(2.2));
	ROUGHNESS=.53+.164*r-.177*seam;
	METALLIC=.07;
	EMISSION=pow(c,vec3(2.2))*(.212+.485*ink);
}
