shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// One opaque pass for cold tiles, worn painted steel, brass and dried ink.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 world;
varying vec3 axis;
varying vec3 local;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=abs(normalize(MODEL_NORMAL_MATRIX*NORMAL));
	local=VERTEX;
}
float line(float d,float r,float aa){return 1.-smoothstep(r,r+aa,abs(d));}
void fragment(){
	vec2 uv=axis.y>.678?world.xz:(axis.x>.674?world.zy:world.xy);
	float aa=.0008+max(fwidth(uv.x),fwidth(uv.y));
	float close=1.-smoothstep(.015,.061,aa);
	vec3 flecks=texture(grain,uv*1.427).rgb;
	vec3 cloud=texture(grain,uv*.218+vec2(.831,.14)).rgb;
	float dirt=.323*flecks.g+.215*flecks.r+.462*cloud.b;
	vec3 q=abs(local);
	float edge=.5-max(min(q.x,q.y),min(max(q.x,q.y),q.z));
	float worn=line(edge,.005,.038)*close;
	float stock=COLOR.a;
	vec3 paint=COLOR.rgb*(.796+.165*flecks.r+.212*cloud.g);
	float metal=.057;
	float rough=.658;
	float spec=.412;
	float bounce=.087;
	vec3 extra=vec3(0.);
	if(stock<.14){
		// Aggregate floor with recessed grout, lamp streaks and soft cached shadows.
		vec2 gap=(.5-abs(fract((uv+vec2(.055,.232))/vec2(.804,.811))-.5))*vec2(.804,.811);
		float seam=min(gap.x,gap.y);
		float wet=texture(grain,uv*vec2(.372,3.252)).g;
		paint*=.749+.224*wet+.309*dirt-.49*line(seam,.003,aa+.002)*close;
		paint+=.041*line(seam-.011,.001,aa+.002)*close;
		float sooty=1.-smoothstep(.01,.811,abs(uv.y-.111));
		sooty+=smoothstep(5.662,6.374,abs(uv.x));
		sooty+=smoothstep(2.489,3.272,abs(uv.x))*(1.-smoothstep(1.964,2.826,abs(uv.y-8.073)));
		paint*=1.-clamp(sooty*.67,.0,.775);
		rough=.332+.265*dirt;
		vec2 proj=uv+(uv-CAMERA_POSITION_WORLD.xz)*(3.21/max(.27,CAMERA_POSITION_WORLD.y));
		float spill=1.-smoothstep(.33,1.82,abs(proj.x));
		float lamp=(1.-smoothstep(.0,.386,abs(proj.y-1.692)))*.621;
		lamp+=1.-smoothstep(.0,.524,min(abs(proj.y-6.51),abs(proj.y-11.635)));
		extra+=vec3(.071,.097,.089)*spill*lamp*wet*wet;
	}else if(stock<.29){
		float runoff=texture(grain,uv*vec2(.782,.088)).g;
		paint*=.547+.216*runoff+.277*dirt+.17*cloud.b;
		if(stock<.20){
			vec2 cell=.5-abs(fract(uv*vec2(3.7,4.32))-.5);
			paint*=1.-.453*line(min(cell.x,cell.y),.003,.008+aa*4.)*close;
			rough=.369+.145*dirt;
		}
		paint*=.65+.35*smoothstep(.0,.71,world.y);
	}else if(stock<.404){
		float scab=texture(grain,uv*vec2(1.64,.257)).g;
		float rust=smoothstep(.643,.811,.51*scab+.464*dirt+.227*worn);
		paint=mix(paint*(.835+.31*dirt+.226*worn),vec3(.437,.253,.164),rust*.741);
		rough=.354+.361*dirt;
		metal=.186;
	}else if(stock<.502){
		paint*=.85+.237*dirt+.186*worn;
		rough=.294+.283*flecks.g;
		spec=.477;
	}else if(stock<.60){
		metal=.414;
		rough=.268+.237*dirt;
		paint*=.883+.24*dirt+.286*worn;
		bounce=.167;
	}else if(stock<.714){
		metal=.105;
		paint*=.887+.204*dirt+.179*worn;
		rough=.247+.212*flecks.b;
		bounce=.222;
	}else if(stock<.9){
		paint*=.843+.24*flecks.r;
		rough=.715;
		bounce=.253;
	}else{
		// The help mark is physical enamel. Both disc states have the same
		// finish; removed colour still leaves the aperture difference.
		bounce=stock>.978?1.19:.574;
		rough=.391;
	}
	vec3 ink=OUTPUT_IS_SRGB?paint:pow(max(vec3(.001),paint),vec3(2.2));
	ALBEDO=ink;
	METALLIC=metal;
	ROUGHNESS=rough;
	SPECULAR=spec;
	EMISSION=ink*bounce+extra;
}
