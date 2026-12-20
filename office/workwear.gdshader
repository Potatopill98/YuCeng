shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap_anisotropic;
uniform int finish;
uniform vec3 tint = vec3(1.0);
uniform float powered = 0.0;
uniform bool handheld = false;

varying vec3 grip_pos;
void vertex() {
	grip_pos=VERTEX;
}
void fragment() {
	vec3 tex = texture(grain,UV*(handheld?5.82:1.52)).rgb - 0.5;
	float stain = texture(grain,UV*(handheld?1.45:.22)).r - 0.5;
	vec3 base = COLOR.rgb * tint;
	float edge = pow(1.0 - max(dot(NORMAL, VIEW),0.0),3.0);
	ROUGHNESS = 0.67;
	if (finish < 2) {
		float weave = sin((UV.x+UV.y)*1700.0)*sin((UV.x-UV.y)*1900.0);
		float fade = 1.0-smoothstep(0.00035,0.002,length(fwidth(UV)));
		base *= 1.0 + stain*0.75 + tex.r*0.65 + tex.g*0.38 + 0.16*weave*fade;
		ROUGHNESS = 0.88;
		RIM = 0.24;
		RIM_TINT = 0.6;
	} else if (finish == 2) {
		base *= 1.0 + tex.r*0.34;
		ROUGHNESS = 0.56 + tex.r*0.23;
	} else if (finish == 3) {
		METALLIC = 0.62;
		ROUGHNESS = 0.36+0.37*tex.r;
	} else if (finish == 4) {
		METALLIC = 0.48;
		ROUGHNESS = 0.16;
		vec3 refl = reflect(-VIEW,NORMAL);
		float strip = smoothstep(0.0,0.035,0.054-abs(refl.y+refl.x*0.1-0.33));
		EMISSION = vec3(0.35,0.55,0.58)*(0.22*edge+strip*0.25);
	} else if (finish == 5) {
		ROUGHNESS = 0.43;
		EMISSION = base * 0.07;
	} else if (finish == 6) {
		base *= 0.89 + stain*0.56 + tex.r*0.28;
		float wear = smoothstep(0.19,0.32,tex.g*0.86+stain*0.59+0.09*edge);
		base = mix(base,vec3(0.13,0.115,0.08),wear*0.62);
		ROUGHNESS = 0.35+tex.r*0.24;
		METALLIC = 0.13;
	} else {
		EMISSION = vec3(1.0,0.9,0.68) * powered * 3.4;
	}
	if (handheld) {
		// Hand.glb is in grip-local metres. Scratches must move with the
		// enamel, not stick to the screen or alter the other players' suits.
		float crown = clamp(.6+.67*NORMAL.y, .0, 1.);
		float falloff = mix(.15,.41,crown);
		if(finish<2){
			float hem = dot(grip_pos-vec3(.046,-.017,.069),vec3(.56,-.478,.677));
			float braid = 1.-smoothstep(.0008,.00195,abs(hem-.059));
			float grease = smoothstep(.055,.31,-.55*stain+.76*tex.g);
			base*=1.-.34*grease-.42*braid;
			base*=.85+.13*tex.b+.17*crown;
			ROUGHNESS=.81+.13*tex.r;
		} else if (finish==2) {
			// Scuffed leather fingertips and fine ribbing around the boot.
			float toe = smoothstep(.026,.048,-grip_pos.x)*(1.-smoothstep(.052,.076,abs(grip_pos.z)));
			float nap = smoothstep(.088,.27,tex.g-.37*stain);
			float knurl = 1.-smoothstep(.00052,.0013,abs(mod(grip_pos.z+.002,.004)-.002));
			float grooves = 1.-smoothstep(.0006,.0018,fwidth(grip_pos.z));
			base=mix(base,vec3(.107,.079,.052),toe*nap*.31);
			base*=.85+.3*tex.g+.23*tex.r+.13*crown-.23*knurl*grooves*(1.-toe);
			ROUGHNESS=.57+.19*tex.r+.14*nap;
			falloff+=.073*toe;
		} else if (finish==3 || finish==6) {
			// Narrow scuff lines resolve into exposed metal on high-contact
			// bezels, cut back before the rubber rings and the glass.
			float z=grip_pos.z;
			float flange=min(abs(z+.185),min(abs(z+.151),abs(z-.089)));
			float bare=1.-smoothstep(.00018,.00255,flange+.002*tex.b+.0017*tex.r);
			float chip=smoothstep(.135,.31,tex.g+.49*tex.b+.233*stain);
			float brass=clamp(bare*.92+chip*.59,0.,1.);
			base=mix(base,vec3(.193,.162,.115),brass);
			ROUGHNESS=mix(.42+.21*tex.r,.61,brass);
			METALLIC=mix(METALLIC,.72,brass);
			EMISSION+=vec3(.039,.043,.043)*brass*(.21+.72*crown);
		} else if (finish==5){
			float rubbed=smoothstep(.076,.26,tex.g+.55*tex.b);
			base*=.75-.32*rubbed;
			ROUGHNESS=.56+.19*rubbed;
		}
		EMISSION += base*falloff + vec3(.015,.017,.018)*edge;
	}
	ALBEDO = base;
}
