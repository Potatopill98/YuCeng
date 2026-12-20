shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Opaque materials, ordinary depth test. Temperature is a property of the
// visible contact surfaces only. No screen capture or secondary viewport.
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform float focus=0.;
uniform vec3 keys=vec3(0.);
uniform vec4 gates=vec4(0.);
uniform float last_gate=0.;
varying vec3 world;
varying vec3 axis;
varying vec3 local;
void vertex(){
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=abs(normalize(MODEL_NORMAL_MATRIX*NORMAL));
	local=VERTEX;
}
float thin(float dist,float radius,float aa){
	return 1.-smoothstep(radius,radius+aa,abs(dist));
}
float bevel(vec2 uv,vec2 half_dims,float aa){
	return 1.-smoothstep(.0,aa,length(max(abs(uv)-half_dims,vec2(0.))));
}
vec3 contour(float temp,float heat){
	float border=smoothstep(.21,.245,temp)*(1.-smoothstep(.246,.277,temp));
	vec3 c=mix(vec3(.008,.018,.024),vec3(.77,.118,.012),smoothstep(.05,.54,temp));
	c+=vec3(.303,.828,.459)*smoothstep(.61,.858,temp);
	return (c+vec3(.128,.049,.014)*border)*heat;
}
void fragment(){
	vec2 uv=axis.y>.67?world.xz:(axis.x>.67?world.zy:world.xy);
	vec2 fw=fwidth(uv);
	float aa=.001256+max(fw.x,fw.y);
	float close=1.-smoothstep(.021,.084,aa);
	float stock=COLOR.a;
	vec4 grain0=texture(grain,uv*.618);
	vec4 grain1=texture(grain,uv*.14+vec2(.74,.662));
	float temper=grain0.r*.34+grain0.g*.31+grain1.b*.35;
	vec3 pt=abs(local);
	float ridge=.5-max(min(pt.x,pt.y),min(pt.z,max(pt.x,pt.y)));
	float worn=thin(ridge,.009,.027)*close;
	vec3 glow=vec3(0.);
	float metal=.09;
	float rough=.644;
	float spec=.389;
	float ambient=.087;
	vec3 paint=COLOR.rgb*(.743+.256*grain0.r+.233*grain1.b);
	float thermal=focus;
	float signal=0.;
	float heat=0.;
	if(stock<.141) {
		// Mortared terrazzo and a faded black kick beneath the cable rows.
		vec2 cell=(.5-abs(fract((uv+vec2(.63,.247))/vec2(.797,.794))-.5))*vec2(.797,.794);
		float gap=min(cell.x,cell.y);
		float mortar=thin(gap,.0026,aa+.003);
		float lipstick=thin(gap-.013,.001,aa+.002)*(1.-mortar);
		float polish=texture(grain,uv*vec2(.39,2.6)).g;
		float burn=smoothstep(4.67,5.74,abs(uv.x))*.63;
		burn+=.59*bevel(vec2(abs(uv.x)-3.622,uv.y-16.06),vec2(1.76,.38),.658);
		burn+=.49*bevel(vec2(uv.x+2.606,uv.y+17.57),vec2(3.05,.18),.536);
		float ribs=thin(abs(uv.x)-4.88,.031,aa)+thin(abs(uv.x)-4.998,.011,aa);
		paint*=max(.168,(1.-min(.823,burn))*(.721+.334*temper+.269*polish-(.514*mortar-.169*lipstick)*close));
		paint=mix(paint,vec3(.628,.544,.343),.682*ribs*close);
		rough=.39+.332*grain0.g+.19*mortar;
		vec2 spread=uv+(uv-CAMERA_POSITION_WORLD.xz)*(3.272/max(.173,CAMERA_POSITION_WORLD.y));
		float flare=bevel(vec2(abs(spread.x)-2.73,abs(spread.y+.71)-7.418),vec2(.934,.118),1.224);
		flare+=bevel(vec2(spread.x+2.68,spread.y+16.859),vec2(1.34,.117),1.226);
		flare+=bevel(vec2(spread.x,spread.y-17.322),vec2(1.136,.116),1.356);
		glow+=vec3(.092,.121,.114)*flare*(.083+.48*polish)*(1.-mortar*.669);
	} else if(stock<.199) {
		vec2 seam=abs(fract(uv/vec2(.361,.185))-.5)*vec2(.361,.185);
		float mortar=thin(min(seam.x,seam.y),.0019,.0038+aa);
		float drip=texture(grain,uv*vec2(2.1,.161)).b;
		paint*=.726+.32*temper+.289*drip-.498*mortar*close;
		rough=.318+.337*temper+.167*mortar;
	} else if(stock<.31) {
		float drip=texture(grain,uv*vec2(.487,.054)).g;
		float below=smoothstep(1.22,1.339+drip*.678,world.y);
		paint*=.62+.252*drip+.118*grain1.g+.162*below;
		rough=.897;
	} else if(stock<.399) {
		float peel=smoothstep(.564,.721,temper*.689+worn*.24+grain0.b*.303);
		float run=texture(grain,uv*vec2(1.33,.136)).b;
		paint=mix(paint,vec3(.443,.248,.138),peel*.773);
		paint*=.76+.179*run+.223*grain1.g+.174*worn;
		metal=.318;
		rough=.313+.334*temper;
	} else if(stock<.49) {
		paint*=.725+.233*temper+.269*worn;
		rough=.313+.257*grain0.b;
		metal=.129;
		spec=.564;
	} else if(stock<.632) {
		paint*=.816+.215*temper+.248*worn;
		metal=.564;
		rough=.24+.333*grain0.g;
		ambient=.109;
	} else if(stock>.637 && stock<.69) {
		vec2 cell=local.xy*vec2(1.667,.451);
		rough=.376;
		metal=.183;
		paint*=.877+.285*temper+.355*worn;
		if(local.z>.474 && focus>.001){
			float hazy=grain0.r*.048+grain1.b*.073;
			if(stock<.663){
				// The irregular trio has three separate bright tips and a worn base.
				float left=length((cell-vec2(-.289,-.018))*vec2(1.22,.861));
				float mid=length((cell-vec2(.0,.062))*vec2(1.185,.941));
				float right=length((cell-vec2(.282,-.049))*vec2(1.246,.911));
				float crest=min(left,min(mid,right));
				signal=1.-smoothstep(.061,.158+aa,crest+hazy*.13);
				signal+=.22*bevel(cell+vec2(.0,.146),vec2(.284,.012),.095);
			} else {
				// A uniform hot bushing, no fingertip lobes.
				float strip=length(max(abs(cell)-vec2(.543,.037),vec2(0.)));
				signal=(1.-smoothstep(.0,.119+aa,strip))*(.867+hazy);
			}
			heat=smoothstep(.02,.42,signal);
		}
	} else if(stock>.704 && stock<.746){
		float n=stock<.718?keys.x:(stock<.733?keys.y:keys.z);
		float v=1.-smoothstep(.316,.564,length(local.xy));
		heat=n*step(.474,local.z)*v;
		signal=n*(.73+.322*v);
		metal=.148;
		rough=.257+.24*temper;
		paint*=.74+.251*worn+.327*temper;
	} else if(abs(stock-.8)<.003){
		// The stock sign painter uses exactly .800. It must not borrow the
		// second shutter's open colour; only physical clearance strips do.
		ambient=.222;
		rough=.528;
		paint*=.837+.144*temper;
	} else if(stock>.773 && stock<.843){
		float lamp=stock<.788?gates.x:(stock<.801?gates.y:(stock<.814?gates.z:(stock<.828?gates.w:last_gate)));
		glow=mix(vec3(.235,.068,.015),vec3(.082,.759,.532),lamp);
		paint*=.28;
	} else if(stock>.913 && stock<.92){
		glow=mix(vec3(.089,.24,.20),vec3(.917,.487,.049),focus);
	} else if(stock>=.925){
		glow=stock<.936?vec3(.91,.572,.285):(stock<.957?vec3(.468,.035,.01):(stock<.979?vec3(.11,.883,.544):vec3(.714,.898,.891)));
	} else {
		rough=.371+.193*temper;
		paint*=.804+.329*temper+.151*worn;
		ambient=stock>.877?.412:.221;
	}
	vec3 ink=OUTPUT_IS_SRGB?paint:pow(max(vec3(.001),paint),vec3(2.2));
	if(thermal>0.) {
		float luma=dot(ink,vec3(.249,.67,.081));
		vec3 cool=vec3(.018,.046,.059)+vec3(.461,.65,.761)*luma+vec3(.053,.085,.118)*worn;
		ink=mix(ink,cool,thermal*.89);
		glow=mix(glow,glow*.535+cool*.082,thermal);
		if(heat>.0)glow+=contour(signal,thermal*heat);
	}
	ALBEDO=ink;
	METALLIC=metal;
	ROUGHNESS=rough;
	SPECULAR=spec;
	EMISSION=ink*ambient+glow;
}
