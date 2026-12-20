shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Station's packed grain is shared with the other seven chapters.
// One material for all three transfer lines. Falloff is pre-positioned
// on the static ceiling grid, no real-time lamp, shadow map or screen copy.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D ground_mask : filter_linear_mipmap, repeat_disable;
uniform float age=0.0;
uniform vec3 press_pos=vec3(100.0);
uniform float pressure=0.0;
uniform float gentle=0.0;
varying vec3 wp;
varying vec3 wn;
varying flat vec4 spec;

void vertex() {
	if (INSTANCE_CUSTOM.w>.9) {
		float y=(MODEL_MATRIX*vec4(VERTEX,1.)).y-press_pos.y;
		float strip=1.-smoothstep(.04,1.,y);
		VERTEX.x+=sin(age*6.8+INSTANCE_CUSTOM.b*12.+y)*strip*.34*(1.-gentle);
	}
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	spec=INSTANCE_CUSTOM;
}

void fragment() {
	vec3 n=abs(wn);
	vec2 uv=n.y>.62?wp.xz:(n.x>.62?wp.zy:wp.xy);
	vec4 pores=texture(grain,uv*vec2(.169,.132));
	vec4 scuff=texture(grain,uv*vec2(.875,.919)+vec2(.27,.31));
	float a=.44*pores.r+.24*pores.a+.32*scuff.g;
	vec3 pigment=COLOR.rgb;
	vec3 c=pigment*(.79+.27*a+.098*scuff.r);
	float rough=.78;
	float metal=0.;
	int kind=int(spec.r*16.+.5);
	float lit=spec.g*4.;
	float moist=smoothstep(.48,.67,.4*pores.r+.38*pores.g+.22*scuff.a);
	if (kind==1 || kind==2) {
		vec2 block=kind==1 ? vec2(.76,.76) : vec2(.291,.1455);
		vec2 idx=(uv+vec2(.12,.00))/block;
		vec2 edge=(.5-abs(fract(idx)-.5))*block;
		float d=min(edge.x,edge.y);
		float aa=max(.001,.81*fwidth(d));
		float grout=smoothstep(.001-aa,.004+aa,d);
		float v=fract(sin(dot(floor(idx),vec2(11.131,29.718)))*4791.513);
		c*=mix(.39,1.,grout)*(.91+.178*v);
		c*=1.-.166*moist;
		rough=mix(.72,(kind==1?.49:.36)-.197*moist,grout);
	} else if(kind==3 || kind==7) {
		float oxide=smoothstep(.488,.713,.52*pores.b+.31*scuff.g+.17*pores.g);
		c=mix(c,c*vec3(1.12,.627,.326),oxide*.89);
		rough=.31+.36*oxide;
		metal=.41*(1.-oxide);
		if (kind==7) {
			float strip=smoothstep(.51,.548,fract((uv.x+uv.y*.78)*2.646));
			c=mix(c,vec3(.019,.029,.026),strip);
			lit*=1.-strip;
		}
	} else if(kind==4 || kind==9) {
		rough=.96;
		c*=.71+.22*pores.g;
	} else if(kind==5) {
		rough=.85;
		c*=.87+.21*scuff.b;
	} else if(kind==0) {
		float leak=texture(grain,uv*vec2(.55,.044)).g;
		float stain=smoothstep(.49,.721,.48*leak+.35*pores.a+.17*scuff.r);
		c*=mix(vec3(1.),vec3(.44,.334,.18),stain*.765*(1.-n.y));
	}
	// Three colour temperatures, with individual islands of reflected light
	// and a floor-level tide line. Avoid time-based strobing.
	bool north=wp.x< -10.;
	bool south=wp.x>10.;
	bool crossway=(wp.z< -21.3 && wp.x<4.) || (wp.z>21.3 && wp.x> -4.);
	float lateral=north?wp.x+19.:(south?wp.x-19.:wp.x);
	float longitudinal=north?21.1-wp.z:(south?15.4-wp.z:wp.z+17.4);
	float well=abs(fract(longitudinal/5.7+.5)-.5)*5.7;
	float axis=abs(lateral);
	if (crossway) {
		axis=abs(abs(wp.z)-25.);
		well=abs(abs(abs(wp.x)-9.5)-4.);
	}
	float field=(1.-smoothstep(.12,2.39,well))*clamp(1.-axis*.138,0.,1.);
	float pool=mix(.044,1.,field);
	float shade=texture(ground_mask,wp.xz*.015625+vec2(.5)).r;
	float contact=mix(1.,shade,.86*n.y*(1.-smoothstep(1.17,1.6,wp.y)));
	float seal=1.-smoothstep(.44,2.77,abs(well-.47));
	// Light leaking from the three stamped frames stops just above the skirting.
	float arch=north?17.-wp.z:(south?17.-wp.z:wp.z+17.);
	vec3 bleed=vec3(.015,.099,.073)*(1.-smoothstep(.0,2.53,abs(arch)))*(.42+.58*moist);
	float low=1.-smoothstep(.02,.82,wp.y);
	float side_fade=mix(.73,1.,smoothstep(.03,.68,wp.y));
	float wear=1.-.217*low*(1.-n.y)-.193*smoothstep(3.03,3.75,axis)*n.y;
	vec3 temperature=north ? vec3(.583,.932,.822) : (south ? vec3(1.,.429,.291) : vec3(.423,.757,1.));
	vec3 reflected=c*temperature*(.011+.503*pool)*wear+bleed;
	if (south && !crossway) {
		reflected*=.63;
		reflected+=vec3(.089,.018,.006)*seal*smoothstep(1.84,3.71,axis)*(1.-smoothstep(.84,2.6,wp.y));
	}
	reflected+=n.y*.074*moist*field*temperature;
	reflected*=contact;
	float reach=1.-smoothstep(.74,5.92,distance(press_pos.xz,wp.xz));
	float fear=pressure*(1.-.81*gentle);
	reflected*=1.-.36*fear;
	if (spec.a<.5) {
		reflected+=vec3(.103,.023,.009)*reach*(.54+.46*field)*(1.-.6*gentle);
	} else {
		reflected*=.52;
		if (kind==5) reflected+=pigment*vec3(.136,.078,.043);
	}
	c*=side_fade*wear*mix(.46,1.,contact);
	ALBEDO=c;
	EMISSION=reflected+pigment*lit*(1.-.087*fear);
	ROUGHNESS=rough;
	METALLIC=metal;
	SPECULAR=.42;
}
