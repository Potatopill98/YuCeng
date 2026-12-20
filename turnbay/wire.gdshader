shader_type spatial;
render_mode unshaded, cull_back;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
uniform float imprint=0.;
float fleck(vec2 p,vec2 a,vec2 b,float r,float feather){
	vec2 line=b-a;
	float t=clamp(dot(p-a,line)/dot(line,line),0.,1.);
	return 1.-smoothstep(r-feather,r+feather,length(p-a-line*t));
}
void fragment(){
	// Frosted wired-glass slot with a diffuse archive beyond it. The
	// dark image belongs only to the back face; no human model is implied.
	vec2 p=(UV-.5)*vec2(1.92,1.);
	vec4 a=texture(grain,p*.67);
	vec4 b=texture(grain,p*vec2(1.142,.324));
	float haze=.48*a.g+.36*b.r+.16*b.g;
	vec2 xy=(p+vec2(.012,.062))*vec2(1.18,1.13);
	vec2 edge=abs(p);
	float fog=1.-smoothstep(.239,.919,length(p*vec2(.72,1.36)));
	float light=.18+fog*.567+.246*haze;
	float foglines=.5+.5*sin(38.*p.x+1.34*haze);
	vec3 tint=mix(vec3(.144,.292,.264),vec3(.736,.76,.592),light-.123*foglines);
	xy+=(vec2(a.r,a.b)-.5)*.015;
	float slide=smoothstep(1.49,2.821,imprint);
	float inside=smoothstep(.0,.96,imprint);
	float wobble=.015*sin(imprint*3.)*(1.-smoothstep(1.18,2.616,imprint));
	xy.y-=slide*.097+wobble;
	float pen=.015+.014*(1.-inside);
	float fingers=fleck(xy,vec2(.189,.03),vec2(.267,-.198),.041,pen)*smoothstep(.153,.37,imprint);
	fingers=max(fingers,fleck(xy,vec2(.072,.025),vec2(.101,-.317),.047,pen)*smoothstep(.372,.589,imprint));
	fingers=max(fingers,fleck(xy,vec2(-.038,-.032),vec2(-.071,-.369),.049,pen)*smoothstep(.609,.847,imprint));
	fingers=max(fingers,fleck(xy,vec2(-.146,.018),vec2(-.236,-.286),.048,pen)*smoothstep(.986,1.223,imprint));
	fingers=max(fingers,fleck(xy,vec2(-.136,.227),vec2(-.371,.035),.058,pen)*smoothstep(1.196,1.465,imprint));
	vec2 palm=(xy-vec2(.018,.118))*vec2(.871,1.09);
	float stain=1.-smoothstep(.156,.225,length(palm+vec2(.03,.0)));
	float wrist=fleck(xy,vec2(.023,.257),vec2(.064,.392),.132,.048);
	float heel=max(stain,wrist)*smoothstep(1.12,1.46,imprint);
	float press=max(fingers,heel);
	float ripple=1.-smoothstep(.0,.509,abs(press-.5));
	float wet=smoothstep(.34,.58,haze);
	tint=mix(tint,vec3(.031,.073,.061),press*(.974-.164*wet-.13*slide));
	tint+=vec3(.16,.179,.152)*ripple*wet;
	vec2 mesh=fract(vec2(p.x+p.y,p.x-p.y)*6.87);
	float wire=min(min(mesh.x,1.-mesh.x),min(mesh.y,1.-mesh.y));
	tint*=.817+.183*smoothstep(.009,.065,wire);
	tint*=1.-.254*smoothstep(.418,.512,edge.y);
	tint*=1.-.302*smoothstep(.787,1.,edge.x);
	ALBEDO=OUTPUT_IS_SRGB?tint:pow(max(vec3(.001),tint),vec3(2.2));
}
