shader_type spatial;
render_mode unshaded;
uniform sampler2D negative : filter_linear_mipmap, repeat_disable;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float bath=0.0;
uniform bool witness=false;

void fragment() {
	vec2 uv=UV;
	float grit=texture(grain,uv*vec2(1.3,.86)).r;
	vec3 color=vec3(.81,.754,.61);
	if(witness) {
		float l=texture(negative,uv).r;
		float den=smoothstep(.033,.756,l);
		vec3 proof=mix(vec3(.058,.065,.067),vec3(.921,.863,.718),den);
		float wet=smoothstep(.07,.65,bath*1.41-(1.-uv.y)*.58-grit*.14);
		color=mix(color,proof,wet);
	} else {
		// Portrait set samples are anonymous cutouts, not people or imported media.
		vec2 q=uv-vec2(.5,.375);
		float roll=COLOR.r*16.0; float variant=fract(roll*.682);
		q.x+=sin(roll)*.057;
		float head=length(q*vec2(4.55+variant,3.91));
		float collar=length((q-vec2(0.,.697))*vec2(1.55,2.53));
		float neck=step(abs(q.x),.096)*step(.141,q.y)*step(q.y,.52);
		float badge=step(abs(q.x-.235),.087)*step(abs(q.y-.487),.026);
		float back=.1+.055*sin(roll*7.)+max(.0,1.-length(vec2(q.x,q.y+.17)))*.48;
		float inside=max(neck,1.-smoothstep(.954,1.,min(head,collar)));
		color=mix(vec3(.72,.77,.756)*back,vec3(.05,.058,.065),inside);
		color+=vec3(.62,.57,.47)*badge;
	}
	color*=.94+grit*.094;
	ALBEDO=OUTPUT_IS_SRGB?color:pow(max(color,vec3(.001)),vec3(2.2));
}
