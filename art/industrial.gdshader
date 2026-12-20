shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// The first two zones have an 8 texel/m light field. Beyond its bounds
// fall back to the travelling lights. All wetness is local.
uniform sampler2D press : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D grime : filter_linear_mipmap, repeat_enable;
uniform sampler2D pools : filter_linear_mipmap, repeat_disable;
uniform vec3 stock : source_color = vec3(.5);
uniform int skin = -1;
uniform int finish_sector = -1;
uniform float power_loss = 0.;
uniform float rupture = 0.;
varying vec3 p;
varying vec3 n;
void vertex() {
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment() {
	vec3 an=abs(n);
	vec2 st=(an.y>.64?p.xz:an.z>.67?p.xy:p.zy);
	vec2 sample_uv=(vec2(p.x,-p.z)+vec2(9.,5.))/vec2(64.,112.);
	vec3 field=texture(pools,sample_uv).rgb*(1.-smoothstep(.497,.504,max(abs(sample_uv.x-.5),abs(sample_uv.y-.5))));
	vec3 grain=texture(grime,st*.306).rgb;
	vec3 dry=texture(grime,st*vec2(.673,.193)+vec2(.123,.611)).rgb;
	vec3 cold=vec3(.61,.909,.89);
	vec3 warning=vec3(1.,.514,.204);
	float local=1.-smoothstep(2.4,12.3,length(p.xz-vec2(-3.42,-3.)));
	float cool=field.r;
	float hot=field.g;
	float aftermath=local*rupture;
	cool*=1.-aftermath*.71;
	hot=min(1.,hot+.72*aftermath);
	float dir=.64+.252*abs(n.y)+.097*n.z;
	vec3 pool=dir*(cold*cool*.58+warning*hot*.531);
	float control=.67+.224*grain.r+.178*grain.g+.21*dry.b;
	float ao=1.-field.b*.765*max(n.y,0.);
	float rough=.665;
	float metal=.0;
	vec3 ink=stock;
	vec3 em=vec3(0.);
	float height_mm=0.;
	float coat=.0;
	if(skin<0) {
		vec3 dyed=OUTPUT_IS_SRGB?COLOR.rgb:pow(COLOR.rgb,vec3(2.2));
		ink=texture(press,UV).rgb*dyed;
		float power=COLOR.a;
		if(UV2.x>.5 && UV2.x<1.5) {
			ink=mix(ink,warning,rupture*.73);
			power*=1.-.62*rupture;
		}
		if(UV2.x>1.5 && UV2.x<2.5) power*=mix(.11,1.,rupture);
		if(UV2.x>2.5) power*=.84+.16*dry.g;
		em+=ink*power;
		rough=.388+.317*grain.g;
		metal=.136;
	} else if(skin==0) {
		// Sawn concrete panels, twin expansion joints, residual dampness.
		vec2 cell=fract(st/vec2(1.22,2.44));
		vec2 sep=min(cell,1.-cell)*vec2(1.22,2.44);
		float edge=min(sep.x,sep.y);
		float sw=max(fwidth(edge),.001);
		float seam=smoothstep(.004-sw,.010+sw,edge);
		float tide=smoothstep(.464,.69,grain.r*.76+dry.g*.24);
		ink*=.72+.327*grain.b;
		ink*=.47+.53*seam;
		ink*=1.-tide*.37;
		// Wet cement scatters less under the actual travelling lights.
		// Long, broken wet patches in the open gutter and around the tank.
		float runoff=texture(grime,st*vec2(.49,.124)+.378).r;
		float damp=smoothstep(.34,.672,runoff*.59+dry.b*.41);
		float rain=finish_sector==5?.62:.0;
		coat=clamp(.76*tide+damp*(.53+rain)+rain*.24,.0,1.)*seam;
		float arris=1.-smoothstep(.012,.033+sw,edge);
		height_mm=3.7*seam-1.3*arris+mix(1.24,.34,coat)*(grain.g+.67*dry.r);
		ink*=1.-.21*coat+.17*arris*seam;
		rough=mix(.756,.155,coat);
		float grazing=pow(clamp(1.-dot(NORMAL,VIEW),.0,1.),3.);
		em+=cold*(.012+rain*.051)*coat*grazing;
		// Deliberately broken pools, not screen-space reflections.
		em+=pool*(.037+tide*.162)*seam;
	} else if(skin==1) {
		vec2 tile=fract(st/vec2(1.207,.604));
		vec2 sep=min(tile,1.-tile)*vec2(1.207,.604);
		float d=min(sep.x,sep.y);
		float sw=max(fwidth(d)*.72,.001);
		float seam=smoothstep(.004-sw,.009+sw,d);
		float lip=1.-smoothstep(.0,.054,abs(p.y-1.189));
		float leak=smoothstep(.554,.769,.61*dry.r+.267*grain.g+.123*grain.r);
		ink*=mix(vec3(.386,.577,.576),vec3(.99,.94,.787),smoothstep(1.196,1.21,p.y));
		ink=mix(ink,vec3(.59,.403,.186),lip*.76);
		ink*=.381+.619*seam;
		ink*=1.-leak*vec3(.353,.387,.543);
		float glaze=smoothstep(.002,.026+sw,d);
		height_mm=2.8*glaze+.43*dry.b;
		ink*=1.+.18*(1.-glaze)*seam;
		rough=mix(.83,.298+.222*dry.r,seam)+.11*leak;
	} else if(skin==2) {
		float rib=abs(fract(st.x*.82)-.5);
		ink*=.69+.191*smoothstep(.0,.027,rib);
		height_mm=1.91*smoothstep(.0,.027,rib)+.78*grain.r;
		rough=.816;
	} else if(skin==3 || skin==5) {
		float rust=smoothstep(.529,.729,dry.g*.637+grain.r*.363);
		ink=mix(ink,ink*vec3(1.23,.78,.417),rust);
		rough=.345+.387*rust;
		metal=.32;
	} else if(skin==4) {
		ink*=.63+.37*grain.r;
		em+=ink*mix(.806,.22,aftermath);
		rough=.42;
	}
	// Section finish uses the texels fetched above. No extra sampler,
	// normal texture, screen reads, or contribution to pilot/guide surfaces.
	if (finish_sector>=0 && skin>=0 && (skin<=2 || skin==5)) {
		vec3 oxide=vec3(.70,.79,.74);
		vec3 coating=vec3(.90,.99,.94);
		if (finish_sector==1) {
			oxide=vec3(.76,.83,.88); coating=vec3(.85,.94,1.04);
		} else if (finish_sector==2) {
			oxide=vec3(.95,.77,.55); coating=vec3(1.10,.98,.83);
		} else if (finish_sector==3) {
			oxide=vec3(.63,.80,.88); coating=vec3(.82,1.01,1.08);
		} else if (finish_sector==4) {
			oxide=vec3(.99,.61,.43); coating=vec3(1.09,.86,.71);
		} else if (finish_sector==5) {
			oxide=vec3(.74,.80,.88); coating=vec3(.86,.91,.98);
		}
		float wear=smoothstep(.42,.77,grain.g*.55+dry.r*.45);
		if (skin==1) {
			// Follow the local deck through the raised cooling section;
			// horizontal paint stays part of the wall, never a floor arrow.
			float deck=finish_sector==3 ? 3.30*min(clamp((-p.z-122.5)/15.,0.,1.),clamp((167.5+p.z)/15.,0.,1.)) : 0.;
			float wy=p.y-deck;
			float splash=1.-smoothstep(.41,.92,wy+wear*.39);
			float roll=smoothstep(.95,.99,wy+dry.b*.08)*(1.-smoothstep(1.01,1.072,wy+dry.b*.08));
			ink*=mix(coating,oxide,.49*splash+.46*wear);
			ink*=1.-splash*.22;
			ink=mix(ink,ink*vec3(1.37,1.31,1.21),roll*(.33+.31*wear));
			rough=clamp(rough-.13*roll+.07*splash,.38,.96);
			// Local bounce below utility fixtures. Static, soft-edged and
			// weaker than the real hazard pilots, also in the low tier.
			float near_fixture=1.-smoothstep(.36,2.18,abs(mod(st.x+2.5,5.)-2.5));
			float panel_band=smoothstep(.19,.77,wy)*(1.-smoothstep(1.60,2.92,wy));
			vec3 bounce=vec3(.35,.43,.43);
			if(finish_sector==2) bounce=vec3(.55,.42,.29);
			if(finish_sector==3) bounce=vec3(.31,.51,.50);
			if(finish_sector==4) bounce=vec3(.54,.38,.27);
			float spill=finish_sector>=5?.009:.034;
			em+=bounce*near_fixture*panel_band*spill*(.59+.41*grain.b);
		} else if (skin==5) {
			// Cladding has an oiled lower edge and worn, rolled sheet joints.
			// This is only the existing wall-side batch, never any trap mesh.
			float wrap=abs(fract(st.x*.4)-.5);
			float joint=1.-smoothstep(.010,.029,wrap);
			float collar=1.-smoothstep(.027,.094,abs(p.y-1.88));
			float lampwash=1.-smoothstep(.38,2.28,abs(mod(st.x+2.5,5.)-2.5));
			vec3 strip=finish_sector==2?vec3(.48,.34,.21):vec3(.48,.33,.24);
			ink*=mix(coating,oxide,.24+.55*wear);
			ink*=1.-.36*joint;
			height_mm=1.48*collar-2.43*joint+.67*dry.b;
			em+=strip*lampwash*(.016+.025*collar)*(.63+.37*grain.r);
			rough=clamp(rough-.087*collar+.11*joint,.32,.88);
		} else if (skin==0) {
			ink*=mix(coating,oxide,wear*.43);
			rough=clamp(rough+.038*wear,0.,1.);
		} else {
			ink*=mix(coating,oxide,.31+wear*.34);
		}
	}
	float foot=1.-(1.-smoothstep(.0,.501,p.y))*(1.-an.y)*.49;
	ink*=control*foot*ao;
	ALBEDO=ink*(.47+.34*cool+.127*hot);
	float emergency=step(ink.g*1.44,ink.r);
	EMISSION=(em+pool*ink*.799)*(1.-power_loss*mix(.97,.64,emergency));
	ROUGHNESS=rough;
	METALLIC=metal;
	SPECULAR=.317+.22*coat;
	if ((skin>=0 && skin<=2) || skin==5) {
		// Use screen derivatives of view-space position. Fade the relief
		// on distant and oblique panels before a joint becomes subpixel.
		vec3 dx=dFdx(VERTEX);
		vec3 dy=dFdy(VERTEX);
		vec3 u=cross(dy,NORMAL);
		vec3 v=cross(NORMAL,dx);
		float det=dot(dx,u);
		float weight=1.-smoothstep(.018,.086,max(length(dx),length(dy)));
		vec3 slope=dFdx(height_mm)*u+dFdy(height_mm)*v;
		NORMAL=normalize(max(.0000001,abs(det))*NORMAL-.001*weight*sign(det)*slope);
	}
}
