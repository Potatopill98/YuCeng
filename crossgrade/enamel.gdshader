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
	vec2 uv=surface.y>.72?world.xz:(surface.x>.68?world.yz:world.xy);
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
		// Wet utility paving, expansion cuts and parallel abrasive marks.
		float scuff=texture(grain,uv*vec2(2.84,.138)).g;
		float edge=grid(uv+vec2(.154,-.11),vec2(.664,.497),pixel);
		float grit=smoothstep(.425,.746,b.b);
		bright*=.71+.242*grainy+.242*scuff+.126*grit-.327*edge*fine;
		float water=smoothstep(.566,.724,(a.r+.39*b.g)*.749);
		scatter=.73-.374*water;
		self_light=.128;
	}else if(f<.165){
		// Shuttered concrete; seams survive at longer distances.
		float streak=texture(grain,uv*vec2(1.914,.063)).r;
		float seam=grid(uv+vec2(.201,.052),vec2(1.227,2.311),pixel);
		bright*=.691+.27*streak+.314*b.r-.39*fine*seam;
		scatter=.871;
	}else if(f<.24){
		// Staggered subway tile, mortar, damp patches at chipped edges.
		vec2 q=vec2(uv.x+floor(uv.y/.197)*.201,uv.y);
		float seam=grid(q,vec2(.402,.197),pixel);
		float drip=texture(grain,uv*vec2(2.523,.171)).g;
		float rust=smoothstep(.395,.692,drip*.53+b.r*.19+a.b*.397);
		paint=mix(paint,vec3(.386,.258,.169),rust*.379);
		bright*=.835+.244*a.r+.167*b.b-.42*seam*fine;
		scatter=.433+.269*drip;
	}else if(f<.28){
		float stain=texture(grain,uv*vec2(.117,4.912)).r;
		bright*=.725+.394*stain+.139*b.g;
		scatter=.616;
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
