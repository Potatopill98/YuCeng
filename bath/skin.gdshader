shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform float open=0.;
uniform float cold=0.;
varying vec3 head;
varying vec3 n;
void vertex(){
	head=VERTEX;
	VERTEX.y-=.42*open*smoothstep(.18,.92,-VERTEX.y);
	n=normalize(mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*NORMAL);
}
float sq(float x){return x*x;}
void fragment(){
	vec2 p=head.xy;
	float x=abs(p.x);
	float y=p.y;
	vec4 a=texture(grain,p*.63);
	vec4 b=texture(grain,p*3.3);
	float run=texture(grain,p*vec2(4.4,.29)).r;
	float grit=(b.r-.5)*.032+(a.b-.5)*.05;
	vec2 e=vec2(x-.364,y-.148+.083*p.x+.12*(x-.36));
	float socket=length(e/vec2(.276,.211))+grit;
	float lid=abs(e.y+sq(e.x)*1.28+grit*.43);
	float black=1.-smoothstep(.29,.88,head.z);
	float fringe=smoothstep(.45,.71,y+.33*sq(x)+.19*(run-.5)+.22*p.x);
	black=max(black,max(fringe,smoothstep(.54,.81,x+.12*(run-.5)+.26*max(0.,-y))));
	vec3 base=vec3(.55,.577,.464)*(.52+.43*a.g+.19*b.b+.16*run);
	vec3 dark=vec3(.005,.007,.009);
	base*=.41+.59*smoothstep(.018,.28,abs(x-.131)+abs(y+.086));
	base*=1.-.59*exp(-sq((x-.525)/.154)-sq((y+.16)/.128));
	base*=1.-.32*exp(-sq((x-.18+.32*y)/.052)-sq((y+.3)/.172));
	base=mix(base,vec3(.102,.058,.056),.83*(1.-smoothstep(.71,1.34,socket)));
	float tear=(1.-smoothstep(.08,.26,abs(e.x)))*smoothstep(.0,.13,-e.y)*smoothstep(-.82,-.16,e.y+grit);
	base*=1.-tear*(.23+.76*smoothstep(.39,.61,run));
	float cut=lid-.12*open;
	base=mix(base,dark,(1.-smoothstep(.017,.045,cut))*(1.-smoothstep(.7,.855,socket)));
	float stitch=abs(fract((p.x+e.y*.19)*13.)-.5);
	base*=1.-.8*(1.-smoothstep(.048,.123,stitch))*(1.-smoothstep(.039,.089,lid))*(1.-smoothstep(.74,.88,socket));
	float nostril=length(vec2((x-.088)/.041,(y+.11-.18*x)/.018));
	base=mix(base,dark,1.-smoothstep(.64,1.38,nostril));
	float jaw=.137+.19*open;
	vec2 q=vec2(p.x/(.266+.079*open),(y+.438-.51*x*x+.046*p.x)/jaw);
	float mouth=length(q)+grit;
	base=mix(base,vec3(.097,.045,.037),1.-smoothstep(1.,1.39,mouth));
	base=mix(base,dark,1.-smoothstep(.86,1.02,mouth));
	float t=p.x*18.+.19*sign(q.y);
	float tooth=(sqrt(max(0.,1.-q.x*q.x))*.97-abs(q.y))*jaw;
	float enamel=smoothstep(.0,.012,tooth)*(1.-smoothstep(.021,.071,tooth+.016*cos(floor(t)*3.7)+.06*abs(fract(t)-.5)))*(1.-smoothstep(.32,.47,abs(fract(t)-.5)));
	base=mix(base,vec3(.376,.335,.228)*(.71+.21*b.g),enamel*(1.-smoothstep(.67,.92,abs(q.x))));
	base=mix(base,dark,black);
	float light=.12+.66*max(0.,dot(normalize(n),normalize(vec3(.61,-.27,.69))));
	vec3 iris=vec3(1.,.94,.76)*(1.-smoothstep(.026,.049,length(e-vec2(-.01,.006))))*smoothstep(.32,.8,open);
	ALBEDO=base*light*mix(vec3(.91,1.,.93),vec3(.78,1.03,1.1),cold)+iris*(1.-black);
}
