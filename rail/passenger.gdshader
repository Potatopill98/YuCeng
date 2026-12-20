shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
varying vec3 p;
void vertex(){
	p=VERTEX;
	VERTEX.y-=.28*smoothstep(.07,.92,-p.y);
}
float sq(float v){return v*v;}
void fragment(){
	float x=abs(p.x),y=p.y;
	vec4 a=texture(grain,p.xy*1.14);
	vec4 b=texture(grain,p.xy*7.);
	float stain=texture(grain,p.xy*vec2(5.2,.395)).g;
	float grit=.024*(b.b-.5)+.043*(a.r-.5);
	vec3 dark=vec3(.003,.002,.001);
	vec3 paper=vec3(.29,.251,.175)*(.18+.52*a.g+.32*b.g+.34*stain);
	paper*=1.-.69*exp(-sq((x-.494)/.163)-sq((y+.14)/.185));
	paper*=1.-.89*exp(-sq((x-.106)/.071)-sq((y+.119)/.067));
	vec2 e=vec2(x-.389,y-.117+.18*p.x+.165*x);
	float eye=length(e/vec2(.285,.212))+grit;
	paper*=1.-.94*(1.-smoothstep(.05,.22,abs(e.x)))*smoothstep(.33,.64,stain)*smoothstep(-.73,-.3,y)*smoothstep(.0,.16,-e.y);
	paper=mix(paper,dark,1.-smoothstep(.66,1.22,eye));
	float edge=abs(y+.486-x*x*.891+.032*p.x+grit*.47);
	float depth=(.169-.38*x*x)-edge;
	paper=mix(paper,vec3(.059,.016,.009),smoothstep(-.08,.023,depth+grit));
	paper=mix(paper,dark,smoothstep(-.031,.014,depth+grit));
	float tooth=fract(p.x*13.+.06*sin(y*30.));
	paper=mix(paper,vec3(.266,.237,.158)*(.3+.66*a.r),smoothstep(.0,.017,depth)*(1.-smoothstep(.034,.067,depth+.019*sin(x*74.)+.04*abs(tooth-.5)))*smoothstep(.0,.12,tooth)*(1.-smoothstep(.78,.98,tooth)));
	float face=smoothstep(.18,.78,p.z)*(1.-smoothstep(.21,.48,y+.2*sq(p.x)+.16*(stain-.5)));
	ALBEDO=mix(dark,paper,face)+vec3(1.05,.76,.43)*(1.-smoothstep(.024,.051,length(e)))*face;
}
