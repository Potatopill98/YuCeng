shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 rim : source_color = vec4(0.041, 0.092, 0.097, 1.);
uniform vec4 field : source_color = vec4(0.127, 0.256, 0.27, 1.);
uniform float phase = 0.0;
uniform bool vestibule=false;
uniform float sweep=0.0;
float hash2(vec2 p){
	return fract(sin(dot(p,vec2(93.193, 251.651)))*41583.211);
}
float mist(vec2 p){
	vec2 j=floor(p);
	vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	return mix(mix(hash2(j),hash2(j+vec2(1.,0.)),f.x),mix(hash2(j+vec2(0.,1.)),hash2(j+vec2(1.,1.)),f.x),f.y);
}
void fragment(){
	vec2 v=UV;
	float edge = min(min(v.x,1.-v.x),min(v.y,1.-v.y));
	float body=mist(v*vec2(12.,8.)+phase)*.4+mist(v*vec2(5.,4.)+phase)*.35;
	float narrow = smoothstep(.95, 1., mist(vec2(311.*v.x,22.*v.y)+phase));
	float frost = 1.-smoothstep(.028,.18,edge);
	vec3 shade=mix(rim.rgb,field.rgb,.26+body*.59+frost*.21);
	shade+=field.rgb*(narrow*.52+frost*mist(v*vec2(87.,73.))*.24);
	if(vestibule){
		vec2 head=(v-vec2(1.18-sweep*1.36,.38))*vec2(1.,1.13);
		vec2 coat=(v-vec2(1.115-sweep*1.36,.82))*vec2(.87,.55);
		float presence=max(1.-smoothstep(.064,.128,length(head)),1.-smoothstep(.149,.237,length(coat)));
		shade*=1.-.88*presence;
	}
	ALBEDO=shade;
}
