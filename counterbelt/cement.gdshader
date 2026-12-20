shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 local;
varying vec3 world;
varying vec3 axis;
float rim(float d,float w,float blur){return 1.-smoothstep(w,w+blur,abs(d));}
float tile(vec2 uv,vec2 size,float w,float b){vec2 u=(.5-abs(fract(uv/size)-.5))*size;return rim(min(u.x,u.y),w,b);}
void vertex(){
	local=VERTEX;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=abs(normalize(MODEL_NORMAL_MATRIX*NORMAL));
}
void fragment(){
	vec2 uv=axis.y>.71?world.xz:(axis.x>.69?world.zy:world.xy);
	float aa=.0007+max(fwidth(uv.x),fwidth(uv.y));
	float nearish=1.-smoothstep(.013,.052,aa);
	vec3 bits=texture(grain,uv*1.121).rgb;
	vec3 stain=texture(grain,uv*.271+vec2(.137,.351)).rgb;
	float crust=bits.g*.42+stain.r*.58;
	vec3 q=abs(local);
	float corner=.5-max(min(q.x,q.y),min(max(q.x,q.y),q.z));
	float contact=rim(corner,.001,.031)*nearish;
	float type=COLOR.a;
	vec3 c=COLOR.rgb*(.72+.258*stain.g+.239*bits.r);
	float rough=.642;
	float metal=.081;
	float spec=.365;
	float bounce=.133;
	vec3 glow=vec3(.0);
	if(type<.141){
		float seam=tile(uv+vec2(.211,.679),vec2(.849,1.118),.009,aa+.002);
		float smudge=texture(grain,uv*vec2(.48,.13)).g;
		float cold=texture(grain,uv*vec2(.254,1.84)).r;
		float footprint=1.-smoothstep(.31,.879,abs(abs(uv.x)-4.091));
		c*=.602+.318*crust+.276*smudge-.557*seam*nearish;
		c+=vec3(.098,.081,.061)*footprint*cold*.576;
		rough=.412+.336*crust-.36*footprint*smudge;
		vec2 ray=uv+(uv-CAMERA_POSITION_WORLD.xz)*(3.85/max(.35,CAMERA_POSITION_WORLD.y));
		float glowline=1.-smoothstep(.21,.912,abs(abs(ray.x)-4.088));
		float glowrow=1.-smoothstep(.003,.871,abs(.5-fract((ray.y-1.154)/4.817))*4.817);
		glow+=vec3(.082,.12,.149)*glowline*glowrow*smudge*smudge;
		float wet=smoothstep(4.582,5.447,abs(uv.x));
		c*=1.-.519*wet;
	}else if(type<.258){
		float tide=texture(grain,uv*vec2(2.12,.33)).g;
		float water=1.-smoothstep(.3,.595,world.y+.083*stain.g);
		if(type<.198)c*=1.-.62*tile(uv+vec2(.111,.116),vec2(.485,.218),.006,aa+.003)*nearish;
		c*=.568+.347*tide+.261*stain.g-.109*water;
		rough=.548+.258*tide;
	}else if(type<.389){
		float rust=texture(grain,uv*vec2(1.38,.428)).g;
		float blister=smoothstep(.589,.774,.593*rust+.402*crust+.192*contact);
		c=mix(c*(.842+.281*crust+.121*contact),vec3(.381,.229,.159),.672*blister);
		metal=.184;rough=.43+.334*bits.g;
	}else if(type<.489){
		c*=.785+.252*bits.g+.216*contact;
		metal=.218;rough=.3+.223*crust;
	}else if(type<.621){
		metal=.434;rough=.285+.229*crust;
		c*=.86+.177*bits.g+.14*contact;
		bounce=.187;
	}else if(type<.715){
		c*=.892+.197*crust-.13*contact;
		rough=.589+.122*bits.g;
	}else if(type<.89){
		rough=.736;
		c*=.82+.237*bits.g;
		bounce=.216;
	}else{
		bounce=type>.98?1.083:.427;rough=.448;
	}
	vec3 ink=OUTPUT_IS_SRGB?c:pow(max(vec3(.001),c),vec3(2.2));
	ALBEDO=ink;ROUGHNESS=rough;METALLIC=metal;SPECULAR=spec;
	EMISSION=ink*bounce+glow;
}
