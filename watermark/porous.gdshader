shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform vec2 interlock=vec2(0.);
uniform vec2 pump=vec2(0.);
uniform float stain=0.;
uniform float flow_clock=0.;
varying vec3 world;
varying vec3 axis;
varying vec3 loc;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=abs(normalize(MODEL_NORMAL_MATRIX*NORMAL));
	loc=abs(VERTEX);
}
float box(vec2 d,vec2 halfsize,float feather){
	return 1.-smoothstep(.0,feather,length(max(abs(d)-halfsize,vec2(0.))));
}
float spacebar(float n,float w,float feather){return 1.-smoothstep(w,w+feather,abs(n));}
void fragment(){
	vec2 uv=axis.y>.66?world.xz:(axis.x>.69?world.zy:world.xy);
	float stock=COLOR.a;
	vec2 pix=fwidth(uv);
	float aa=max(.0014,max(pix.x,pix.y));
	float nearfield=1.-smoothstep(.009,.053,aa);
	vec4 n=texture(grain,uv*.54);
	vec4 q=texture(grain,uv*.126+vec2(.752,.166));
	float crumb=n.g*.42+n.r*.18+q.g*.4;
	float edge=1.-smoothstep(.0,.032,.5-max(min(loc.x,loc.y),min(loc.z,max(loc.x,loc.y))));
	float rough=.55;
	float metal=.054;
	float spec=.375;
	float amb=.055;
	vec3 glow=vec3(0.);
	vec3 paint=COLOR.rgb*(.743+.32*n.r+.21*q.b);
	if(stock<.05){
		// Two opaque, single-depth surfaces. No screen textures, depth reads,
		// reflection passes or transparency. Pipes and floats are real.
		vec2 p=world.xz;
		float t=flow_clock;
		float strength=.51+.78*pump.x;
		vec3 rp=texture(grain,p*vec2(.397,.913)+vec2(.083*t,.161*t)).rgb;
		vec3 rs=texture(grain,p.yx*vec2(.621,.263)+vec2(.046*t,-.072*t)).rgb;
		vec2 disturbance=(rp.xy-rs.yz)*strength;
		vec3 camera=CAMERA_POSITION_WORLD-world;
		float bank=abs(abs(p.x)-4.28);
		float caustic=pow(max(.0,1.-abs(.84-dot(rp.xy,rs.yz))*.99),7.);
		vec2 refr=p-camera.xz*(3.62-world.y)/max(.263,camera.y)+disturbance*vec2(1.,2.3);
		vec2 center=vec2(abs(refr.x)-4.28,refr.y);
		float tube=box(center,vec2(1.42,.106),.057+aa*5.);
		float side=box(vec2(center.x,abs(center.y)-8.779),vec2(1.104,.175),.22+aa*4.);
		float fringe=box(vec2(bank-1.523,abs(p.y)-4.96),vec2(.187,1.037),.82);
		float edge_mask=1.-smoothstep(3.776,4.08,bank);
		float fres=clamp(1.-abs(normalize(camera).y),0.,1.);
		float white=pow(fres,2.);
		vec2 refp=vec2(bank,abs(p.y))+disturbance*.27;
		float floatline=box(refp-vec2(2.18,4.61),vec2(.17,.17),.356);
		float foam=smoothstep(.72,.97,n.r*.39+rs.b*.53+rp.b*.28)*floatline;
		paint=mix(vec3(.061,.177,.181),vec3(.203,.36,.348),.66*crumb+.25*caustic);
		paint*=.37+.718*edge_mask;
		glow=vec3(.042,.083,.075)*(.26+.371*fres)*edge_mask+vec3(.23,.36,.327)*(tube+.48*side)*(.22+white);
		glow+=vec3(.167,.063,.01)*fringe*(.395+rp.x)*white+vec3(.042,.118,.113)*caustic*strength;
		glow+=vec3(.167,.27,.22)*foam;
		rough=.148+.26*rp.r;
		spec=.625;
		metal=.203;
		if(axis.y>.8){
			NORMAL=normalize(NORMAL+(VIEW_MATRIX*vec4(disturbance.x*.17,0.,disturbance.y*.17,0.)).xyz);
		}
	}else if(stock<.14){
		vec2 p=world.xz;
		vec2 seams=(.5-abs(fract((p+vec2(.155,.327))/.79)-.5))*.79;
		float grout=spacebar(min(seams.x,seams.y),.002,aa+.004);
		float trim=spacebar(min(seams.x,seams.y)-.011,.002,aa);
		float dark=.58*box(vec2(abs(p.x)-7.017,abs(p.y)-10.002),vec2(.977,1.109),.798);
		dark+=.74*box(p-vec2(-1.225,6.891),vec2(1.047,.398),.494);
		dark+=.79*box(vec2(abs(abs(p.x)-4.28)-1.382,abs(p.y)-6.66),vec2(.114,.085),.261);
		dark+=.64*box(p-vec2(4.529,14.611),vec2(3.322,.066),.564);
		dark+=.72*box(p-vec2(-7.536,15.682),vec2(.82,2.209),.608);
		dark+=.62*box(vec2(abs(p.x-1.543),p.y-12.41),vec2(.182,5.691),.412);
		float wear=texture(grain,p*vec2(.126,1.84)).r;
		paint*=clamp(.788+.232*crumb+.19*wear-(.43*grout-.113*trim)*nearfield,.29,1.26)*(1.-min(dark,.937));
		rough=.438+.368*n.b+.097*grout;
		vec2 proj=p+(p-CAMERA_POSITION_WORLD.xz)*3.597/max(.12,CAMERA_POSITION_WORLD.y);
		float shade=box(vec2(abs(proj.x)-4.28,abs(proj.y)-8.834),vec2(.981,.151),1.996);
		shade+=box(proj-vec2(-4.279,15.482),vec2(1.06,.184),1.783);
		glow+=vec3(.088,.129,.116)*shade*(.12+.521*wear)*(.87-.538*grout);
	}else if(stock<.194){
		vec2 gap=abs(fract(uv*vec2(23.,3.36))-.5);
		float grate=(1.-smoothstep(.15,.237,gap.x))*(1.-smoothstep(.287,.366,gap.y))*nearfield;
		paint*=.66+.312*crumb-.535*grate+.102*edge;
		metal=.43;
		rough=.357+.344*n.g;
	}else if(stock<.274 || (stock>.61 && stock<.631)){
		bool dry=stock>.61;
		vec2 d=(.5-abs(fract((uv+vec2(.073,.091))/vec2(.332,.221))-.5))*vec2(.332,.221);
		float seam=spacebar(min(d.x,d.y),.0017,aa+.004);
		float run=texture(grain,uv*vec2(2.78,.171)).b;
		float film=.537*run+.33*q.g+.133*n.b;
		paint*=.66+.34*film+.188*q.g-.39*seam*nearfield;
		rough=.31+.26*crumb+.31*seam;
		if(dry){
			// One thin wet stripe rises. Plaster below, the brass ruler,
			// fixed gauge and dry floor do not move.
			float speck=texture(grain,vec2(uv.x*.77,uv.y*.219)).b;
			float drag=texture(grain,vec2(uv.x*3.8,uv.y*.072)).r;
			float height=.378+stain*1.978+.143*(speck-.5)+.099*(n.b-.5);
			float s=height-world.y;
			float skirt=.234+.579*pow(drag,3.)+.092*film;
			float wet=smoothstep(-.049,.035,s)*(1.-smoothstep(skirt-.157,skirt,s));
			float meniscus=spacebar(s-.022,.012,aa+.017)*(.63+.32*n.r);
			float rust=spacebar(s-.104,.071,.048)*(.26+.54*n.g);
			paint=mix(paint,vec3(.086,.173,.142)*(.6+.7*film),wet*.937);
			paint=mix(paint,vec3(.271,.151,.099),rust*.72);
			paint*=.98-.135*smoothstep(1.93,2.739,abs(uv.x-4.56));
			rough=mix(rough,.171,wet);
			glow+=vec3(.237,.378,.323)*meniscus;
			amb=.122;
		}
	}else if(stock<.388){
		float drip=texture(grain,uv*vec2(.676,.095)).r;
		paint*=.604+.274*drip+.19*q.g+.171*smoothstep(.75,2.14,world.y);
		rough=.83;
	}else if(stock<.521){
		float peel=smoothstep(.569,.738,crumb*.62+n.b*.371+edge*.159);
		float run=texture(grain,uv*vec2(.931,.203)).g;
		paint=mix(paint,vec3(.455,.219,.12),peel*.723);
		paint*=.722+.184*run+.206*q.b+.183*edge;
		metal=.329;
		rough=.346+.311*crumb;
	}else if(stock<.606){
		paint*=.747+.26*q.r+.201*edge;
		rough=.246+.266*crumb;
		metal=.537;
		amb=.096;
	}else if(stock<.77){
		paint*=.781+.268*n.r+.164*edge;
		rough=.623;
		amb=.219;
	}else if(stock<.895){
		paint*=.768+.207*n.r+.19*edge;
		rough=.343+.261*crumb;
		metal=.138;
		amb=.19;
	}else if(stock<.951){
		float lit=stock<.906?pump.x:(stock<.924?interlock.y:interlock.x);
		glow=mix(vec3(.329,.088,.017),vec3(.048,.473,.294),lit);
		paint*=.343;
	}else if(stock<.975){
		glow=vec3(.604,.392,.171);
	}else{
		glow=vec3(.113,.473,.359);
	}
	vec3 ink=OUTPUT_IS_SRGB?paint:pow(max(vec3(.001),paint),vec3(2.2));
	ALBEDO=ink;
	METALLIC=metal;
	ROUGHNESS=rough;
	SPECULAR=spec;
	EMISSION=ink*amb+glow;
}