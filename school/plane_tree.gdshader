shader_type spatial;
render_mode cull_disabled;
uniform sampler2D bark : repeat_enable,filter_linear_mipmap;
varying vec3 p;
void vertex(){
	p=VERTEX;
	if(COLOR.a>.5)VERTEX.x+=.025*sin(1.2*TIME+VERTEX.z*1.8+VERTEX.y*.83);
}
void fragment(){
	float b=texture(bark,vec2(p.x+p.z*.52,p.y)*vec2(.91,.24)).r;
	vec3 pigment=pow(COLOR.rgb,vec3(2.2));
	if(COLOR.a>.5){
		// Seven leaf pairs on a stem. Cut the silhouette with depth writes.
		vec2 q=UV*2.-1.;
		float s=q.x+.124*sin(q.y*2.9);
		float id=floor((q.y+1.)*3.5);
		float span=.97-.048*id-.14*abs(q.y);
		float u=abs(s)/span;
		float t=fract((q.y+1.)*3.5-.44*u+.03*sign(s));
		float leaf=sin(clamp(u,0.,1.)*3.1416);
		if((u>1. || abs(t-.5)>.43*leaf) && abs(s)>.022)discard;
		pigment*=.54+.61*b+.18*leaf;
		BACKLIGHT=pigment*.74;
		EMISSION=pigment*vec3(.098,.139,.154)*smoothstep(2.8,7.,p.y);
	}else{
		pigment*=.41+.78*b;
	}
	ALBEDO=pigment;
	ROUGHNESS=.87;
}
