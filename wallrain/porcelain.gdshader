shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D grain: repeat_enable, filter_linear_mipmap;
uniform float clock;
varying vec3 p;
varying vec3 axis;
float rect(vec2 v,vec2 halfsize,float blur){
	vec2 d=max(abs(v)-halfsize,vec2(0.));
	return 1.-smoothstep(0.,blur,length(d));
}
float seed(vec2 k){
	vec3 w=fract(vec3(k.xyx)*vec3(.1141,.1031,.0973));
	w+=dot(w,w.yzx+33.33);
	return fract((w.x+w.y)*w.z);
}
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=abs(normalize(MODEL_NORMAL_MATRIX*NORMAL));
}
void fragment(){
	vec2 uv=axis.y>.6?p.xz:(axis.x>.63?p.zy:p.xy);
	vec2 pixel=fwidth(uv);
	float derivative=max(pixel.x,pixel.y);
	vec4 stain=texture(grain,uv*vec2(.138,.174));
	vec4 grit=texture(grain,uv*.737);
	float grainline=.72+.32*grit.g+.16*stain.b;
	vec3 c=COLOR.rgb*grainline;
	float kind=COLOR.a;
	float metal=.05;
	float rough=.67;
	float spill=.048;
	vec3 pool=vec3(.0);
	float fine=1.-smoothstep(.013,.064,derivative);
	if(kind<.3){
		bool horizontal=kind<.17;
		vec2 period=horizontal?vec2(.386,.386):vec2(.198,.128);
		vec2 at=uv/period;
		vec2 cell=floor(at);
		vec2 edge=(.5-abs(fract(at)-.5))*period;
		float seam=(1.-smoothstep(.0004,.0053+derivative*.83,min(edge.x,edge.y)))*fine;
		float scuff=seed(cell);
		float damp=smoothstep(.424,.682,stain.g*.67+grit.b*.33);
		
		float occl=0.;
		if(!horizontal){
			float tide=1.-smoothstep(.0,.79,p.y+.385*(stain.b-.5));
			float rust=smoothstep(.63,.777,stain.g*.41+grit.b*.59);
			float chipped=smoothstep(.873,.961,scuff)*smoothstep(.55,.75,grit.g);
			c*=1.-.13*scuff-.133*damp-.382*seam-.201*chipped;
			c=mix(c,c*vec3(.64,.46,.21),tide*.51+rust*.346+chipped*.58);
			rough=.246+.341*seam+.24*rust;
			occl=(1.-smoothstep(.0,.56,p.y))*.33+smoothstep(2.97,3.9,p.y)*.51;
			float band=smoothstep(.23,.338,p.y)*(1.-smoothstep(.338,.362,p.y));
			c*=1.-.131*band*damp;
		}else{
			bool submerged=kind<.044;
			bool grit_mat=kind>.118;
			float matte=grit_mat?.341:.722;
			float wet=submerged?1.:smoothstep(.401,.635,stain.g*.641+grit.b*.359)*matte;
			c*=1.-.08*scuff-(submerged?.094:.34)*seam-.162*wet;
			rough=mix(grit_mat?.78:.56,.163,wet)+seam*.25;
			metal=.084+.131*wet;
			// Dirt darkens the wall base and the two real crank pedestals.
			if(p.z> -29.88)occl+=.57*(1.-smoothstep(.0,.866,4.2-abs(p.x)));
			occl+=.41*(1.-smoothstep(.0,.72,p.z+33.6));
			occl+=.58*rect(vec2(abs(p.x)-2.942,p.z-3.42),vec2(.37,.158),.507);
			occl+=.5*rect(vec2(p.x-2.882,p.z+15.52),vec2(.37,.158),.49);
			occl+=.294*rect(vec2(p.x+3.71,p.z-5.162),vec2(.292,.829),.41);
			occl+=.51*rect(vec2(p.x-2.386,p.z+32.973),vec2(.479,.396),.43);
			if(p.z> -11.69 && p.z<.03)occl+=.67*(1.-smoothstep(.103,.881,abs(p.x)));
			if(p.z> -27.6 && p.z< -19.)occl+=.39*smoothstep(1.766,2.55,abs(p.x));
			// Analytic reflections of the warm and cold ceiling strips, rippled
			// by the existing grain. No captured frame, ray trace or mirror camera.
			vec3 ray=reflect(normalize(p-CAMERA_POSITION_WORLD),vec3(0.,1.,0.));
			vec2 footprint=p.xz+ray.xz*2.951/max(ray.y,.085);
			footprint+=(grit.bg-.5)*vec2(.49,.89)+(stain.rg-.5)*.136;
			float warm=rect(footprint-vec2(-1.82,8.17),vec2(.706,.077),.545);
			float cool=rect(footprint-vec2(2.044,8.355),vec2(.82,.071),.492);
			warm+=rect(footprint-vec2(.178,-30.79),vec2(1.07,.079),.631);
			warm+=rect(footprint-vec2(1.237,-16.82),vec2(.579,.089),.592);
			cool+=rect(footprint-vec2(0.,3.792),vec2(1.161,.086),.711);
			cool+=rect(footprint-vec2(1.917,-12.354),vec2(.862,.069),.537);
			cool+=rect(vec2(footprint.x+1.39,mod(footprint.y+24.899,3.7)-1.85),vec2(.72,.061),.581)*step(-28.,footprint.y)*step(footprint.y,-17.);
			pool+=(vec3(.81,.47,.17)*warm+vec3(.28,.59,.681)*cool)*wet*(.28+.43*grit.g);
			if(submerged){
				vec2 uv_ring=uv*2.06;
				float freq=seed(floor(uv_ring));
				float t=fract(clock*(.574+1.728*freq)+freq*12.);
				float dist=length(fract(uv_ring)-.5+(vec2(freq,fract(freq*5.371))-.5)*.266);
				float rim=1.-smoothstep(.0,.0252+derivative,abs(dist-.379*t));
				float r=rim*(1.-smoothstep(.211,.966,t))*fine;
				pool+=r*vec3(.116,.166,.183)+vec3(.024,.055,.061)*damp;
				rough+=r*.14;
			}
		}
		c*=1.-min(occl,.74);
	}else if(kind<.445){
		c*=.75+.253*stain.g+.12*grit.r;
		rough=.831;
		if(p.y>3.52)c*=.588+.271*(1.-smoothstep(2.041,4.2,abs(p.x)));
	}else if(kind<.571){
		float rusty=smoothstep(.54,.803,stain.r*.42+grit.g*.58);
		c*=mix(vec3(1.),vec3(.872,.514,.233),rusty);
		metal=.51-.31*rusty;
		rough=.246+rusty*.393;
	}else if(kind<.713){
		c*=.911+.072*cos(uv.x*89.3)*fine+.072*grit.g;
		rough=.546+.172*grit.r;
		spill=.118;
	}else{
		float wear=smoothstep(.591,.771,grit.g*.51+stain.b*.49);
		c*=mix(vec3(1.),vec3(.834,.603,.488),wear*.559);
		metal=.151;
		rough=.529+wear*.236;
	}
	vec3 paint=OUTPUT_IS_SRGB?c:pow(max(c,vec3(.0001)),vec3(2.2));
	ALBEDO=paint;
	ROUGHNESS=clamp(rough,.078,1.);
	METALLIC=metal;
	EMISSION=paint*spill+pool;
}
