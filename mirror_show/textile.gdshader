shader_type spatial;
render_mode cull_disabled;
uniform sampler2D fabric:source_color,repeat_enable,filter_linear_mipmap_anisotropic;
uniform sampler2D grain:repeat_enable,filter_linear_mipmap;
uniform int style;
uniform int act;
varying vec3 wp;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float line(float d,float w){return 1.-smoothstep(w,w+.005,abs(d));}
void fragment(){
	vec3 gold=vec3(.54,.285,.063);
	vec3 wine=vec3(.202,.008,.023);
	vec3 blue=vec3(.007,.053,.062);
	if(act==1){wine=vec3(.139,.012,.052);blue=vec3(.042,.017,.047);}
	if(act==2){wine=vec3(.022,.102,.149);blue=vec3(.006,.032,.071);gold=vec3(.196,.323,.357);}
	if(act==3){wine=vec3(.037,.085,.062);blue=vec3(.011,.036,.032);}
	if(act==4){wine=vec3(.092,.006,.011);gold*=.5;}
	vec2 p=wp.xz;
	float age=texture(grain,p*.37).g;
	vec3 dye=vec3(.0);
	if(style==0){
		vec2 q=abs(fract(p/3.4+.5)-.5);
		vec2 t=abs(fract(p/.85+.5)-.5);
		float d=t.x+t.y;
		float edge=max(q.x,q.y);
		dye=mix(wine,blue,step(.5,d));
		dye=mix(dye,gold*.65,.94*line(d-.46,.009)+.6*line(d-.54,.008));
		float petal=min(length(t-vec2(.083,0.)),length(t-vec2(0.,.083)));
		dye=mix(dye,gold,.66*line(petal-.06,.009));
		dye=mix(dye,gold,line(edge-.456,.003)+line(edge-.47,.002));
		dye*=.37+1.36*texture(fabric,p*.74).rgb;
	}else if(style==1){
		vec2 q=fract(p/3.4+.5)-.5;
		float az=atan(q.y,q.x+.0001);
		float radial=length(q);
		dye=mix(vec3(.52,.32,.161),wine,smoothstep(-.08,.08,cos(az*12.)));
		dye*=.46+.29*abs(sin(az*12.))+.11*cos(az*48.);
		dye=mix(dye,blue,step(.48,radial));
		dye=mix(dye,gold,line(radial-.46,.005)+line(radial-.443,.003));
	}else{
		vec2 q=UV;
		float fold=sin(86.*q.x+3.*sin(q.y*3.));
		dye=wine*(.55+.45*fold+.18*cos(q.x*49.));
		dye=mix(dye,gold,line(q.y-.91,.005)+line(q.y-.938,.003));
		age=texture(grain,q*2.).g;
	}
	ALBEDO=max(dye,vec3(.002))*(.51+.89*age);
	ROUGHNESS=.85;
}
