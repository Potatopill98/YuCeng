shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform sampler2D grain: repeat_enable, filter_linear_mipmap;
uniform vec2 gate; // actual normal angles of the close and distant door leaves
uniform vec2 blocks; // station occupied, near stop engaged
uniform vec2 rear_stop;
varying vec3 p;
varying vec3 axis;
varying vec3 object_at;

float h(vec2 id){
	vec3 k=fract(id.xyx*vec3(.113,.197,.137));
	k+=dot(k,k.yzx+29.41);
	return fract((k.x+k.y)*k.z);
}
float box(vec2 v,vec2 size,float softness){
	return 1.-smoothstep(0.,softness,length(max(abs(v)-size,vec2(0.))));
}
float wedge(vec2 v){
	return box(v,vec2(.20,.226),.126);
}
float leaf(vec2 v,float a){
	float c=cos(a),s=sin(a);
	return box(vec2(c*v.x-s*v.y-.97,s*v.x+c*v.y),vec2(.975,.059),.29);
}
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	object_at=VERTEX;
	axis=abs(normalize(MODEL_NORMAL_MATRIX*NORMAL));
}
void fragment(){
	vec2 q=axis.y>.65?p.xz:(axis.x>.65?p.zy:p.xy);
	vec2 pix=fwidth(q);
	float px=max(pix.x,pix.y);
	vec4 noise=texture(grain,q*vec2(.456,.582));
	vec4 patina=texture(grain,q*.134);
	vec3 col=COLOR.rgb*(.781+.213*noise.g+.175*patina.b);
	float stock=COLOR.a;
	float spec=.41,metal=.014,rough=.593,ambient=.052;
	vec3 extra=vec3(0.);
	float d=1.-smoothstep(.004,.036,px);
	float z=p.z< -8.3?p.z+16.65:p.z;
	float x=abs(p.x);
	if(stock<.14){
		// Terrazzo squares: no reflective viewport and no additional light.
		vec2 a=q/.466;
		vec2 seam=(.5-abs(fract(a)-.5))*.466;
		float join=(1.-smoothstep(.0005,.005+px*.83,min(seam.x,seam.y)))*d;
		float fleck=h(floor(q*162.));
		float sand=(smoothstep(.76,.98,fleck)-.54*smoothstep(.64,.97,1.-fleck))*d;
		float wax=smoothstep(.33,.697,.5*noise.g+.5*patina.b);
		col*=.98-.244*join-.106*h(floor(a))+.22*sand;
		rough=.492-.254*wax+.099*join;
		float shade=.67*smoothstep(2.71,3.28,x);
		// Wall joins, bunks, bedside cabinet, radiators and lockers.
		shade+=.48*box(vec2(x-2.14,z),vec2(1.102,.128),.422);
		shade+=.55*box(vec2(p.x-2.34,z-.606),vec2(.808,.442),.363);
		shade+=.461*box(vec2(p.x+2.34,z-2.01),vec2(.609,1.13),.531);
		shade+=.47*box(vec2(p.x+2.59,z-5.05),vec2(.569,.65),.425);
		shade+=.618*box(vec2(p.x,p.z+5.),vec2(.926,1.705),.49);
		shade+=.52*box(vec2(x-2.12,p.z+10.),vec2(1.123,.117),.348);
		shade+=.286*box(vec2(x-2.11,p.z+16.65),vec2(1.28,1.32),.41)*step(p.z,-16.65);
		shade+=.633*leaf(vec2(p.x+.97,p.z),gate.x);
		shade+=.633*leaf(vec2(.97-p.x,p.z+16.65),gate.y);
		shade+=.65*(blocks.x*wedge(vec2(p.x-1.48,p.z+15.04))+blocks.y*wedge(vec2(p.x+.244,p.z+1.262))+wedge(p.xz-rear_stop));
		col*=1.-min(.79,shade);
		// Broken reflections and bands of off-axis street light through the grille.
		vec3 ray=reflect(normalize(p-CAMERA_POSITION_WORLD),vec3(0.,1.,0.));
		vec2 footprint=vec2(p.x,z)+ray.xz*2.736/max(ray.y,.136)+(noise.rg-.5)*vec2(.38,.66);
		float pool=box(footprint-vec2(-.18,3.724),vec2(.61,.092),.687);
		float warmth=box(vec2(p.x,z)+ray.xz*1.435/max(ray.y,.134)-vec2(2.58,.49),vec2(.105,.109),.751);
		extra+=(pool*vec3(.175,.317,.324)+warmth*vec3(.55,.228,.044))*(.092+.498*wax)*.68;
		vec2 bands=vec2(3.25-p.x,z+.374*(3.25-p.x)-4.334);
		float patch=box(bands-vec2(1.68,0.),vec2(1.424,1.218),.19);
		float fix=1.-smoothstep(.0,.117,abs(fract(bands.y*3.126)-.5));
		extra+=vec3(.015,.057,.093)*patch*(1.-.68*fix)*(.56+.51*wax)*(1.-.93*min(shade,.89));
	}else if(stock<.249){
		// Peeling two-tone limewash and the faded line left by mop water.
		float rim=1.-smoothstep(.02,.591,p.y+.254*(noise.r-.5));
		float peel=smoothstep(.603,.766,patina.b*.471+noise.g*.529);
		vec4 chip=texture(grain,q*3.51);
		float chipoff=smoothstep(.581,.817,chip.g)*peel;
		col=mix(col,col*vec3(.39,.233,.124),rim*.62+chipoff*.41);
		col*=.98-.284*smoothstep(2.48,3.154,p.y)-.121*peel;
		rough=.863-.171*chipoff;
	}else if(stock<.339){
		// Pine plank laid along the local grain; the block may be in a hand.
		vec2 b=(axis.y>.68?object_at.zx:object_at.xy);
		float fiber=texture(grain,b*vec2(.578,7.35)).r;
		float line=sin(88.*b.y+noise.r*3.264+fiber);
		col*=.838+.318*fiber+.053*line*d;
		rough=.574;
	}else if(stock<.431){
		col*=.718+.41*noise.r;
		rough=.911;
	}else if(stock<.565){
		float rust=smoothstep(.523,.732,.457*patina.g+.543*noise.b);
		metal=.662-.247*rust;
		rough=.248+rust*.388;
		col*=mix(vec3(1.04),vec3(.686,.379,.224),rust*.81);
	}else if(stock<.657){
		// Folded cotton with a woven line every eighth of a metre.
		vec2 thread=abs(fract(q*8.25)-.5);
		col*=.951+d*.223*(1.-smoothstep(.031,.067+px*3.4,min(thread.x,thread.y)));
		rough=.91;
	}else if(stock<.715){
		// White paint, aged enamel and the solid tape on the stop.
		rough=.235+.214*noise.b;
		metal=.127;
		ambient=.177;
	}else if(stock<.827){
		col*=mix(vec3(1.),vec3(.769,.638,.447),smoothstep(.511,.691,noise.r*.343+patina.g*.657)*.54);
		rough=.423+.141*patina.b;
		metal=.209;
	}else if(stock<.91){
		// Ribbed rubber mat.
		col*=.866+d*.11*cos(q.x*256.)+.098*noise.r;
		rough=.875;
	}else{
		// Windowed slot on the moving panel: milky obscured glass, not a second camera.
		vec2 v=UV*vec2(12.,22.);
		float web=.5-min(abs(fract(v.x+v.y)-.5),abs(fract(v.x-v.y)-.5));
		float wire=smoothstep(.452,.498,web);
		extra=vec3(.067,.129,.134)*(.748+.592*noise.g)*(1.-.671*wire*d);
		rough=.21;
	}
	vec3 ink=OUTPUT_IS_SRGB?col:pow(max(col,vec3(.0001)),vec3(2.2));
	ALBEDO=ink;
	METALLIC=metal;
	ROUGHNESS=rough;
	SPECULAR=spec;
	EMISSION=ink*ambient+extra;
}
