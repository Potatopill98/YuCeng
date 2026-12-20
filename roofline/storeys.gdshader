shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain: repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying vec3 ax;
varying vec3 nrm;
varying float seed;
float h(vec2 q){
	vec3 v=fract(q.xyx*vec3(.119,.248,.191));
	v+=dot(v,v.yzx+41.3);
	return fract((v.x+v.y)*v.z);
}
float verge(vec2 v,vec2 half_extents,float fade) {
	return 1.-smoothstep(.0,fade,length(max(abs(v)-half_extents,vec2(0.))));
}
vec3 panes(vec2 q,vec2 blur,vec3 tint){
	// One body per mass, no window meshes or live rooms behind the glass.
	vec2 bay=(q+vec2(seed*7.1,.214+seed*.188))/vec2(2.774,3.018);
	vec2 cell=floor(bay);
	vec2 uv=fract(bay)-.5;
	float wide=max(.004,min(.16,max(blur.x,blur.y)*.361));
	float blind=h(cell+seed);
	float glow=h(cell.yx+vec2(34.18,seed*77.92));
	float frame=verge(uv,vec2(.343,.311),wide);
	float pane=verge(uv,vec2(.311,.279),wide);
	float headrail=verge(uv+vec2(.0,.337),vec2(.372,.014),wide);
	float spindle=smoothstep(.009,.011+wide,min(abs(uv.x+.079),abs(uv.y-.141)));
	float centre=smoothstep(-.42,.165,uv.y);
	float shade=1.-.76*smoothstep(.281,.308+wide,uv.y)-.414*smoothstep(.264,.296+wide,-uv.y);
	float panel=smoothstep(.001,.039+wide,abs(uv.y+.385));
	vec3 inner=mix(vec3(.034,.058,.091),vec3(.078,.117,.141),centre);
	vec3 lamp=mix(vec3(.952,.438,.151),vec3(.969,.692,.372),blind);
	if(blind<.12) lamp=vec3(.299,.493,.494);
	float bright=smoothstep(.601,.662,glow);
	float drape=1.-.63*smoothstep(.225,.248+wide,abs(uv.x-.13*(blind-.5)));
	inner=mix(inner,lamp*(.41+.59*centre)*drape,bright);
	vec3 shell=tint*(.191+.086*panel+.056*h(cell+2.3));
	vec3 sill=mix(shell,shell*.413,frame)+headrail*tint*.129;
	return mix(sill,inner*spindle*shade,pane)+lamp*frame*bright*.042;
}
void vertex() {
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	nrm=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	ax=abs(nrm);
	seed=h(MODEL_MATRIX[3].xz+vec2(49.1,18.94));
}
void fragment() {
	vec2 q=ax.y>.699?p.xz:(ax.x>.699?p.zy:p.xy);
	vec2 blur=fwidth(q);
	float aa=max(blur.x,blur.y);
	float close=1.-smoothstep(.004,.044,aa);
	vec4 n=texture(grain,q*vec2(.617,.419));
	vec4 broad=texture(grain,q*vec2(.117,.123));
	vec3 raw=COLOR.rgb*(.704+.343*n.g+.224*broad.b);
	vec3 paint=vec3(0.);
	float mat=COLOR.a;
	float rough=.638;
	float shine=.31;
	float metal=.0;
	float soft=.046;
	if(mat<.128){
		vec2 off=vec2(q.x/1.213,q.y/2.347);
		off.y+=.394*floor(off.x);
		vec2 line=.5-abs(fract(off)-.5);
		float join=1.-smoothstep(.003,.015+aa,min(line.x*1.213,line.y*2.347));
		float film=smoothstep(.409,.592,broad.r*.731+n.b*.269);
		float shade=.674*verge(p.xz-vec2(-3.44,.43),vec2(1.17,2.861),.69);
		shade+=.782*verge(p.xz-vec2(44.417,-15.019),vec2(1.323,3.941),1.08);
		shade+=.639*verge(p.xz-vec2(11.184,-19.46),vec2(1.124,2.913),.641);
		shade+=.739*(1.-smoothstep(1.35,2.2,length(p.xz-vec2(15.012,-14.224))));
		shade+=.739*(1.-smoothstep(2.03,2.94,length(p.xz-vec2(37.699,-20.277))));
		shade+=.749*(1.-smoothstep(1.472,2.5,length(p.xz-vec2(59.781,-4.042))));
		shade+=.711*verge(p.xz-vec2(63.,-15.55),vec2(1.423,1.57),1.167);
		raw*=.82+.097*h(floor(off))-.353*join*close-.317*film;
		raw*=1.-min(.769,shade);
		vec3 refl=reflect(normalize(p-CAMERA_POSITION_WORLD),vec3(.0,1.,.0));
		float rib=pow(max(.0,dot(refl,normalize(vec3(.628,.139,-.782)))),12.);
		paint+=vec3(.214,.087,.031)*rib*film;
		paint+=vec3(.027,.041,.058)*film*pow(max(.0,1.-refl.y),2.);
		rough=.791-.563*film;
		shine=.19+.366*film;
	}else if(mat<.27){
		vec2 brick=vec2(q.x/.352,q.y/.181);
		brick.x+=floor(brick.y)*.5;
		vec2 edge=.5-abs(fract(brick)-.5);
		float seam=1.-smoothstep(.002,.015+aa,min(edge.x*.35,edge.y*.18));
		float oxid=smoothstep(.55,.809,n.r*.414+broad.g*.586);
		raw*=.941+.138*h(floor(brick))-.19*seam*close-.342*oxid;
		raw*=.624+.376*smoothstep(-.14,.59,p.y+.33*(n.b-.5));
		rough=.929;
	}else if(mat<.35){
		float rub=smoothstep(.494,.741,n.g*.57+broad.r*.43);
		raw*=.898-.419*rub;
		soft=.277;
		rough=.49+.38*rub;
		if(p.z< -43.2 && p.x>18.25 && p.x<34.25){
			float bay=abs(fract((p.x-18.88)/2.457+.5)-.5);
			paint+=vec3(.033,.058,.051)*(1.-smoothstep(.0,.47,bay));
		}
	}else if(mat<.589){
		float rust=smoothstep(.507,.747,broad.r*.44+n.b*.32+n.g*.24);
		float wash=pow(max(.0,1.-abs(dot(NORMAL,VIEW))),2.813);
		raw=mix(raw,vec3(.341,.185,.112),rust*(mat<.5?.28:.667));
		paint+=wash*vec3(.038,.057,.068);
		metal=.659-.512*rust;
		rough=.26+.394*rust;
		soft=.076;
	}else if(mat<.666){
		raw*=.733+.431*n.g;
		rough=.892;
		soft=.091;
	}else if(mat<.725){
		float edge=1.-max(.0,dot(NORMAL,VIEW));
		paint+=vec3(.051,.084,.111)*(.4+.6*edge);
		rough=.282;
	}else if(mat<.78){
		if(ax.y<.55){
			paint=panes(q,blur,raw);
			raw*=.129;
		}
		shine=.04;
	}else if(mat<.882){
		float chip=smoothstep(.62,.818,n.g*.72+broad.r*.28);
		raw*=1.-.399*chip;
		rough=.536;
		metal=.141;
		soft=.167;
	}else{
		soft=mat<.933?.408:1.214;
		rough=.287;
	}
	vec3 ink=OUTPUT_IS_SRGB?raw:pow(max(raw,vec3(.0008)),vec3(2.2));
	ALBEDO=ink;
	ROUGHNESS=rough;
	SPECULAR=shine;
	METALLIC=metal;
	EMISSION=paint+ink*soft;
}
