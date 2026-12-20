shader_type spatial;
render_mode unshaded, depth_draw_always, fog_disabled;
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float presence = 0.8;
uniform float clock = 0.;
varying vec3 local;
varying vec3 world;
varying vec3 wn;

void vertex(){
	local=VERTEX;
	world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}

void fragment(){
	// Share the opaque background across panels so overlapping parts do not
	// build up into a solid silhouette at distance.
	vec3 n=normalize(wn);
	vec3 v=normalize(CAMERA_POSITION_WORLD-world);
	vec2 p=vec2(local.z+local.x*.77,local.y+local.x*.27);
	vec4 mottling=texture(grain,p*.43);
	vec4 fine=texture(grain,p*2.9);
	float streak=texture(grain,p*vec2(2.3,.09)).r;
	float bloom=smoothstep(.33,.71,mottling.r*.6+streak*.4);
	float edge=pow(1.-clamp(dot(n,v),0.,1.),2.);
	float kind=round(UV.x);
	bool paint=kind==0.;
	bool glass=kind==1.;
	vec3 color=COLOR.rgb;
	float rust=smoothstep(.67,.76,mottling.g*.58+fine.b*.19+streak*.23+.15*max(0.,.8-local.y));
	if(paint){
		color=mix(color,vec3(.18,.065,.027),rust);
		color*=.57+.33*bloom+.25*fine.a;
	}
	vec3 reflected=reflect(-v,n);
	vec3 ceiling=world+reflected*(3.22-world.y)/max(.08,reflected.y);
	vec2 line=abs(mod(ceiling.xz+4.,8.)-4.);
	float fluorescent=exp(-line.x*line.x*.7-line.y*line.y*10.)*smoothstep(.08,.23,reflected.y);
	float top=clamp(n.y*.5+.5,0.,1.);
	float wash=.45+.55*pow(.5+.5*cos(world.x*.7854)*cos(world.z*.7854),2.);
	vec3 tint=vec3(.67,.92,.93);
	vec3 lit=color*(.08+top*.48)*wash*vec3(.71,.98,1.);
	float polish=glass?.85:(paint?.34:(kind==2.?.95:.04));
	lit+=tint*(edge*.29+fluorescent*.55+.095*max(0.,reflected.y))*polish;
	if(glass) lit+=tint*(.025+.08*streak*streak);
	if(kind==4.) lit=color*1.6;
	float mist=smoothstep(.28,.75,texture(grain,p*.31+vec2(.0,clock*.048)).r);
	float alpha=presence*(.55+.28*mist+.12*bloom);
	if(glass) alpha*=.7;
	if(kind==3.) alpha=presence*.93;
	vec3 behind=textureLod(scene,SCREEN_UV,0.).rgb;
	ALBEDO=mix(behind,lit,alpha)+tint*presence*(.046*edge+.009*mist);
}
