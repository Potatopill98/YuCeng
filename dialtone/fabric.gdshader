shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float light_cap = 1.0;
varying vec3 world;
varying vec3 surface;
varying vec3 vertex_box;

void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	surface=abs(normalize(MODEL_NORMAL_MATRIX*NORMAL));
	vertex_box=abs(VERTEX);
}
float grid(vec2 q,vec2 cell,float footprint){
	vec2 t=(.5-abs(fract(q/cell)-.5))*cell;
	return 1.-smoothstep(.005,.005+footprint,min(t.x,t.y));
}
void fragment(){
	float f=COLOR.a;
	vec2 uv=surface.y>.72?world.xz:(surface.x>.68?world.zy:world.xy);
	float pixel=.001+max(fwidth(uv.x),fwidth(uv.y));
	float fine=1.-smoothstep(.011,.048,pixel);
	vec3 a=texture(grain,uv*.43).rgb;
	vec3 b=texture(grain,uv*2.15+vec2(.347,.716)).rgb;
	float corner=max(min(vertex_box.x,vertex_box.y),min(max(vertex_box.x,vertex_box.y),vertex_box.z));
	float rim=smoothstep(.468,.497,corner)*fine;
	float grainy=dot(vec3(a.r,b.g,b.b),vec3(.5,.34,.16));
	float bright=.716+.36*grainy+.17*a.g;
	float self_light=.105;
	float metal=.079;
	float scatter=.721;
	vec3 paint=COLOR.rgb;
	if(f<.14){
		float roll=texture(grain,uv*vec2(3.61,.114)).r;
		float grout=grid(uv+vec2(.391,-.156),vec2(.773,.813),pixel);
		float runner=1.-smoothstep(1.318,1.565,abs(abs(uv.x)-3.898));
		runner*=1.-smoothstep(9.03,9.447,abs(uv.y+6.774));
		float edge=smoothstep(.039,.731,abs(abs(uv.x)-1.836));
		bright*=.659+.191*grainy+.298*roll+.072*edge-.246*grout*fine+.148*runner;
		paint=mix(paint,vec3(.296,.353,.305),runner*.82);
		scatter=.537+.176*a.g;
	}else if(f<.24){
		// Punched absorption felt. Fade the pins earlier than the panel cuts.
		vec2 pin=(fract(uv/.083)-.5)*.083;
		float holes=1.-smoothstep(.011,.013+pixel,length(pin));
		float seam=grid(uv+vec2(.041,.013),vec2(.498,.664),pixel);
		float scuff=1.-smoothstep(.155,.621,world.y+.154*a.g);
		bright*=.716+.287*a.r+.213*b.g-.533*fine*holes-.276*seam*fine-.18*scuff;
		scatter=.913;
	}else if(f<.28){
		float streak=texture(grain,uv*vec2(.189,6.411)).g;
		float ring=.5+.5*sin(uv.y*56.241+a.g*7.82+b.r*1.31);
		bright*=.75+.293*streak+.144*ring*fine+.169*rim;
		scatter=.422+.193*b.g;
	}else if(f<.422){
		float wear=smoothstep(.657,.894,grainy+.171*rim);
		paint=mix(paint,vec3(.536,.389,.226),.49*wear);
		bright*=.862+.219*b.g+.196*rim;
		scatter=.474+.231*a.r;
		metal=.146;
	}else if(f<.59){
		metal=.412;
		scatter=.314+.246*b.g;
		bright*=.849+.227*grainy+.168*rim;
		self_light=.165;
	}else if(f<.731){
		bright*=.745+.391*b.r+.127*rim;
		self_light=.187;
		scatter=.604;
	}else if(f<.956){
		bright=.907+.15*b.g;
		self_light=f<.8?.389:.696;
		scatter=.738;
	}else{
		bright=.99;
		self_light=1.201;
		scatter=.478;
	}
	vec3 rgb=paint*bright;
	vec3 albedo=OUTPUT_IS_SRGB?rgb:pow(max(rgb,vec3(.001)),vec3(2.2));
	ALBEDO=albedo;
	METALLIC=metal;
	ROUGHNESS=scatter;
	SPECULAR=.347;
	EMISSION=albedo*min(self_light,1.24*light_cap);
}
