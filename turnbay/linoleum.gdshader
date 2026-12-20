shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
uniform vec2 ready_bays=vec2(0.,1.);
uniform float angle=0.;
uniform float lowered=0.;
varying vec3 world;
varying vec3 face;
varying vec3 local;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	face=abs(normalize(MODEL_NORMAL_MATRIX*NORMAL));
	local=abs(VERTEX);
}
float patch(vec2 p,vec2 box,float blur){
	vec2 gap=max(abs(p)-box,vec2(0.));
	return 1.-smoothstep(0.,blur,length(gap));
}
float lines(float x,float thickness,float aa){
	return 1.-smoothstep(thickness,thickness+aa,abs(x));
}
void fragment(){
	float finish=COLOR.a;
	vec2 q=face.y>.65?world.xz:(face.x>.688?world.zy:world.xy);
	vec2 fw=fwidth(q);
	float aa=max(.0012,max(fw.x,fw.y));
	float close=1.-smoothstep(.006,.038,aa);
	vec4 a=texture(grain,q*.549);
	vec4 b=texture(grain,q*.117+vec2(.091,.441));
	float paint=a.r*.33+b.b*.67;
	float lip=1.-smoothstep(.0,.028,.5-max(min(local.x,local.y),min(local.z,max(local.x,local.y))));
	vec3 color=COLOR.rgb*(.765+.285*a.g+.162*b.r);
	vec3 light=vec3(0.);
	float gloss=.329;
	float grit=.646;
	float spec=.052;
	float depth=.068;
	if(finish<.176){
		vec2 p=world.xz;
		float r=length(p);
		vec2 slot=vec2(cos(angle)*p.x-sin(angle)*p.y,sin(angle)*p.x+cos(angle)*p.y);
		vec2 grout=(.5-abs(fract((p+vec2(.301,.313))/.593)-.5))*.593;
		float seam=1.-smoothstep(.0015,.004+aa,min(grout.x,grout.y));
		float faded=smoothstep(.372,.628,a.r*.37+b.g*.63);
		float stroke=lines(r-4.54,.027,aa)+lines(r-4.672,.0081,aa);
		float lane=lines(abs(p.x)-1.68,.034,aa);
		float zone=1.-smoothstep(4.321,4.61,r);
		float channel=abs(slot.x-1.68);
		float dark=zone*.91*smoothstep(.43,1.047,channel);
		dark+=.574*(1.-smoothstep(.0,.516,abs(abs(p.y)-5.257)))*lowered;
		dark+=.743*patch(p-vec2(.0,11.739),vec2(.582,7.068),.494);
		dark+=.64*patch(vec2(abs(p.x)-5.266,p.y-10.956),vec2(.499,4.95),.452);
		dark+=.578*patch(p-vec2(.0,-6.091),vec2(.736,.512),.651);
		dark+=.587*patch(p-vec2(-3.61,6.142),vec2(.727,.541),.652);
		dark+=.481*patch(p-vec2(-4.208,-10.47),vec2(.769,.418),.536);
		color*=.858+.21*paint+.132*a.g-.281*seam*close;
		color=mix(color,vec3(.7,.486,.198),.68*lane*zone+.49*min(1.,stroke));
		float arc=lines(r-5.889,.057,aa)*(1.-smoothstep(2.709,2.988,abs(p.x)));
		color=mix(color,vec3(.89,.295,.17),arc*(.85-.22*faded));
		color*=1.-clamp(dark,.0,.941);
		grit=.388+.277*a.g+.24*seam;
		vec2 proj=p+(p-CAMERA_POSITION_WORLD.xz)*3.32/max(.3,CAMERA_POSITION_WORLD.y);
		vec2 lamp=vec2(abs(proj.x)-2.392,abs(fract((proj.y-7.287)/4.387+.5)-.5)*4.387);
		float cast=patch(lamp,vec2(.61,.171),.647+paint)*(1.-smoothstep(10.,14.,abs(proj.y-11.67)));
		float sheen=patch(vec2(abs(fract(proj.x/3.1+.5)-.5)*3.1,proj.y+8.963),vec2(.814,.15),1.162);
		light+=vec3(.137,.157,.144)*(cast+sheen)*(.27+.569*a.g)*(1.-.64*seam);
		light+=vec3(.012,.073,.039)*(1.-smoothstep(.0,1.4,abs(abs(p.y)-5.267)))*(p.x<0.?ready_bays.x:ready_bays.y);
	}else if(finish<.405){
		float run=texture(grain,q*vec2(.971,.171)).r;
		color*=.739+.233*paint+.137*run+.167*smoothstep(.04,1.551,world.y);
		grit=.831;
	}else if(finish<.51){
		vec2 scratch=q*vec2(.79,1.84);
		float flake=smoothstep(.559,.742,.596*paint+.416*a.g+.115*lip);
		float streak=texture(grain,scratch*vec2(1.125,.089)).b;
		color=mix(color,vec3(.475,.232,.117),flake*.647);
		color*=.782+.164*streak+.178*a.b+.164*lip;
		grit=.398+.337*paint;
		spec=.238;
	}else if(finish<.61){
		// Tarnished brass, catches edges of the cart and handwheel spokes.
		color*=.868+.26*b.r+.13*lip;
		grit=.231+.283*paint;
		spec=.438;
		depth=.127;
	}else if(finish<.745){
		float paper=texture(grain,q*vec2(.9,2.2)).r;
		color*=.783+.316*paper+.119*lip;
		grit=.871;
		depth=.124;
	}else if(finish<.90){
		color*=.781+.197*b.g+.169*lip;
		grit=.379+.218*a.r;
		depth=.254;
	}else if(finish<.95){
		float ok=finish<.918?ready_bays.x:ready_bays.y;
		light+=mix(vec3(.416,.101,.022),vec3(.032,.62,.357),ok);
		color*=.529;
	}else if(finish<.976){
		light+=vec3(.526,.373,.181);
		color*=.622;
	}else{
		light+=vec3(.045,.3,.224);
	}
	vec3 ink=OUTPUT_IS_SRGB?color:pow(max(vec3(.001),color),vec3(2.2));
	ALBEDO=ink;
	METALLIC=spec;
	ROUGHNESS=grit;
	SPECULAR=gloss;
	EMISSION=ink*depth+light;
}
