shader_type spatial;
render_mode cull_disabled, diffuse_burley;
uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
uniform sampler2D stain : source_color, repeat_enable, filter_linear_mipmap;
uniform float motion=0.;
uniform float fill=.14;
varying vec3 p;
void vertex(){
	p=VERTEX;
	if(COLOR.a<.05){
		float t=1.-smoothstep(.02,1.27,p.y);
		VERTEX.x+=.069*t*sin(motion*5.4+p.y*4.+p.z*8.);
		VERTEX.z-=t*(.142+.066*cos(motion*6.+p.x*9.));
	}
	if(abs(COLOR.a-.58)<.02){
		VERTEX.x+=.023*smoothstep(.04,.32,-p.y)*sin(6.2*motion+p.y*11.+p.z*6.4);
	}
}
void fragment(){
	vec2 st=p.xy+vec2(p.z*.54,p.z*.27);
	float skin=step(.21,COLOR.a);
	float hair=step(.52,COLOR.a);
	float eye=step(.89,COLOR.a);
	float fine=texture(wear,st*9.).r;
	float damp=texture(wear,st*2.3).r;
	float dirt=texture(stain,st*1.47).r;
	vec3 pigment=pow(COLOR.rgb,vec3(2.2));
	vec3 fibre=vec3(.38+.83*dirt+.52*fine);
	fibre*=mix(vec3(.44,.34,.28),vec3(1.0),smoothstep(.22,.52,damp));
	vec2 thread=st*vec2(203.,131.);
	float stitch=sin(thread.x*6.28)*sin(thread.y*6.28);
	fibre*=1.+.19*stitch*(1.-smoothstep(.12,.6,fwidth(thread.x)));
	vec3 rot=mix(vec3(.37,.27,.24),vec3(.97,1.01,.93),smoothstep(.19,.54,damp)*.77+.36*fine);
	vec3 base=pigment*mix(mix(fibre,rot,skin),vec3(.86),hair);
	float pores=texture(wear,st*19.).r;
	float distress=smoothstep(.26,.71,pores*.43+fine*.38+damp*.34);
	base*=mix(vec3(1.),mix(vec3(.28,.19,.15),vec3(1.14,1.05,.98),distress),skin*(1.-hair)*.74);
	base*=mix(vec3(1.),vec3(1.,.88,.79),skin*(1.-hair)*smoothstep(.52,.69,fine));
	ALBEDO=base;
	ROUGHNESS=clamp(.91-.32*skin-.25*hair+.38*(fine-.5),.18,.98);
	SPECULAR=mix(.17,.44,hair);
	float grazing=pow(1.-abs(dot(VIEW,NORMAL)),3.);
	float key=smoothstep(-.6,.8,dot(NORMAL,normalize(vec3(-.63,.71,.2))));
	EMISSION=base*vec3(.82,.91,.95)*fill*(.32+1.7*key)+base*eye*1.19;
	EMISSION+=vec3(.17,.155,.125)*grazing*fill*(.45+hair);
}
