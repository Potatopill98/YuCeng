shader_type spatial;
render_mode diffuse_lambert, specular_disabled;
uniform vec4 dye : source_color;
uniform bool button=false;
varying vec3 fibers;

void vertex(){
	fibers=VERTEX;
}

void fragment(){
	vec3 n=normalize(NORMAL);
	vec3 key=normalize(vec3(-0.45,0.8,0.52));
	float light=0.5+0.5*dot(n,key);
	float edge=pow(1.0-clamp(dot(n,VIEW),0.0,1.0),3.0);
	vec3 p=floor(fibers*225.0);
	float grain=fract(52.982*fract(dot(p,vec3(0.06711,0.005837,0.0617))));
	vec3 shade=mix(vec3(0.36,0.28,0.34),vec3(1.0,0.98,0.93),smoothstep(0.03,0.97,light));
	if(button){
		EMISSION=dye.rgb*shade*0.56+vec3(0.13)*pow(max(dot(n,normalize(vec3(-0.38,0.53,0.79))),0.0),32.0);
	}else{
		EMISSION=dye.rgb*(shade*(0.96+0.087*grain)+0.32*edge)+vec3(0.04,0.022,0.019)*edge;
	}
	ALBEDO=dye.rgb*0.23;
	ROUGHNESS=0.85;
}
void light(){
	DIFFUSE_LIGHT+=clamp(LIGHT_COLOR*ATTENUATION*0.16,vec3(0.),vec3(0.34))*max(dot(NORMAL,LIGHT),0.);
}

