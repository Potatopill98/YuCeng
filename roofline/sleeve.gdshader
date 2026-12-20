shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D grain: repeat_enable, filter_linear_mipmap;
uniform float drop=0.;
uniform float far_line=0.;
varying vec3 local;
void vertex(){
	local=VERTEX;
	float tilt=-1.45*(1.-drop)*UV2.x;
	float t=sin(tilt);
	float c=cos(tilt);
	mat2 spin=mat2(vec2(c,t),vec2(-t,c));
	VERTEX.yz=spin*VERTEX.yz;
	NORMAL.yz=spin*NORMAL.yz;
}
void fragment(){
	vec3 n=texture(grain,local.zy*vec2(1.48,.927)).rgb;
	vec3 pigment=pow(max(COLOR.rgb,vec3(.001)),vec3(2.2));
	float seam=smoothstep(.672,.869,COLOR.g);
	float roll=sin(local.z*55.1+local.y*4.31);
	ALBEDO=pigment*(.669+.488*n.r+.171*roll)*(1.-far_line*.527);
	EMISSION=pigment*(.039+.413*seam)*(1.-.733*far_line);
	ROUGHNESS=.902;
	SPECULAR=.181;
}
