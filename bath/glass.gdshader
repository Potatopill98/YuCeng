shader_type spatial;
render_mode unshaded, fog_disabled, cull_back;
uniform sampler2D reflection : filter_linear,repeat_disable;
uniform sampler2D grain : filter_linear_mipmap,repeat_enable;
uniform vec3 eye;
uniform vec2 extent;
uniform float wipe=0.;
uniform float time=0.;
uniform float clue=0.;
uniform int sign_id=0;
uniform bool live=false;
uniform bool west=false;
uniform float frost=0.;
varying vec3 wp;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float line(vec2 p,vec2 a,vec2 b){
	vec2 d=b-a;
	return length(p-a-d*clamp(dot(p-a,d)/dot(d,d),0.,1.));
}
uniform bool cotton=false;
void fragment(){
	vec2 uv=UV;
	vec2 p=vec2(uv.x*2.75,uv.y);
	vec4 f=texture(grain,p*.4);
	vec4 m=texture(grain,p*2.9);
	vec4 trail=texture(grain,p*vec2(5.7,.29)+vec2(0.,-.018*time));
	vec3 dir=wp-eye;
	vec2 pos=vec2(.5)-dir.xy/(max(.01,dir.z)*extent);
	float edge=min(min(uv.x,1.-uv.x)*2.75,min(uv.y,1.-uv.y));
	float grime=smoothstep(.31,.61,m.g*.32+f.r*.42+trail.r*.26-.94*edge);
	float drops=smoothstep(.59,.68,m.b*.55+trail.g*.45);
	float distance_to_wipe=2.;
	for(int i=0;i<5;i++){
		float n=float(i);
		vec2 start=vec2(.64+.082*n,.72-.11*n);
		vec2 end=vec2(1.98+.029*n,.54-.11*n);
		if(i%2==1){vec2 swap=start;start=end;end=swap;}
		float part=clamp(wipe*2.84-n,0.,1.);
		if(part>.0) distance_to_wipe=min(distance_to_wipe,line(p,start,mix(start,end,max(.001,part))));
	}
	float clear=(1.-smoothstep(.102,.225,distance_to_wipe+(f.g-.5)*.109+(m.r-.5)*.049))*smoothstep(0.,.38,wipe);
	float film=clamp(.94-.83*clear+.12*f.r+.12*grime,0.,1.);
	vec3 reflected=vec3(.016,.035,.033);
	if(live){
		vec2 shift=(m.rg-.5)*.003*film;
		reflected=texture(reflection,clamp(pos+shift,.002,.998)).rgb;
		if(cotton) reflected=pow(reflected,vec3(1.32))*.91;
	}
	float halo=exp(-pow(abs(uv.x-.5)*3.8,2.)-uv.y*6.);
	vec3 fog=vec3(.48,.636,.59)*(.16+.28*f.g+.062*m.g+.11*trail.r+.43*halo);
	fog*=live?1.:.31;
	vec3 rgb=mix(reflected*vec3(.86,1.,.94),fog,film*(live?.85:1.));
	rgb+=drops*vec3(.11,.15,.15)*(.19+.81*film);
	rgb=mix(rgb,vec3(.095,.064,.033),grime*.7);
	rgb*=.33+.67*smoothstep(-.016,.052,edge);
	// A mark in the condensation stays readable when a teammate obscures the door.
	vec2 q=p-vec2(west?1.757:.998,.452);
	float stroke=abs(length(q)-.105);
	if(sign_id==1)stroke=min(min(line(q,vec2(0.,-.121),vec2(-.125,.095)),line(q,vec2(0.,-.121),vec2(.125,.095))),line(q,vec2(-.125,.095),vec2(.125,.095)));
	if(sign_id==2)stroke=min(line(q,vec2(-.092),vec2(.092)),line(q,vec2(-.092,.092),vec2(.092,-.092)));
	stroke+=(m.b-.5)*.009;
	rgb+=clue*vec3(1.,.425,.157)*((1.-smoothstep(.009,.018,stroke))+.28*exp(-stroke*24.));
	rgb=mix(rgb,fog,frost);
	ALBEDO=rgb;
}
