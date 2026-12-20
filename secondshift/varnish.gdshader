shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform vec2 traction=vec2(0.);
uniform vec2 pressure=vec2(0.);
uniform vec2 accepted=vec2(0.);
uniform float released_b=0.;
uniform vec2 grilles=vec2(0.);
varying vec3 point;
varying vec3 plane;
varying vec3 local;

float rand2(vec2 q) {
	vec3 t=fract(q.xyx*vec3(.107,.113,.131));
	t+=dot(t,t.zyx+33.1);
	return fract((t.x+t.y)*t.z);
}
float dbox(vec2 p,vec2 b,float w) {
	vec2 d=abs(p)-b;
	return 1.-smoothstep(0.,w,length(max(d,vec2(0.))));
}
float paint(float distance0,float half_width,float aa) {
	return 1.-smoothstep(half_width,half_width+aa,abs(distance0));
}
void vertex(){
	point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	plane=abs(normalize(MODEL_NORMAL_MATRIX*NORMAL));
	local=VERTEX;
}
void fragment(){
	float grade=COLOR.a;
	vec2 q=plane.y>.608?point.xz:(plane.x>.608?point.zy:point.xy);
	vec2 fw=fwidth(q);
	float aa=max(.002,max(fw.x,fw.y));
	float details=1.-smoothstep(.014,.077,aa);
	vec4 a=texture(grain,q*.613);
	vec4 b=texture(grain,q*.152);
	float wear=b.g*.61+a.r*.39;
	vec3 color0=COLOR.rgb*(.751+.294*a.g+.172*b.g);
	float edge=1.-smoothstep(.0,.031,.5-min(max(abs(local.x),abs(local.z)),abs(local.y)));
	float rough=.61;
	float metal=.02;
	float gloss=.381;
	float fill=.077;
	vec3 haze=vec3(0.);
	if(grade<.17){
		// Long maple strips, patched ends, worn perimeter and old court ink.
		vec2 pos=point.xz;
		vec2 grid=pos*vec2(6.284,.586);
		grid.y+=.423*floor(grid.x);
		vec2 cell=floor(grid);
		float v=rand2(cell);
		vec2 inside=(.5-abs(fract(grid)-.5))*vec2(.159,1.707);
		float joint=1.-smoothstep(.0008,.003+aa*.653,min(inside.x,inside.y));
		float fibre=texture(grain,vec2(pos.x*3.051,pos.y*.172+v)).r;
		float grain_line=sin((pos.x+fibre*.037+.008*b.b)*731.);
		vec2 centred=pos+vec2(0.,8.51);
		float hoop=length(centred);
		float court=paint(hoop-1.782,.038,aa);
		court+=paint(centred.y,.038,aa);
		float side=paint(abs(centred.x)-6.971,.039,aa);
		side+=paint(abs(centred.y)-15.363,.042,aa);
		court=max(court,side)*dbox(centred,vec2(7.014,15.405),aa);
		vec2 key=vec2(centred.x,abs(centred.y)-12.842);
		float box0=dbox(key,vec2(2.349,2.521),aa);
		float box1=dbox(key,vec2(2.272,2.444),aa);
		float border=box0-box1;
		float arc=paint(length(vec2(key.x,key.y+2.489))-1.726,.038,aa);
		court=max(court,max(border,arc));
		float mask=1.-smoothstep(.587,.757,wear)*.881;
		color0*=.924+.068*b.b+(.293*(fibre-.5)+.046*grain_line+.302*(v-.5)-.471*joint)*details;
		color0=mix(color0,vec3(.186,.404,.387),.746*box1*mask);
		color0=mix(color0,vec3(.812,.307,.138),.796*mask*(1.-smoothstep(1.746,1.782,hoop)));
		color0=mix(color0,vec3(.974,.937,.748),clamp(court*mask,0.,.9));
		float shadow=.69*smoothstep(7.618,8.391,abs(pos.x));
		shadow+=.626*dbox(pos-vec2(-1.52,2.45),vec2(1.09,.431),.477);
		shadow+=.626*dbox(pos-vec2(1.52,-14.55),vec2(1.09,.431),.477);
		shadow+=.644*dbox(pos-vec2(-1.68,-21.91),vec2(1.358,.418),.496);
		shadow+=.38*dbox(pos-vec2(1.68,1.722),vec2(.884,.924),.32);
		shadow+=.38*dbox(pos-vec2(-1.68,-15.278),vec2(.884,.924),.32);
		float g0=1.-smoothstep(.021,.594,abs(pos.y));
		float g1=1.-smoothstep(.021,.594,abs(pos.y+17.));
		shadow+=.578*(g0*(1.-grilles.x*dbox(pos-vec2(1.68,0.),vec2(1.154,.1),.56))+g1*(1.-grilles.y*dbox(pos-vec2(-1.68,-17.),vec2(1.154,.1),.56)));
		color0*=1.-clamp(shadow,0.,.873);
		rough=.342+.237*a.g+.121*joint;
		vec2 gl=pos+(pos-CAMERA_POSITION_WORLD.xz)*(7.08/max(.37,CAMERA_POSITION_WORLD.y));
		float z0=abs(fract((gl.y-8.53)/5.701+.5)-.5)*5.701;
		float lamps=dbox(vec2(abs(gl.x)-4.676,z0),vec2(.987,.246),.633+wear+aa);
		float windows=1.-smoothstep(.12,3.08,abs(abs(gl.x)-12.43));
		haze+=vec3(.148,.19,.216)*(.24+a.g)*(.409*lamps+.074*windows)*(1.-.63*joint);
		haze+=vec3(.017,.159,.112)*.362*(pressure.x*g0+pressure.y*g1);
	}else if(grade<.302){
		color0*=.799+.271*wear+.099*details*sin(q.x*452.)*sin(q.y*538.);
		rough=.89;
	}else if(grade<.375){
		float weather=texture(grain,q*vec2(.8,.057)).r;
		color0*=.816+weather*.288;
		color0*=.787+.228*smoothstep(.08,1.713,point.y);
		rough=.811;
	}else if(grade<.4){
		// Tall wired panes are opaque. No glass sorting or viewport pass.
		float line=texture(grain,q*vec2(3.6,.151)).r;
		float fog=smoothstep(.36,.68,.61*a.r+.376*line);
		haze=vec3(.105,.207,.263)*(.147+.191*fog+.112*wear);
		rough=.316+.136*line;
	}else if(grade<.495){
		float rust=smoothstep(.543,.72,.462*wear+.403*a.r+.147*edge);
		color0=mix(color0,vec3(.46,.224,.108),rust*.566);
		color0*=.797+.327*wear+.131*edge;
		rough=.396+.337*wear;
		metal=.232;
	}else if(grade<.594){
		color0*=.91+.112*wear+.071*edge;
		rough=.189+.23*a.g;
		metal=.514;
		fill=.158;
	}else if(grade<.69){
		color0*=.781+.41*wear;
		rough=.778;
	}else if(grade<.82){
		color0*=.779+.317*wear+.113*edge;
		rough=.409+.2*b.r;
	}else if(grade<.904){
		fill=.334;
		metal=.145;
		rough=.435;
	}else if(grade<.954){
		float signal0=grade<.911?released_b:(grade<.917?pressure.x:(grade<.928?pressure.y:(grade<.94?traction.x:traction.y)));
		haze+=mix(vec3(.427,.179,.041),vec3(.031,.715,.459),signal0);
		color0*=.638;
	}else if(grade<.969){
		float charge=grade<.959?accepted.x:accepted.y;
		haze=mix(vec3(.377,.091,.013),vec3(.009,.661,.323),charge);
		color0*=.31;
	}else if(grade<.973){
		haze=vec3(.678,.417,.139);
	}else if(grade<.987){
		haze=vec3(.289,.479,.575);
	}else{
		gloss=.0;
		rough=1.;
		color0*=.39;
		haze=grade<.995?vec3(.344,.304,.208):vec3(.004,.179,.08);
	}
	vec3 ink=OUTPUT_IS_SRGB?color0:pow(max(vec3(.001),color0),vec3(2.2));
	ALBEDO=ink;
	ROUGHNESS=rough;
	METALLIC=metal;
	SPECULAR=gloss;
	EMISSION=haze+ink*fill;
}