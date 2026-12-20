shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 xyz;
varying vec3 normals;
varying vec3 object_local;
varying vec3 metres;
float joint(vec2 p, vec2 pitch, float size, float pixel) {
	vec2 u = (0.5 - abs(fract(p/pitch)-0.5))*pitch;
	return 1.0-smoothstep(size,size+pixel,min(u.x,u.y));
}
void vertex(){
	xyz=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	normals=abs(normalize(MODEL_NORMAL_MATRIX*NORMAL));
	object_local=VERTEX;
	metres=VERTEX*vec3(length(MODEL_MATRIX[0].xyz),length(MODEL_MATRIX[1].xyz),length(MODEL_MATRIX[2].xyz));
}
void fragment(){
	float flag=COLOR.a;
	vec2 q=normals.y>0.7?xyz.xz:(normals.x>0.68?xyz.zy:xyz.xy);
	if(flag>0.238&&flag<0.28){q=normals.y>0.7?metres.xz:metres.zy;}
	float pixel=0.001+max(fwidth(q.x),fwidth(q.y));
	float sharp=1.0-smoothstep(0.016,0.078,pixel);
	vec3 a=texture(grain,q*0.437).rgb;
	vec3 b=texture(grain,q*2.021+vec2(0.318,0.243)).rgb;
	float worn=dot(vec3(a.g,b.r,b.b),vec3(0.59,0.34,0.07));
	vec3 edge=abs(object_local);
	float corner=max(min(edge.x,edge.y),min(max(edge.x,edge.y),edge.z));
	float polished=sharp*smoothstep(0.467,0.499,corner);
	vec3 rgb=COLOR.rgb*(0.77+0.331*worn+0.142*b.g);
	float glow=0.101;
	float roughness=0.693;
	float metal=0.055;
	float ambient=1.0;
	if(flag<0.137){
		float bar=joint(q+vec2(0.171,-0.229),vec2(1.126,0.684),0.006,pixel);
		float scratch=texture(grain,q*vec2(1.947,0.146)).g;
		float heel=0.5+0.5*cos(1.731*q.x-2.62*scratch);
		ambient=1.0-0.42*bar*sharp-0.1*heel;
		ambient*=0.79+0.308*scratch+0.181*a.r;
		roughness=0.514+0.263*a.r-0.21*heel;
		// The nearest strip windows leave a broken band on polished paving.
		float lightwell=smoothstep(4.7,6.3,abs(q.x))*(1.0-smoothstep(8.759,9.643,abs(q.x)));
		ambient+=0.133*lightwell*smoothstep(0.15,0.77,fract((q.y+q.x*0.283)/4.298));
		ambient*=0.89+0.11*smoothstep(0.0,0.58,abs(abs(q.x)-6.12));
	}else if(flag<0.238){
		float line=joint(q+vec2(0.29,0.15),vec2(1.358,0.723),0.006,pixel+0.001);
		float drip=texture(grain,q*vec2(2.084,0.081)).r;
		vec2 hole=(fract((q+vec2(0.121,0.217))/vec2(0.679,0.723))-0.5)*vec2(0.679,0.723);
		float pin=1.0-smoothstep(0.011,0.018+pixel,length(hole));
		float salt=1.0-smoothstep(-0.11,0.289,xyz.y+a.g*0.097);
		float leak=1.0-smoothstep(0.17,0.451,drip+0.186*b.g);
		ambient=0.68+0.483*worn-0.23*line*sharp-0.316*pin*sharp-0.15*leak-0.082*salt;
		ambient*=0.511+0.489*smoothstep(-5.91,-0.278,xyz.y);
		roughness=0.8+0.181*b.r;
	}else if(flag<0.28){
		float chequer=joint(q,vec2(0.435,0.668),0.005,pixel);
		ambient=0.631+0.273*a.r+0.34*b.r-0.297*sharp*chequer;
		metal=0.21;
		roughness=0.421+0.248*b.r;
	}else if(flag<0.411){
		float rust=smoothstep(0.61,0.829,worn+0.104*b.g+0.116*polished);
		rgb=mix(rgb,vec3(0.387,0.211,0.123),rust*0.667);
		ambient=0.827+0.244*b.g+0.096*polished;
		roughness=0.479+0.254*a.r;
		metal=0.179;
	}else if(flag<0.624){
		ambient=0.85+0.242*worn+0.151*polished;
		metal=0.417;
		roughness=0.364+0.196*a.r;
		glow=0.133;
	}else if(flag<0.788){
		ambient=0.787+0.339*worn;
		roughness=0.51+0.206*b.r;
		glow=0.239;
	}else if(flag<0.83){
		ambient=0.881+0.2*b.g;
		glow=0.438+0.239*worn;
		roughness=0.326;
	}else if(flag<0.96){
		ambient=0.87+0.178*b.r;
		glow=flag>0.9?0.632:0.343;
		roughness=0.702;
	}else{
		glow=1.28;
		roughness=0.415;
	}
	rgb*=ambient;
	vec3 linear_albedo=OUTPUT_IS_SRGB?rgb:pow(max(rgb,vec3(0.001)),vec3(2.2));
	ALBEDO=linear_albedo;
	METALLIC=metal;
	ROUGHNESS=roughness;
	SPECULAR=0.351;
	EMISSION=glow*linear_albedo;
}
