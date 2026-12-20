shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;
uniform bool depressurized=false;
uniform vec2 intake_energy = vec2(1.27);
uniform float shift_clock = 0.0;
uniform vec3 swimmer = vec3(0.,-100.,0.);
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool has_grain = false;
varying vec3 field_at;

void vertex() {
	field_at = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}

// Mirrored intake bays. Project the ripple normal onto the side fixture
// and the end wall instead of reflecting the distant high bridge here.
vec3 sump_surface(vec2 p,vec3 eye,vec2 slope,float wake,float t,bool above) {
	float side=sign(p.x);
	bool first=p.y> -3.;
	bool fan=first==(side<0.);
	vec2 q=vec2(abs(p.x),p.y-(first ? 3.925 : -9.10));
	float end_z=first ? 3.775 : 3.75;
	float wall=min(min(q.x-1.70,7.875-q.x),end_z-abs(q.y));
	float stripe=sin(q.y*12.+q.x*3.1+t*1.54+sin(q.x*4.4-t)*1.6);
	float ripple=sin(q.x*9.-t*1.9+q.y*2.37+stripe*.52);
	vec2 chop=slope*vec2(side,1.)*.31+vec2(ripple,stripe)*.024;
	vec3 n=normalize(vec3(chop.x,1.,chop.y));
	vec3 ray=reflect(-vec3(side*eye.x,abs(eye.y),eye.z),n);
	float fade=pow(1.-clamp(abs(dot(n,vec3(side*eye.x,eye.y,eye.z))),0.,1.),3.);
	float lip=1.-smoothstep(.0,.58,wall);
	float meniscus=1.-smoothstep(.008,.035+fwidth(wall),abs(wall-.045-.019*ripple));
	float ladder=length((q-vec2(2.67,sign(q.y)*end_z))*vec2(1.,.62));
	float path=exp(-1.45*ladder);
	float across=(5.34-q.x)/max(.08,ray.x);
	vec2 face=vec2(q.y,-.88)+ray.zy*across;
	float contact=smoothstep(.0,.22,ray.x)*step(0.,across);
	float rack=1.-smoothstep(.09,.39,abs(face.y+.60));
	float band=rack*(1.-smoothstep(.94,1.42,abs(face.x)));
	float wheel=1.-smoothstep(1.36,1.95,length(face-vec2(0.,1.32)));
	float rim=1.-smoothstep(.04,.24,abs(length(face-vec2(0.,1.32))-1.76));
	float sparkle=smoothstep(.012,.13,chop.y+.39*chop.x);
	float sky=smoothstep(.24,.83,ray.y);
	vec3 sheen=vec3(.086,.135,.133)*(.4+sky+1.3*fade+chop.y);
	float energy=first ? intake_energy.x : intake_energy.y;
	vec3 spill=mix(vec3(.16,.102,.051),vec3(.36,.078,.028),smoothstep(1.27,4.25,energy))*min(1.,energy*.76);
	sheen+=contact*(fan ? spill*(.78*wheel+.6*rim) : vec3(.34,.53,.52)*(.81*band+.13*rack));
	sheen+=vec3(.37,.54,.38)*path*(.58+sparkle);
	vec3 color=vec3(.018,.051,.054)+sheen*(.51+.68*fade+sparkle*.39);
	color*=1.-.68*lip;
	color+=vec3(.21,.31,.28)*(.46*meniscus+max(0.,wake)*.58);
	if(!above){
		color=vec3(.033,.093,.102)+vec3(.13,.23,.20)*(sky*.75+path+sparkle*.34)+sheen*.22;
	}
	return color;
}

void fragment() {
	vec2 p = field_at.xz;
	float t = shift_clock;
	vec2 st = p*vec2(.19,.085)+t*vec2(.012,-.016);
	vec2 swash = has_grain ? texture(grain,st).rg-.5 : vec2(0.);
	vec2 wave = has_grain ? texture(grain,p.yx*vec2(.32,.24)+t*vec2(.023,.014)+swash*.11).bg-.5 : vec2(0.);
	float distance_to_eye = distance(CAMERA_POSITION_WORLD,field_at);
	float d = length(p-swimmer.xz);
	float swell = sin(d*14.-t*6.)*(1.-smoothstep(.3,2.9,d))*(1.-smoothstep(.5,1.7,abs(swimmer.y+2.27)));
	vec2 chop = swash*.43 + wave*.22 + vec2(sin(p.y*1.6+t*1.4),cos(p.x*1.42-t*1.25))*.045;
	chop += .18*swell*(p-swimmer.xz)/max(.01,d);
	vec3 eye = normalize(CAMERA_POSITION_WORLD-field_at);
	vec3 color;
	if(p.y > -20.) {
		color=sump_surface(p,eye,chop,swell,t,FRONT_FACING);
	} else {
		bool a=p.y> -88.;
		bool c=p.y< -153.;
		float lane=a ? 7.2 : (c ? 5. : 10.28);
		// Project the overhead fixtures and their housing through the wave field.
		float height=a ? 11.045 : (c ? 15.04 : 16.245);
		vec2 first=a ? vec2(-26.30,10.0833) : (c ? vec2(-154.19,10.6417) : vec2(-89.46,10.4567));
		float ripple=sin(p.x*7.+p.y*1.83+t*1.35+wave.r*4.);
		vec3 normal=normalize(vec3(chop.x*.54+.023*ripple,1.,chop.y*.43));
		vec3 ray=reflect(-vec3(eye.x,abs(eye.y),eye.z),normal);
		float fresnel=pow(1.-clamp(abs(dot(normal,eye)),0.,1.),3.);
		vec2 hit=p+ray.xz*height/max(.12,ray.y);
		float dz=abs(fract((hit.y-first.x)/first.y+.5)-.5)*first.y;
		float along=exp(-abs(hit.x-lane)*.41);
		float strip=along*exp(-dz*1.73)*smoothstep(.12,.46,ray.y);
		float scatter=smoothstep(.015,.136,chop.x*.37+chop.y);
		vec3 lamp=a ? vec3(.47,.68,.65) : (c ? (depressurized ? vec3(.57,.77,.84) : vec3(.9,.124,.054)) : vec3(.82,.42,.115));
		float fringe=exp(-.31*abs(abs(p.x-lane)-9.5));
		float sheen=fringe*(.16+.28*scatter)*(.58+.42*sin(p.y*.88+chop.x*5.));
		float sky=.072+.32*fresnel+.14*scatter;
		vec3 bed=vec3(.018,.051,.055)+vec3(.147,.241,.217)*sky;
		color=bed+lamp*(strip*.88+sheen+.045*scatter)*(1.-smoothstep(13.,37.,distance_to_eye));
		color+=vec3(.11,.18,.17)*max(0.,swell);
		if(!FRONT_FACING) color=vec3(.028,.086,.096)+(.22+.57*abs(eye.y))*bed+lamp*(strip*.34+scatter*.065);
	}
	ALBEDO = OUTPUT_IS_SRGB ? color : pow(color,vec3(2.2));
}
