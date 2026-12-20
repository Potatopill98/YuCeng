shader_type spatial;
uniform float focus=0.;
varying vec3 local;
void vertex(){ local=VERTEX; }
void fragment(){
	vec2 p=local.xz/.091;
	float r=length(p);
	float a=atan(p.y,p.x+.000001);
	float grad=sin(624.*local.x+2.*sin(537.*local.z));
	vec3 brass=pow(COLOR.rgb,vec3(2.2))*(.86+.12*grad);
	ALBEDO=brass*.55;
	ROUGHNESS=.42+.07*grad;
	METALLIC=.73;
	EMISSION=.12*brass;
	if(COLOR.a>.8){
		float ring=.5+.5*sin(51.*r);
		float rays=.5+.5*cos(a*74.+r*7.+sin(a*21.));
		float stop=mix(.11,.35,focus);
		float leaf=fract(10.*a/TAU+r*.92);
		float blades=smoothstep(.0,.09,leaf)*(.42+.58*leaf);
		float plate=1.-smoothstep(stop+.19,stop+.22,r+.021*leaf);
		float pupil=1.-smoothstep(stop-.01,stop+.01,r);
		vec3 light=mix(vec3(2.8,1.6,.48),vec3(2.6,.49,.062),focus);
		float lens=(.64+.23*ring+.38*rays)*(.51+.49*blades);
		lens=mix(lens,blades*.36,plate);
		lens+=.88*exp(-135.*abs(r-stop-.016))+.44*exp(-88.*abs(r-.89));
		lens=mix(lens,.008,pupil);
		lens+=.96*exp(-19.*length(p-vec2(.115,.154)));
		ALBEDO=vec3(0.);
		SPECULAR=0.;
		METALLIC=0.;
		ROUGHNESS=.19;
		EMISSION=light*lens;
	}
}
