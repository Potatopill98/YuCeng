shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D grain: repeat_enable, filter_linear_mipmap;
uniform sampler2D cast_sheet: repeat_disable, filter_linear_mipmap;
uniform vec3 act=vec3(1.,0.,0.); // work voltage, occupant, standing
uniform float age;
varying vec2 q;
void vertex(){
	q=(MODEL_MATRIX*vec4(VERTEX,1.)).xy;
}
void fragment(){
	vec2 p=(q-vec2(1.44,0.))/vec2(5.93,5.28);
	vec4 stock=texture(grain,q*vec2(.488,.275));
	vec4 wear=texture(grain,q*.22);
	float phase=q.x*8.752+.094*stock.r+.146*sin(q.y*.92);
	float ribs=.946+.064*sin(phase)+.017*sin(phase*3.053);
	float seam=1.-smoothstep(.004,.019+fwidth(q.x)*.51,abs(fract(q.x/1.426)-.5)*1.426);
	float stain=smoothstep(.528,.732,.63*wear.g+.37*stock.r);
	float thread=ribs*(.858+.278*stock.g-.152*stain-.19*seam);
	vec2 mask=p+vec2(.0009*sin(phase),.00047*(stock.g-.5));
	vec3 col=texture(cast_sheet,mask,.51).rgb;
	// Plant the feet, draw the knees together and raise the seat of the
	// trousers with the coat. Above the waist the two masks share ONE
	// inverse translation, preserving their overlap at every pose.
	const float centre=.679154;
	const float knee=.039;
	const float waist=.099;
	float stand=act.z;
	float brace=4.*stand*(1.-stand);
	vec2 lift=vec2(.012*stand+.0012*sin(age*3.11),.203*stand);
	float reach=clamp((mask.y-knee)/(waist-knee+lift.y),0.,1.);
	vec2 legs=mask-lift*reach;
	legs.x+=(legs.x-centre)*.19*brace*4.*reach*(1.-reach);
	vec2 coat=mask-lift;
	// Press the arms against the rests and pitch the cap forward before
	// standing. The fingers release once the knees carry the weight.
	float palm=smoothstep(.092,.11,abs(coat.x-centre))*(1.-smoothstep(.095,.284,coat.y));
	coat.y+=palm*(.051*brace+.036*stand);
	coat.x-=.031*brace*smoothstep(.162,.527,coat.y);
	float man=texture(cast_sheet,coat,1.13).g;
	float boots=texture(cast_sheet,legs,1.08).b;
	float cast=max(man,boots)*act.y;
	float lit=1.-smoothstep(.378,1.073,length((q-vec2(5.058,1.427))*vec2(.328,.311)));
	float cold=1.-smoothstep(.731,1.104,length((q-vec2(5.112,2.01))*vec2(.287,.289)));
	vec3 room=mix(vec3(.012,.019,.023),vec3(.103,.149,.164),cold);
	vec3 light=vec3(.793,.433,.194)*lit*act.x*(1.-.971*col.r);
	vec3 cloth=(room+light)*thread;
	cloth*=1.-.961*cast;
	cloth*=.524+.476*smoothstep(.015,.35,q.y);
	ALBEDO=cloth;
}
