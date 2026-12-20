shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float rinse=0.;
uniform float clearout=0.;
uniform float seat_x=1.47;
float shadowplane(vec2 v,vec2 centre,vec2 extent,float blur){
	vec2 p2=max(abs(v-centre)-extent,vec2(0.));
	return 1.-smoothstep(.0,blur,length(p2));
}
varying vec3 p;
varying vec3 a;

void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	a=abs(normalize(MODEL_NORMAL_MATRIX*NORMAL));
}

void fragment(){
	// Tile, glazed ceramic, fabric and formica use the existing game's grain.
	vec2 u=a.y>.61?p.xz:(a.x>.65?p.zy:p.xy);
	vec2 px=max(fwidth(u),vec2(.0005));
	vec4 dirt=texture(grain,u*vec2(.168,.098));
	vec4 fine=texture(grain,u*.638);
	vec3 c=COLOR.rgb;
	float kind=COLOR.a;
	float r=.67;
	float metal=.03;
	vec3 pool=vec3(0.);
	float back=.08;
	float aged=smoothstep(.44,.75,dirt.g*.74+fine.b*.26);
	c*=.84+.24*fine.g+.09*dirt.b;
	if(kind<.3) {
		// Wet room floor and porcelain dado. Don't make tiny grout alias at distance.
		vec2 span=kind<.16?vec2(.48):vec2(.262,.132);
		vec2 f=u/span;
		if(kind>=.16)f.x+=mod(floor(f.y),2.)*.5;
		vec2 edge=(.5-abs(fract(f)-.5))*span;
		float line=1.-smoothstep(.001,.006+max(px.x,px.y)*.9,min(edge.x,edge.y));
		line*=1.-smoothstep(.014,.069,max(px.x,px.y));
		float tone=mod(floor(f.x)+floor(f.y),2.);
		float wet=smoothstep(.4,.69,dirt.g*.82+fine.r*.18);
		c*=1.-line*.51-tone*(kind<.16?.124:.045)-wet*.13;
		r=mix(.64,.21,wet)+.18*line;
		c*=.84+.16*smoothstep(0.,.207,abs(p.y));
		metal=.065;
		if(kind<.16 && p.y<.012){
			// Low-cost contact occlusion under actual fixtures, not extra shadow lights.
			float occ=1.-smoothstep(.0,.53,6.-abs(p.x));
			if(p.z>0.){
				occ+=shadowplane(u,vec2(0.,3.8),vec2(1.35,.51),.69);
				occ+=shadowplane(u,vec2(-4.96,6.37),vec2(.857,2.79),.60);
				occ+=shadowplane(u,vec2(5.32,5.35),vec2(.575,2.69),.59);
			} else if(p.z< -7.5 && p.z> -16.6){
				occ+=shadowplane(u,vec2(-1.134,-15.723),vec2(2.,.61),.62);
				occ+=shadowplane(u,vec2(-5.16,-12.512),vec2(.65,3.45),.55);
				occ+=shadowplane(u,vec2(5.24,-10.127),vec2(.66,2.39),.46);
				float shine=shadowplane(u,vec2(-1.39,-14.),vec2(.524,.29),.68);
				pool=vec3(.085,.011,.006)*shine*wet;
			} else if(p.z< -16.6 && p.z> -22.7){
				float shade=length((u-vec2(seat_x,-21.366))*vec2(1.,1.12));
				occ+=1.27*(1.-smoothstep(.235,.938,shade))+.31*(1.-smoothstep(.42,.52,shade));
				occ+=.41*(1.-smoothstep(.0,.57,22.7+p.z));
			}
			c*=1.-min(.71,occ*.45);
		}
	} else if(kind<.46) {
		// Flaking plaster.
		c*=1.-aged*.21;
		c=mix(c,vec3(.19,.18,.136),smoothstep(.68,.79,dirt.r*.39+fine.b*.61)*.22);
		r=.87;
	} else if(kind<.57) {
		// Grey-green water and chrome.
		r=.17+fine.r*.13;
		metal=.48;
	} else if(kind<.68) {
		// Walnut and stained moulding.
		float ring=sin(u.y*181.+dirt.g*29.);
		c*=.89+.115*ring*(1.-smoothstep(.006,.021,px.y));
		r=.40+aged*.15;
	} else if(kind<.79) {
		c*=.9+.125*sin(u.x*36.+dirt.b)*(1.-smoothstep(.021,.085,px.x));
		r=.84;
	} else {
		c*=mix(vec3(1.),vec3(.92,.66,.38),aged*.55);
		r=.51+aged*.22;
		metal=.19;
	}
	// The emulsion rises through exposed walls. No camera or full-screen flash.
	float ink=smoothstep(-.25,.31,rinse*4.3-.45-p.y);
	c=mix(c,vec3(.19,.14,.104),ink*clearout*.85);
	float line=rinse>0.?1.-smoothstep(.025,.164,abs(rinse*4.3-.45-p.y)):0.;
	vec3 paint=OUTPUT_IS_SRGB?c:pow(max(c,vec3(.0008)),vec3(2.2));
	ALBEDO=paint;
	METALLIC=metal;
	ROUGHNESS=r;
	EMISSION=paint*back+pool+vec3(.39,.19,.062)*line;
}
