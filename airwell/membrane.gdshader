shader_type spatial;
render_mode cull_disabled;
uniform bool limb=false;
varying vec3 local;
float hash(vec3 p){
	p=fract(p*.1031);
	p+=dot(p,p.zyx+33.33);
	return fract((p.x+p.y)*p.z);
}
float cell(vec3 p){
	vec3 i=floor(p),f=fract(p);
	f=f*f*(3.-2.*f);
	return mix(mix(mix(hash(i),hash(i+vec3(1,0,0)),f.x),mix(hash(i+vec3(0,1,0)),hash(i+vec3(1,1,0)),f.x),f.y),
	mix(mix(hash(i+vec3(0,0,1)),hash(i+vec3(1,0,1)),f.x),mix(hash(i+vec3(0,1,1)),hash(i+1.),f.x),f.y),f.z);
}
void vertex(){local=limb?VERTEX*.54:VERTEX;}
void fragment(){
	vec3 p=local;
	float rot=cell(p*16.);
	float grain=cell(81.*p);
	float capillary=abs(cell(25.*p+rot*.9+grain*.18)-.51);
	vec3 tissue=mix(vec3(.053,.056,.036),vec3(.39,.34,.246),rot*.68+grain*.32);
	float sockets=length((vec2(abs(p.x)-.14,p.y-.104))*vec2(1.,.87));
	float bruise=1.-smoothstep(.068,.168,sockets);
	float lip=1.-smoothstep(.025,.077,abs(p.y+.20)-.057);
	tissue=mix(tissue,vec3(.073,.013,.022),clamp(.74*lip+.92*bruise,0.,1.)*smoothstep(.11,.29,-p.z));
	tissue=mix(tissue,vec3(.085,.021,.024),.59*(1.-smoothstep(.0,.05,capillary)));
	float weep=smoothstep(.0,.89,cos(p.x*163.+rot*5.))*smoothstep(.08,.14,abs(p.x))*(1.-smoothstep(.12,.26,abs(p.y)));
	tissue*=1.-weep*.66;
	tissue*=.77+.23*smoothstep(.0,.12,capillary);
	if(limb){
		tissue=mix(vec3(.033,.036,.023),vec3(.24,.215,.166),rot*.69+grain*.31);
		tissue*=.31+.69*smoothstep(.0,.06,capillary);
	}
	ALBEDO=tissue;
	EMISSION=tissue*.116;
	ROUGHNESS=.19+.22*grain;
	SPECULAR=.83;
}
