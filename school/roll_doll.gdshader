shader_type spatial;
render_mode cull_disabled, diffuse_burley;
// movement = ratchet phase, proximity, listening, contact
// ink = assembly, release, reduced motion, cotton
uniform vec4 movement=vec4(0.);
uniform vec4 ink=vec4(1.,0.,0.,0.);
uniform sampler2D grain : repeat_enable, filter_linear_mipmap, hint_default_white;
uniform sampler2D wood : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
varying vec3 timber;
varying float assembled;

vec2 roll(vec2 v, float a) {
	float c=cos(a),s=sin(a);
	return vec2(v.x*c-v.y*s,v.x*s+v.y*c);
}

void vertex(){
	vec3 v=VERTEX;
	vec3 n=NORMAL;
	timber=v;
	int joint=int(round(UV.x));
	float phase=movement.x;
	float rush=movement.y;
	float bite=movement.w;
	float soft=ink.w;
	float jolt=(1.-ink.z*.71)*(1.-soft);
	float gait=sin(phase);
	float ratchet=mix(gait,smoothstep(-.52,.52,gait)*2.-1.,.51*jolt);
	float side=mod(float(joint),2.)<.5?-1.:1.;
	float lift=.026*abs(gait);
	bool leg=joint==4 || joint==5 || joint==10 || joint==11;
	bool arm=joint==2 || joint==3 || joint==8 || joint==9;
	if(leg){
		if(joint>=10){
			float knee=.07+.87*max(0.,-side*cos(phase));
			v.yz=roll(v.yz-vec2(.44,0.),knee)+vec2(.44,0.);
			n.yz=roll(n.yz,knee);
		}
		float angle=.64*side*ratchet-.19;
		v.yz=roll(v.yz-vec2(.79,0.),angle)+vec2(.79,0.);
		n.yz=roll(n.yz,angle);
	}
	if(arm){
		if(joint>=8){
			float bend=-.69-.34*side*sin(phase+.8)+rush*.296-.17*bite;
			v.yz=roll(v.yz-vec2(.922,0.),bend)+vec2(.922,0.);
			n.yz=roll(n.yz,bend);
		}
		float reach=smoothstep(.34,.96,rush);
		float angle=mix(.81*side*ratchet-.22,-1.44+.18*side+.1*ratchet,reach)-.16*bite;
		v.yz=roll(v.yz-vec2(1.29,0.),angle)+vec2(1.29,0.);
		n.yz=roll(n.yz,angle);
		float flare=side*(.154+.11*rush+.13*side*cos(phase));
		v.xy=roll(v.xy-vec2(.245*side,1.29),flare)+vec2(.245*side,1.29);
		n.xy=roll(n.xy,flare);
	}
	if(joint==1 || joint==6 || joint==7){
		float grip=smoothstep(.68,.978,rush);
		float jaw=(.003+.013*abs(gait)+grip*(.077+.017*ratchet)+bite*.039)*(1.-soft);
		if(joint==7){
			v.yz=roll(v.yz-vec2(1.626,.021),jaw*.93)+vec2(1.626,.021);
			n.yz=roll(n.yz,jaw*.93);
			v.y-=jaw;
		}
		if(joint==6)v.y-=jaw*clamp((1.672-v.y)/.053,0.,1.);
		// One mechanical stop as the jaw releases, with the head tracking
		// the chase direction independently of the shoulder swing.
		float tilt=.064+jolt*(.31-.59*smoothstep(.64,.74,rush)+.057*ratchet);
		float turn=cos(phase*.51)*.18*(1.-grip)*jolt;
		float nod=-(.115+.155*grip)+.039*ratchet*jolt;
		v.yz=roll(v.yz-vec2(1.57,.03),nod)+vec2(1.57,.03);
		n.yz=roll(n.yz,nod);
		v.xy=roll(v.xy-vec2(0.,1.57),tilt)+vec2(0.,1.57);
		n.xy=roll(n.xy,tilt);
		v.xz=roll(v.xz,turn);
		n.xz=roll(n.xz,turn);
	}
	if(!leg){
		float lean=.118+.097*rush+.107*bite;
		v.yz=roll(v.yz-vec2(.792,0.),lean)+vec2(.792,0.);
		n.yz=roll(n.yz,lean);
	}
	v.y+=lift-.048-.071*bite;
	assembled=v.y;
	VERTEX=v;
	NORMAL=normalize(n);
}

void fragment(){
	float edge=ink.x*2.25-assembled;
	if(edge<-.015)discard;
	float tag=round(UV.y);
	vec2 p=vec2(timber.x+timber.z*.47,timber.y);
	vec3 pigment=pow(COLOR.rgb,vec3(2.2));
	vec3 grit=texture(grain,p*vec2(2.16,1.86)).rgb;
	float abrasion=texture(wear,p*2.48).r;
	float fine=texture(wear,p*10.3).r;
	float woodline=texture(wood,p.yx*vec2(.51,2.7)).r;
	float dirt=smoothstep(.25,.71,.64*abrasion+.27*fine+.19*grit.g);
	float gloss=.86;
	float metal=0.;
	float sheen=.16;
	float power=.145;
	vec3 stain=mix(vec3(.16,.105,.08),vec3(1.04,1.,.95),dirt);
	if(tag==0.){
		vec2 thread=p*vec2(146.,189.);
		float w=1.-smoothstep(.07,.57,fwidth(thread.x));
		pigment*=stain*(.95+.17*w*sin(6.28*thread.x)*sin(6.28*thread.y));
	}else if(tag==1.){
		pigment*=stain*(.49+woodline*1.56);
		gloss=.47;
	}else if(tag==2.){
		pigment*=stain;
		gloss=.3+abrasion*.28;
		metal=.66;
	}else if(tag==3.){
		float cut=abs(timber.x-.125+.38*(timber.y-1.788)+.008*sin(120.*p.y)+.006*grit.g);
		float nick=1.-smoothstep(.0005,.0019+fwidth(cut)*.28,cut);
		pigment*=mix(stain,vec3(1.),.43)*(.87+.31*fine)*(.96-.74*nick);
		gloss=.36+fine*.26;
		power=.29;
	}else if(tag==4.){
		pigment*=.48+woodline;
		gloss=.31;
		sheen=.39;
	}else if(tag==5.){
		gloss=.16;
		sheen=.37;
	}else if(tag==6.){
		power=1.49;
		gloss=.21;
	}else{
		gloss=.95;
	}
	if(ink.w>.5){
		pigment=pow(COLOR.rgb,vec3(2.2));
		power=.64;
		gloss=.93;
	}
	float key=.41+.85*max(0.,dot(NORMAL,normalize(vec3(-.57,.72,.46))));
	ALBEDO=pigment*(.81+.19*ink.w);
	ROUGHNESS=gloss;
	SPECULAR=sheen;
	METALLIC=metal;
	EMISSION=pigment*power*(tag==6.?1.:key)*vec3(.83,.92,1.)*(1.-.49*ink.y);
	EMISSION+=vec3(.09,.053,.017)*(1.-smoothstep(0.,.054,edge));
}
