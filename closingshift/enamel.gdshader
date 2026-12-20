shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Opaque stock only. Shop glass uses silhouettes and mouldings, never a
// reflected viewport. No screen reads or time-driven flicker.
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform vec4 lamps_a=vec4(-1.);
uniform vec4 lamps_b=vec4(-1.);
uniform vec2 lamps_c=vec2(-1.);
varying vec3 world;
varying vec3 axis;
varying vec3 local;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=abs(normalize(MODEL_NORMAL_MATRIX*NORMAL));
	local=VERTEX;
}
float thin(float d,float r,float aa){
	return 1.-smoothstep(r,r+aa,abs(d));
}
float lamp_state(int k){
	if(k<4)return lamps_a[k];
	if(k<8)return lamps_b[k-4];
	return lamps_c[k-8];
}
void fragment(){
	vec2 uv=axis.y>.64?world.xz:(axis.x>.68?world.zy:world.xy);
	vec2 fw=fwidth(uv);
	float aa=.00146+max(fw.x,fw.y);
	float crisp=1.-smoothstep(.023,.134,aa);
	vec3 small=texture(grain,uv*.818).rgb;
	vec3 big=texture(grain,uv*.165+vec2(.939,.294)).rgb;
	float dirt=.335*small.r+.287*small.g+.378*big.b;
	float stock=COLOR.a;
	vec3 paint=COLOR.rgb*(.783+.242*small.r+.212*big.b);
	vec3 p=abs(local);
	float edge=.5-max(min(p.x,p.y),min(p.z,max(p.x,p.y)));
	float worn=thin(edge,.012,.031)*crisp;
	float metal=.062;
	float rough=.684;
	float spec=.362;
	float bounce=.088;
	vec3 glow=vec3(0.);
	if(stock<.141){
		vec2 floor_size=vec2(.666,.669);
		vec2 cell=(.5-abs(fract((uv+.5*floor_size)/floor_size)-.5))*floor_size;
		float gap=min(cell.x,cell.y);
		float mortar=thin(gap,.0024,aa+.003);
		float lip=thin(gap-.011,.002,aa+.002)*(1.-mortar);
		float aisle=abs(uv.x);
		float sill=thin(aisle-3.657,.126,aa);
		float gold=thin(aisle-3.471,.014,aa)+thin(aisle-3.836,.014,aa);
		float shoe=texture(grain,uv*vec2(1.982,.236)).b;
		float stain=1.-.48*smoothstep(3.91,5.097,aisle)-.27*smoothstep(.57,.71,dirt*.57+shoe*.43);
		float grit=texture(grain,uv*4.71).g;
		paint*=stain*(.838+.142*dirt+.145*grit-(.477*mortar-.16*lip)*crisp);
		paint=mix(paint,vec3(.164,.213,.202),sill*.783);
		paint=mix(paint,vec3(.731,.551,.287),gold*.72*crisp);
		rough=.331+.245*shoe+.28*mortar*crisp;
		vec2 reflect_at=uv+(uv-CAMERA_POSITION_WORLD.xz)*(3.41/max(.24,CAMERA_POSITION_WORLD.y));
		float section=clamp(floor((8.+abs(reflect_at.y))/46.),0.,2.);
		float row=abs((reflect_at.y+13.+46.*section-1.632)/4.988);
		float off=abs(fract(row+.5)-.5)*4.988;
		float smear=length(max(abs(vec2(reflect_at.x,off))-vec2(1.171,.053),vec2(0.)));
		float lamp=(1.-smoothstep(.0,1.24,smear))*(.37+.55*shoe);
		lamp*=1.-smoothstep(37.,56.,distance(CAMERA_POSITION_WORLD,world));
		float hush=thin(aisle-4.226,.034,.795);
		glow+=vec3(.084,.104,.097)*lamp*(1.-mortar*.693*crisp)+vec3(.04,.021,.009)*hush*shoe;
		bounce=.133;
	}else if(stock<.20){
		vec2 cell=abs(fract(uv/vec2(.354,.171))-.5)*vec2(.354,.171);
		float joint=thin(min(cell.x,cell.y),.002,aa+.003);
		paint*=.747+.328*big.g+.19*small.b-.435*joint*crisp;
		rough=.352+.267*dirt+.24*joint;
	}else if(stock<.224){
		float rain=texture(grain,uv*vec2(1.631,.082)).g;
		float corr=cos(local.y*TAU*24.);
		paint*=.691+.303*rain+.217*dirt+.118*corr*crisp;
		paint=mix(paint,vec3(.299,.151,.079),.62*smoothstep(.63,.823,dirt*.459+rain*.541));
		rough=.327+.41*dirt;
		metal=.281;
	}else if(stock<.308){
		float soot=texture(grain,uv*vec2(.376,.046)).b;
		paint*=.619+.232*soot+.254*dirt+.084*worn;
		rough=.854;
	}else if(stock<.402){
		float rain=texture(grain,uv*vec2(1.54,.163)).g;
		float oxide=smoothstep(.564,.776,dirt*.624+.333*rain+.235*worn);
		paint*=.75+.241*rain+.137*small.b+.163*worn;
		paint=mix(paint,vec3(.452,.297,.196),oxide*.714);
		rough=.345+.335*dirt;
		metal=.263;
	}else if(stock<.506){
		paint*=.784+.25*dirt+.269*worn;
		rough=.292+.218*small.b;
		spec=.511;
	}else if(stock<.599){
		metal=.494;
		rough=.251+.295*small.g;
		paint*=.891+.201*dirt+.314*worn;
		bounce=.158;
	}else if(stock<.756){
		// 10 non-overlapping slots. Header lamps switch off right to left;
		// tall side markers remain visible below the player's horizon.
		int idx=clamp(int(round((stock-.605)/.016)),0,9);
		float state=lamp_state(idx);
		int n=int(round((COLOR.r-.21)/.295))+1;
		bool post=COLOR.r<.1;
		paint=vec3(.124,.102,.061);
		if(state>3.5)glow=vec3(.121,.877,.532);
		else if(state>0.5 && (post || n<=int(state)))glow=vec3(1.782,.587,.048);
		else if(post && state>-.5)glow=vec3(.576,.039,.014);
		if(post)glow*=.77;
		rough=.33;
	}else if(stock<.838){
		paint*=.826+.166*dirt;
		rough=.617;
		bounce=.256;
	}else if(stock<.915){
		rough=.291+.14*dirt;
		bounce=stock>.877?.481:.263;
		paint*=.872+.226*dirt+.121*worn;
	}else{
		glow=stock<.936?vec3(1.021,.536,.227):(stock<.957?vec3(.548,.058,.019):(stock<.979?vec3(.096,.839,.635):vec3(.765,.942,.947)));
		paint*=.67;
	}
	vec3 ink=OUTPUT_IS_SRGB?paint:pow(max(vec3(.001),paint),vec3(2.2));
	ALBEDO=ink;
	METALLIC=metal;
	ROUGHNESS=rough;
	SPECULAR=spec;
	EMISSION=ink*bounce+glow;
}