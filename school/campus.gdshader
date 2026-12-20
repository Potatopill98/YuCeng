shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Single draw family for each static cell, one material shared between rooms.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform sampler2D floor_contact : hint_default_white, repeat_disable, filter_linear_mipmap;
uniform vec3 signal_tint : source_color = vec3(.75,.89,.75);
uniform float hush : hint_range(0.0,1.0) = 0.0;
uniform float gentle : hint_range(0.0,1.0) = 0.0;
uniform vec3 desks = vec3(0.0);
varying vec3 wp;
varying vec3 wn;
varying flat vec4 trait;

void vertex() {
	wp=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	trait=INSTANCE_CUSTOM;
}

void fragment() {
	vec3 n=abs(wn);
	vec2 p=n.y>.65?wp.xz:(n.z>.59?wp.xy:wp.zy);
	vec4 a=texture(grain,p*.145);
	vec4 b=texture(grain,p*.803+vec2(.12,.45));
	float base=(a.r*.40+a.g*.31+b.b*.29);
	float h=mod(wp.y+.03,3.25);
	float v=abs(n.y);
	int k=int(trait.r*16.+.5);
	vec3 pigment=COLOR.rgb;
	float glow=trait.g*4.;
	vec3 color=pigment*(.75+.24*a.r+.14*b.b+.14*b.a);
	vec3 halo=vec3(0.);
	float rough=.77;
	float metal=0.;
	// The building has a deep unlit side. Keep unlit paint reasonably
	// legible in the gentle/cotton setting; never tone down the signs.
	float mood=1.-.53*gentle;
	float side=abs(mod(wp.x+4.5,9.)-4.5);
	float red=1.-smoothstep(.22,.48,signal_tint.g/max(.001,signal_tint.r));
	// Use hue, not intensity: no additional flashes under the existing alarm.
	vec3 spill=mix(signal_tint,vec3(1.,.181,.104),red);
	float hold=hush*red*(1.-.81*gentle);
	if (k==1 || k==2) {
		// The old slab had the same polished puddles underneath as on top.
		// Leave hairline joints and chalky water damage above fluorescents.
		vec2 dim=k==1?vec2(.618,.618):vec2(.306,.151);
		vec2 q=(p+vec2(.016,.029))/dim;
		vec2 d=(.5-abs(fract(q)-.5))*dim;
		float edge=min(d.x,d.y);
		float aa=max(fwidth(edge)*.72,.001);
		float chord=smoothstep(.0012-aa,.0025+aa,edge);
		vec2 id=floor(q);
		float tile=fract(fract(dot(id,vec2(.233,.347)))*(dot(id,vec2(.571,.211))+2.37));
		float damp=smoothstep(.52,.70,base+.032*a.a);
		if (wn.y<-.7) {
			color*=(.912+.12*tile)*(.82+.18*chord);
			color=mix(color,color*vec3(.80,.76,.63),damp);
			// Vary the bays: an old leaking beam and a quiet penumbra
			// between each pair of tubes. Do not black out the stairs.
			float rib=smoothstep(2.88,4.48,side);
			color*=mix(vec3(1.),vec3(.51,.622,.66)-rib*.322,mood);
			rough=.853;
		} else if (k==2) {
			// Small mismatched replacements and salt creep at the grout;
			// the top of the glazed dado catches a soft run of light.
			float seam=1.-smoothstep(.001,.016+aa,edge);
			float chip=smoothstep(.681,.779,b.g*.55+a.b*.25+seam*.20);
			color*=mix(vec3(.91,1.03,.977),vec3(1.07,.96,.872),tile);
			color*=(.876+.207*tile)*(.37+.63*chord);
			color=mix(color,vec3(.19,.211,.173),chip*.76);
			color*=1.-.208*damp;
			rough=mix(.74,.377-.123*damp,chord*(1.-chip));
		} else {
			color*=(.872+.155*tile)*(.48+.52*chord);
			rough=mix(.76,.464-.18*damp,chord);
			color*=1.-.221*damp;
		}
	} else if(k==3) {
		float tarnish=smoothstep(.525,.801,a.b*.72+b.g*.28);
		color=mix(color,color*vec3(1.22,.74,.38),tarnish*.8);
		metal=.55*(1.-tarnish);
		rough=.32+.30*tarnish;
	} else if(k==4) {
		vec2 wood_uv=n.y>.6?wp.xz:p;
		float strands=texture(grain,wood_uv*vec2(.111,2.56)+a.r*.074).g;
		color*=.633+.573*strands+.155*b.r;
		// Lacquer worn through at a few ridges, not a flat wood fill.
		float grain_ridge=smoothstep(.55,.82,b.g*.35+strands*.65);
		color*=vec3(.98,.91,.842)+grain_ridge*vec3(.117,.139,.112);
		rough=.46+.215*b.b-.23*grain_ridge;
	} else if(k==5) {
		float smear=texture(grain,p*vec2(.255,1.08)+b.r*.088).g;
		color+=vec3(.044,.059,.052)*smoothstep(.46,.79,smear)*smoothstep(.29,.61,a.g);
		vec2 edge=vec2(3.13-side,min(h-.845,2.693-h));
		float dust=1.-smoothstep(.013,.163,min(edge.x,edge.y));
		color=mix(color*vec3(.67,.8,.736),vec3(.135,.163,.112),dust*(.07+.18*b.r));
		rough=.756;
	} else if(k==6) {
		float pore=smoothstep(.29,.68,b.r);
		float rain=smoothstep(.46,.712,base);
		color*=(.61+.34*pore)*(1.-rain*.356);
		rough=.739-.411*rain;
	} else if(k==7) {
		// Ripples in pressed glass; the underlying pane is still opaque.
		float reflection=.5+.5*sin(p.y*3.80+p.x*.75+b.b*.58);
		color*=.48+.42*reflection+.146*a.g;
		rough=.187+.137*b.r;
		metal=.20;
		// Pressed glass, rain retained at the lower rail.
		float rivulet=smoothstep(.522,.644,texture(grain,p*vec2(1.61,.096)+.009*a.r).r);
		color*=mix(vec3(.89,.975,1.04),vec3(.38,.56,.63),rivulet);
		rough+=.16*rivulet;
	} else if(k==8) {
		rough=.3;
	} else if(k==9) {
		color*=.84+.24*b.a;
	} else if(k==10) {
		// Dense crowns stay silhouetted; break up the perfectly round edges.
		float leaf=smoothstep(.174,.548,.54*b.g+.46*a.b);
		color*=.155+.72*b.a+.30*leaf;
		rough=.946;
	} else if(k==11) {
		color=signal_tint;
		pigment=signal_tint;
		rough=.35;
	} else {
		// Damp blooms along the slab and slowly fans out; avoid long,
		// perfectly upright brown stripes on every wall and column.
		vec4 leak=texture(grain,p*vec2(.332,.118)+vec2(a.g*.023,.0));
		float lip=smoothstep(2.43,3.11,h);
		float body=leak.r*.36+leak.g*.16+base*.31+b.g*.17;
		float stain=smoothstep(.555,.743,body+.062*lip);
		color=mix(color,color*vec3(.541,.494,.343),.94*stain*(1.-v));
		color*=1.-.133*lip*(1.-v);
		// Existing PA housings only: two signal repeaters share their
		// authoritative tint. No blinking, no real lights, no extra draw.
		if (wn.z>.96 && abs(wp.z+1.7595)<.002 && h>2.50 && h<2.90) {
			vec2 bulb=vec2(abs(mod(wp.x+4.5,9.)-4.5)-.651,h-2.702);
			float r=length(bulb);
			float led=1.-smoothstep(.049,.069,r);
			// STOP has a constant extra outline, not just a hue change.
			float ring=smoothstep(.066,.077,r)*(1.-smoothstep(.083,.092,r));
			halo+=signal_tint*(led*.86+.112*(1.-smoothstep(.058,.153,r)));
			halo+=vec3(.48,.268,.111)*ring*red;
			color+=vec3(.056,.046,.032)*(1.-smoothstep(.083,.096,r));
		}
	}
	if ((k==0 || k==2) && v<.26) {
		// Broad falloff between sources, with a trace of cyan from the
		// north louvres. Multiply albedo only, never the actual PA lamps.
		float band=smoothstep(2.17,3.096,h)+.59*(1.-smoothstep(.06,.98,h));
		float seam=smoothstep(3.48,4.5,side);
		float salt=1.-smoothstep(.18,.81,base);
		float wick=smoothstep(.51,.683,.34*a.r+.39*a.g+.27*b.r);
		float damage=smoothstep(.48,.83,(salt*.4+wick*.6)*band);
		float shell=1.-smoothstep(22.46,23.0,abs(wp.x));
		vec3 glancing=vec3(.778,.884,.932)-(.33*band+.203*seam)*mood;
		color*=mix(vec3(1.),max(glancing,vec3(.29)),mood*shell);
		color=mix(color,color*vec3(.57,.47,.313),damage*.69);
		if (abs(wp.z+2.)<.21 && wn.z>.95) {
			float pa=1.-smoothstep(.38,1.35,length(vec2(side*.75,h-2.62)));
			halo+=spill*(pa*.042+pa*.088*hold);
		}
		if (abs(wp.x)>25.27 && abs(wp.x)<28.55 && wp.z< -1.61 && wp.z> -8.32) {
			// A raking steel rail shadow on the tiled stair spine.
			float softness=(1.-smoothstep(-2.78,-1.61,wp.z))*smoothstep(-8.32,-7.13,wp.z);
			float fall=wp.y+.492424*(wp.z+1.65);
			float shade=1.-smoothstep(.035,.157,abs(fall-.57));
			float crossbar=1.-smoothstep(.035,.12,abs(mod(wp.z-.27,.66)-.33));
			color*=1.-mood*softness*(.276*shade+.12*crossbar*(1.-smoothstep(.32,.58,fall)));
			color*=mix(vec3(1.),vec3(.50,.61,.64),mood*softness);
		}
	}
	if (k==0 || k==2 || k==4) {
		float fade=1.-smoothstep(0.,.25,h);
		color*=1.-(1.-v)*.37*fade;
	}
	// Keep one baked tap at 16 texels/metre. R=contact and occlusion,
	// G=cool shutters, B=PA spill, A=wet/warm shallow reflections.
	// Excludes the safe line, stop marks, circle and all raised steps.
	if ((k==1 || k==6) && wn.y>.7 && (abs(wp.y)<.002 || abs(wp.y-3.25)<.002)) {
		vec2 uv=(wp.xz+vec2(32.,wp.y>2.?44.:12.))/vec2(64.,48.);
		vec4 bay=texture(floor_contact,uv);
		float water=smoothstep(.36,.71,base+.086*a.a);
		float wet=mix(.24,.92,water);
		color*=mix(vec3(.79,.857,.872),vec3(1.),gentle)*mix(bay.r,sqrt(bay.r),.51*gentle);
		rough+=.108*(1.-bay.r)-.138*bay.a;
		halo+=vec3(.027,.077,.112)*bay.g*(.71+.46*water);
		halo+=spill*bay.b*(.029+.136*hold)*(.65+.41*water);
		halo+=vec3(.087,.061,.029)*bay.a*wet;
		// Reflection at the intersection of the reflected eye ray
		// with the real fluorescent housings. No cubemap or SSR.
		if (k==1 && wp.z> -2.1 && wp.z<2.41 && abs(wp.x)<22.64) {
			vec3 eye=CAMERA_POSITION_WORLD-wp;
			vec2 cel=wp.xz-eye.xz*(2.92/max(.29,eye.y));
			cel+=vec2(.31,.17)*(b.rb-.5);
			vec2 strip=abs(vec2(abs(mod(cel.x+4.5,9.)-4.5)-2.53,cel.y-.139));
			float streak=(1.-smoothstep(.57,1.31,strip.x))*(1.-smoothstep(.021,.46,strip.y));
			float cap=1.-smoothstep(21.33,21.98,abs(cel.x));
			float live=step(mod(cel.x+4.5,18.),13.5);
			halo+=vec3(.089,.146,.14)*wet*streak*cap*live*bay.r;
		}
	}
	if (k==1 && wn.y>.70 && wp.z< -5.95 && wp.z> -9.7) {
		vec2 p1=vec2(wp.x,wp.z+7.86);
		float r_cur=wp.y<2. ? (wp.x<0. ? length(p1+vec2(18.,0.)) : length(p1-vec2(18.,0.))) : length(p1); float s_cur=wp.y<2. ? (wp.x<0. ? desks.x : desks.y) : desks.z; float pool=1.-smoothstep(.26,1.72,r_cur); float ring=smoothstep(.92,1.12,r_cur)*(1.-smoothstep(1.22,1.42,r_cur));
		if (s_cur>.5) { float act=step(1.5,s_cur); halo+=mix(vec3(.18,.125,.052),vec3(.30,.235,.092),act)*pool+vec3(.32,.25,.10)*ring*(.35+.65*act); } else if (s_cur<-.5) { halo+=vec3(.048,.145,.102)*pool+vec3(.08,.22,.15)*ring*.45; }
	}
	float lightness=.973-.15*hush*(1.-gentle*.76);
	ALBEDO=color*lightness;
	EMISSION=pigment*glow*(.98-.18*hush*(1.-gentle))+halo;
	METALLIC=metal;
	ROUGHNESS=clamp(rough,0.,1.);
	SPECULAR=.42;
}
