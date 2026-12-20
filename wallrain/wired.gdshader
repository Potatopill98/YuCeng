shader_type spatial;
render_mode unshaded;
uniform sampler2D grain: repeat_enable, filter_linear_mipmap;
uniform float clock;
varying vec3 p;
float hash(vec2 id){
	vec3 h=fract(vec3(id.xyx)*vec3(.113,.173,.107));
	h+=dot(h,h.yzx+19.18);
	return fract((h.x+h.y)*h.z);
}
float rect(vec2 a,vec2 b,float r){
	vec2 v=max(abs(a)-b,vec2(0.));
	return 1.-smoothstep(.0,r,length(v));
}
void vertex(){p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 u=p.zy;
	vec2 resolution=fwidth(u);
	float px=max(resolution.x,resolution.y);
	vec4 grime=texture(grain,u*.428);
	vec4 fine=texture(grain,u*2.12);
	vec3 ray=normalize(p-CAMERA_POSITION_WORLD);
	// A far block opposite this street. Rain on the exterior stays separated
	// from the lit houses by a parallax plane and the embedded chicken wire.
	vec2 q=(p.zy+ray.zy*7.83/max(.351,abs(ray.x)))*(vec2(.328,.391));
	q+=(grime.rg-.5)*.053+(fine.rg-.5)*.031;
	vec2 id=floor(q);
	vec2 sub=fract(q)-.5;
	float room=hash(id);
	float bay=rect(sub,vec2(.371,.33),.046);
	float warmth=smoothstep(.679,.718,room);
	vec3 outer=mix(vec3(.136,.202,.238),vec3(.081,.147,.173),room);
	outer=mix(outer,mix(vec3(.038,.069,.087),vec3(.46,.387,.233),warmth),bay);
	float dark=rect(vec2(sub.x-.014,sub.y),vec2(.009,.331),.016)+rect(vec2(sub.x,sub.y-.142),vec2(.375,.009),.017);
	dark+=rect(vec2(sub.x,sub.y+.336),vec2(.457,.026),.014);
	float curtain=step(.573,room)*rect(sub+vec2(sin(room*42.)*.209,.055),vec2(.079,.25),.029);
	outer*=1.-.51*min(1.,dark+curtain);
	// Vertical runs, coalesced drops, and dark wire diamonds on this pane.
	vec2 g=u*vec2(10.77,3.845);
	g.y+=clock*.113;
	vec2 d=fract(g)-.5;
	vec2 k=floor(g);
	float a=hash(k);
	float drop=length((d+(vec2(a,fract(6.37*a))-.5)*.541)*vec2(2.48,4.91));
	float beads=(1.-smoothstep(.135,.303,drop))*smoothstep(.33,.63,a);
	float drizzle=1.-smoothstep(.0,.041,abs(d.x+sin(k.x*376.3)*.24));
	drizzle*=smoothstep(.343,.766,grime.b);
	vec2 v=vec2(u.x+u.y,u.x-u.y)*7.91;
	vec2 edge=.5-abs(fract(v)-.5);
	float wire=(1.-smoothstep(.013,.023+px*6.,min(edge.x,edge.y)))*(1.-smoothstep(.016,.051,px));
	float rim=smoothstep(.234,.487,abs(UV.y-.5));
	vec3 colour=outer*(.752+.329*grime.g)+vec3(.017,.048,.059)*(fine.r+rim);
	colour+=vec3(.092,.136,.134)*(beads+.426*drizzle)*(1.-smoothstep(.018,.047,px));
	colour=mix(colour,vec3(.034,.051,.051),wire*.78);
	colour*=1.-.314*rim;
	ALBEDO=OUTPUT_IS_SRGB?pow(colour,vec3(.455)):colour;
}
