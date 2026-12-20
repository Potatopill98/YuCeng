shader_type spatial;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap_anisotropic;
uniform bool floor_tile=false;
varying vec3 wp;
varying vec3 wn;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
	vec2 p=abs(wn.y)>.65?wp.xz:(abs(wn.z)>.65?wp.xy:wp.zy);
	vec4 a=texture(grain,p*.11);
	vec4 b=texture(grain,p*.84);
	vec4 c=texture(grain,p*vec2(.8,.049));
	float h=wp.y;
	vec2 size=floor_tile?vec2(.176):vec2(.245,.157);
	vec2 tile=p/size;
	vec2 edge=(.5-abs(fract(tile)-.5))*size;
	float d=min(edge.x,edge.y)+(b.b-.5)*.0025;
	float pixel=max(.0001,.6*fwidth(d));
	float joint=smoothstep(.001-pixel,.003+pixel,d);
	float seed=fract(sin(dot(floor(tile),vec2(11.43,34.87)))*29436.);
	float grime=smoothstep(.44,.76,.45*a.r+.28*b.g+.27*c.r);
	float pool=smoothstep(.47,.553,.61*a.r+.24*a.g+.15*b.r);
	float band=floor(h/.157);
	vec3 base=vec3(.586,.598,.475);
	if(floor_tile){
		base=vec3(.247,.29,.252);
		float stripe=abs(abs(wp.x)-7.64);
		if(stripe<.16 || abs(wp.z-6.1)<.12) base=vec3(.036,.091,.081);
		if(abs(wp.z+2.5)<3.2&&abs(wp.x)>9.25) base=vec3(.022,.135,.13);
		base*=1.-.41*pool;
	}else{
		if(band<8. || band==9.)base=vec3(.034,.194,.162);
		if(band==8.)base=vec3(.466,.425,.26);
		if(band==0.)base=vec3(.017,.046,.041);
		float rust=smoothstep(.54,.72,.58*c.r+.22*a.g+.2*b.g);
		base=mix(base,base*vec3(.45,.24,.1),rust*.85);
		base*=mix(.45,1.,smoothstep(.0,.51,h));
	}
	base*=.71+.29*seed+.12*b.a;
	base*=1.-.66*grime;
	float bump=.0012*smoothstep(.0,.008,d)+.00026*(b.b-.5);
	vec3 dx=dFdx(VERTEX),dy=dFdy(VERTEX);
	vec3 u=cross(dy,NORMAL),v=cross(NORMAL,dx);
	float t=dot(dx,u);
	NORMAL=normalize(max(abs(t),.00000001)*NORMAL-sign(t)*(u*dFdx(bump)+v*dFdy(bump)));
	ALBEDO=base*mix(.155,1.,joint);
	ROUGHNESS=mix(.8,(floor_tile?.405-.257*pool:.285)+.104*grime,joint);
	SPECULAR=.45;
	if(floor_tile){
		vec3 ray=reflect(normalize(wp-CAMERA_POSITION_WORLD),vec3(0.,1.,0.));
		vec2 hit=p+ray.xz*3.25/max(.05,ray.y)+(b.rg-.5)*.25;
		vec2 q=abs(mod(hit+vec2(3.,5.),6.)-3.);
		float glow=exp(-q.x*q.x*3.1-q.y*q.y*32.)+.075*exp(-q.x*q.x*.69-q.y*q.y*1.7);
		EMISSION=vec3(.6,.88,.77)*glow*(.07+.8*pool)*pow(1.-max(0.,ray.y),3.)*joint;
	}
}
