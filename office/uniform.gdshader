shader_type spatial;
render_mode cull_disabled;

// COLOR.a identifies shell / socket / glint / throat / teeth / brass / skin / hair.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float jaw = 0.;
uniform float reach = 0.;
uniform float drag = 0.;
varying vec3 rest;

void vertex() {
	rest=VERTEX;
	float kind=round(COLOR.a*10.);
	if (kind==4. || kind==5.) {
		float hinge=smoothstep(.035,.326,-rest.y);
		VERTEX.y+=jaw*hinge;
		VERTEX.z+=jaw*.26*hinge;
		VERTEX.x+=jaw*.18*hinge;
	}
	if (kind==7. || (kind==6. && rest.y>.11 && rest.y<.3)) {
		float curl=smoothstep(.055,.2,rest.y)*reach;
		VERTEX.z+=curl*.052;
		VERTEX.y-=curl*.046;
		VERTEX.x*=1.+curl*.34;
	}
	if (kind==8.) {
		float ends=smoothstep(.03,.54,-rest.y);
		VERTEX.x+=ends*drag;
		VERTEX.z+=ends*abs(drag)*.8;
	}
}
void fragment() {
	float kind=round(COLOR.a*10.);
	vec3 n=normalize(NORMAL);
	vec2 p=rest.xy+rest.z*vec2(.24,.39);
	float pits=texture(grain,p*5.1).g;
	float pores=texture(grain,p*23.).r;
	float drip=texture(grain,p*vec2(21.,1.12)).g;
	float key=max(0.,dot(n,normalize(vec3(-.38,.42,.81))));
	float rim=pow(max(0.,1.-abs(dot(VIEW,n))),3.);
	vec3 base=pow(COLOR.rgb,vec3(2.2))*(.45+.54*pits+.51*pores);
	float bounce=.09+.21*key;
	ROUGHNESS=.55;
	if (kind==1.) {
		float streak=smoothstep(.35,.67,drip)*(1.-smoothstep(-.031,.079,rest.y));
		base*=1.-.65*streak;
		bounce=.21+.52*key;
		ROUGHNESS=.26+.42*pores;
	} else if (kind==2. || kind==4.) {
		ROUGHNESS=.19+.12*pits;
		bounce=.12+.34*key;
	} else if (kind==3.) {
		bounce=1.95;
	} else if (kind==5.) {
		ROUGHNESS=.23;
		bounce=.24+.46*key;
	} else if (kind==6.) {
		METALLIC=.69;
		ROUGHNESS=.27+.33*pits;
	} else if (kind==7.) {
		base*=.57+.65*drip;
		ROUGHNESS=.45;
	} else if (kind==8.) {
		ROUGHNESS=.28+.09*drip;
		base*=.6+drip;
	}
	// Keep the wet fibers and deep throat readable next to a point light.
	if (kind==8.) {
		SPECULAR=.014;
		ALBEDO=base*.014;
		bounce=.42+key*.52;
	} else if (kind==4.) {
		float wet=smoothstep(.015,.15,base.r);
		ALBEDO=base*.32;
		SPECULAR=wet*.12;
		ROUGHNESS=.59;
	} else if (kind==5. || kind==2.) {
		SPECULAR=.16;
		ALBEDO=base*.33;
	} else {
		ALBEDO=base*.61;
	}
	EMISSION=base*bounce+vec3(.79,.51,.35)*rim*(kind==8.?.011:.037)*key;
}
