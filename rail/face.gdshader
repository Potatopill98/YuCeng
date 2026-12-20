shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float gape;
uniform float watch;
uniform float flash;
varying vec3 p;
void vertex(){
	p=VERTEX;
	VERTEX.y-=.55*gape*smoothstep(.15,.72,-p.y);
}
float sq(float x){return x*x;}
void fragment(){
	vec4 m=texture(grain,p.xy*4.);
	vec4 stains=texture(grain,p.xy*.85);
	float ink=texture(grain,p.xy*vec2(6.7,.31)).g;
	float x=abs(p.x), y=p.y;
	float grit=(m.b-.5)*.046;
	vec3 black=vec3(.003,.001,.001);
	vec3 flesh=vec3(.67,.55,.385)*(.58+.52*stains.r+.28*m.g);
	flesh*=.4+.6*smoothstep(.12,.29,x+.7*abs(y+.04));
	flesh*=1.-.67*exp(-sq((x-.62)/.21)-sq((y+.16)/.193));
	float cut=abs(y+.054-.064*x+grit*.2);
	flesh*=.43+.57*smoothstep(.001,.016,cut);
	float hole=length(vec2(fract(p.x*7.)-.5,cut*7.));
	flesh=mix(flesh,black,1.-smoothstep(.115,.19,hole));
	vec2 e=vec2(x-.389,y-.215+.115*(x-.389));
	float socket=length(e/vec2(.345,.274))+grit;
	flesh=mix(flesh,vec3(.053,.014,.011),1.-smoothstep(.45,1.36,socket));
	flesh*=1.-.87*smoothstep(.48,.61,ink)*smoothstep(.0,.19,-e.y)*(1.-smoothstep(.04,.22,abs(e.x)))*smoothstep(-.67,-.25,e.y);
	float lid=length(e/vec2(.259,.07+.079*watch));
	vec2 pupil=e-vec2(.058*(1.-watch),.004);
	float iris=length(pupil);
	vec3 eye=mix(vec3(.72,.615,.335),vec3(.18,.048,.019),1.-smoothstep(.078,.09,iris));
	eye=mix(eye,black,1.-smoothstep(.048,.061,iris));
	eye+=vec3(1.4,1.13,.83)*(1.-smoothstep(.008,.023,length(pupil-vec2(.026,.026))));
	flesh=mix(flesh,eye,1.-smoothstep(.83,1.04,lid+grit));
	float width=.62+.06*gape;
	float opening=.024+.251*gape;
	vec2 q=vec2(p.x/width,(y+.41-.28*x*x+.023*p.x)/opening);
	float mouth=length(q)+grit;
	float slot=abs(y+.41-.28*x*x+.023*p.x)-opening*sqrt(max(0.,1.-sq(q.x)));
	flesh=mix(flesh,vec3(.166,.026,.014),1.-smoothstep(.0,.065,slot+grit+.7*max(0.,x-width)));
	flesh=mix(flesh,black,1.-smoothstep(.89,1.02,mouth));
	float j=p.x*12.+.18*sign(q.y);
	float tooth=(1.-smoothstep(.063,.123,-slot+.039*sin(floor(j)*3.2)+.03*abs(fract(j)-.5)))*smoothstep(.02,.11,fract(j))*(1.-smoothstep(.8,.99,fract(j)));
	flesh=mix(flesh,vec3(.52,.377,.19)*(.6+.37*m.r),tooth*smoothstep(.0,.021,-slot)*(1.-smoothstep(.49,.64,x)));
	float staple=abs(fract(p.x*7.64)-.5);
	flesh=mix(flesh,vec3(.23,.25,.22),smoothstep(.034,.056,staple)*(1.-smoothstep(.092,.129,staple))*(1.-smoothstep(.039,.09,slot))*(1.-smoothstep(.36,.6,x))*(1.-gape));
	float shade=smoothstep(.16,.86,p.z)*(1.-smoothstep(.44,.77,y))*(.64+.25*p.x+.13*ink);
	ALBEDO=mix(black,flesh,shade)*(.64+.5*watch+flash);
}
