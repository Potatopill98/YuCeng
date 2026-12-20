shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
uniform vec2 cart = vec2(0.);
uniform vec2 gate = vec2(0.);
uniform vec2 ring = vec2(0.);
varying vec3 p;
varying vec3 ax;
varying vec3 local;

float hash(vec2 p0) {
	vec3 h=fract(p0.xyx*vec3(.127,.117,.106));
	h+=dot(h,h.yzx+32.42);
	return fract(h.x*h.y+h.z);
}
float box_fade(vec2 distance0,vec2 dims,float decay){
	return 1.-smoothstep(0.,decay,length(max(vec2(0.),abs(distance0)-dims)));
}
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	ax=abs(normalize(MODEL_NORMAL_MATRIX*NORMAL));
	local=VERTEX;
}
void fragment(){
	float key=COLOR.a;
	vec2 q=ax.y>.61?p.xz:(ax.x>.61?p.zy:p.xy);
	vec2 pix=fwidth(q);
	float aa=max(pix.x,pix.y);
	float near=1.-smoothstep(.009,.056,aa);
	vec4 a=texture(grain,q*.51);
	vec4 b=texture(grain,q*vec2(.153,.167));
	vec3 c=COLOR.rgb*(.695+.412*a.g+.192*b.b);
	vec3 glow=vec3(0.);
	float rough=.676;
	float metal=.023;
	float spec=.416;
	float soft=.084;
	float wear=(b.r+a.g)*.5;
	float edge=1.-smoothstep(.0,.045,.5-min(max(abs(local.x),abs(local.z)),abs(local.y)));
	if(key<.18){
		// Tile grout, worn speckled terrazzo, cart and rack contact. The dim
		// lacquer stripe under the fittings is NOT a costly mirrored camera.
		vec2 tile=q*vec2(1.284,1.257);
		vec2 st=.5-abs(fract(tile)-.5);
		float seam=1.-smoothstep(.002,.006+aa*.51,min(st.x,st.y));
		float flakes=smoothstep(.622,.731,a.r);
		float shade=.62*smoothstep(1.843,2.534,abs(p.x));
		shade+=.47*box_fade(p.xz-cart,vec2(.267,.341),.41);
		shade+=.37*box_fade(abs(p.xz-cart)-vec2(.327,.429),vec2(.036,.055),.126);
		float rail=1.-smoothstep(.01,.059+aa,abs(abs(p.x-cart.x)-.327));
		c*=.76+.25*hash(floor(tile))+.163*wear+(.12*flakes-.48*seam)*near;
		c*=1.-clamp(shade,.0,.839);
		c*=1.-rail*.071;
		rough=.423+.271*a.r;
		vec2 ray=p.xz-CAMERA_POSITION_WORLD.xz;
		vec2 hot=p.xz+ray*(3.16/max(.21,CAMERA_POSITION_WORLD.y));
		float z=abs(fract((hot.y-3.997)/3.618+.5)-.5)*3.618;
		float pool=box_fade(vec2(hot.x,z),vec2(.913,.064),.199+.374*wear+aa);
		float spill=1.-smoothstep(.0,.91,abs(abs(hot.x)-2.474));
		glow+=vec3(.14,.21,.249)*(pool*.45+spill*.142)*(.231+a.g)*near;
		glow+=vec3(.291,.082,.014)*(ring.x*box_fade(p.xz+vec2(.0,10.1),vec2(1.96,.145),.97)+ring.y*box_fade(p.xz+vec2(.0,21.8),vec2(1.96,.145),.97));
	}else if(key<.254){
		float ridges=.5+.5*sin(p.z*657.);
		c*=.793+.23*wear+.12*ridges*near;
		rough=.911;
		if(p.y<.018)c*=1.-.39*box_fade(p.xz-cart,vec2(.273,.37),.361);
	}else if(key<.31){
		c*=.76+.224*wear+.13*near*sin(q.x*317.)*sin(q.y*381.);
		rough=.895;
	}else if(key<.387){
		// Cold doors: layered condensation, soft shelf silhouettes and dull ribs.
		float run=texture(grain,q*vec2(3.52,.271)).r;
		float frost=smoothstep(.361,.741,b.g*.398+a.r*.452+run*.167);
		float scratch=smoothstep(.592,.728,run);
		c=mix(c,vec3(.451,.622,.698),frost*.31+scratch*.077);
		float shelf=1.-smoothstep(.0,.019+aa,abs(fract((q.y-.665)/.434+.5)-.5));
		glow+=vec3(.063,.134,.182)*(.078+.262*frost+.133*shelf);
		rough=.241+.466*frost;
		metal=.153;
	}else if(key<.48){
		c*=.89+.14*wear+.089*edge;
		c=mix(c,vec3(.233,.129,.086),smoothstep(.65,.83,wear)*.53);
		rough=.443+.21*a.g;
		metal=.291;
	}else if(key<.592){
		float grain_line=texture(grain,q*vec2(1.373,5.35)).g;
		c*=.79+.29*grain_line+.162*wear;
		rough=.243+.311*a.b;
		metal=.521;
		soft=.122;
	}else if(key<.685){
		c*=.79+.464*wear;
		rough=.905;
	}else if(key<.848){
		c*=.822+.209*wear+.164*edge;
		metal=.037;
		rough=.447+.21*b.g;
	}else if(key<.916){
		soft=.331;
		metal=.221;
		rough=.42;
	}else if(key<.95){
		float open=key<.936?gate.x:gate.y;
		float jam=key<.936?ring.x:ring.y;
		glow+=mix(vec3(.414,.239,.096),vec3(.255,.69,.517),max(open,0.));
		glow+=vec3(.83,.077,.013)*jam;
	}else if(key<.969){
		glow+=vec3(.34,.158,.046);
	}else{
		glow+=vec3(.169,.351,.452);
	}
	vec3 ink=OUTPUT_IS_SRGB?c:pow(max(vec3(.001),c),vec3(2.2));
	ALBEDO=ink;
	ROUGHNESS=rough;
	SPECULAR=spec;
	METALLIC=metal;
	EMISSION=glow+ink*soft;
}