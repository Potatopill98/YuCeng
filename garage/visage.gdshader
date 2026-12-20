shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform float gape = 0.;
uniform float bleach = 0.;
varying vec3 skull;
varying vec3 vnormal;
void vertex(){
	skull=VERTEX;
	VERTEX.y-=gape*.24*smoothstep(.17,.84,-VERTEX.y);
	vnormal=normalize(mat3(VIEW_MATRIX)*MODEL_NORMAL_MATRIX*NORMAL);
}
float disk(vec2 pt,vec2 radius){
	return length(pt/radius);
}
void fragment(){
	vec2 p=skull.xy;
	vec4 a=texture(grain,p*.37+.17);
	vec4 b=texture(grain,p*2.47);
	float drip=texture(grain,p*vec2(3.11,.21)).g;
	float grit=(a.g-.5)*.076+(b.b-.5)*.029;
	float x=abs(p.x);
	float y=p.y;
	vec2 e=vec2(x-.36,y-.15-.065*p.x+.105*(x-.36));
	float eye=disk(e,vec2(.252,.162))+grit;
	float blush=disk(vec2(x-.51,y+.18),vec2(.19,.23))+grit;
	vec3 bone=vec3(.67,.605,.45)*(.54+.28*a.r+.23*b.g+.16*drip);
	vec3 ink=vec3(.006,.004,.005);
	float dark=smoothstep(.0,.55,skull.z);
	float edge=smoothstep(.52,.92,x+.26*max(0.,-y)+grit);
	float scalp=smoothstep(.56,.77,y+edge*.36+.25*(drip-.5)+grit);
	vec3 col=mix(bone,ink,max(edge,scalp));
	col=mix(ink,col,dark);
	col*=1.-.49*exp(-blush*blush);
	col*=.53+.47*smoothstep(.02,.37,abs(x-.135)+abs(y+.074));
	col=mix(col,ink,1.-smoothstep(.57,1.04,disk(vec2(x-.093,y+.116),vec2(.068,.039))+grit));
	float tears=(1.-smoothstep(.12,.236,abs(e.x)))*smoothstep(.0,.13,-e.y)*smoothstep(-.82,-.18,e.y+grit*2.);
	col*=1.-tears*(.26+.73*smoothstep(.37,.63,drip));
	col=mix(col,vec3(.098,.057,.058),.85*(1.-smoothstep(.8,1.61,eye)));
	col=mix(col,ink,1.-smoothstep(.71,1.02,eye));
	float radius=length(e+vec2(.011,.018));
	vec3 shine=vec3(.93,.91,.75)*((1.-smoothstep(.015,.027,radius))+.09*exp(-radius*37.));
	float lip_curve=-.437+.22*pow(x/.56,2.)-.062*gape;
	float half_open=.117+.13*gape;
	vec2 tooth=vec2(x/.555,(y-lip_curve)/half_open);
	float smile=length(tooth)+grit;
	col=mix(col,vec3(.113,.034,.026),1.-smoothstep(1.,1.39,smile));
	col=mix(col,ink,1.-smoothstep(.87,1.01,smile));
	float row=tooth.y>0.?1.:-1.;
	float index=p.x*15.6+.22*row+.06*sin(y*31.);
	float gap=abs(fract(index)-.5);
	float height=sqrt(max(.0,1.-tooth.x*tooth.x));
	float tip=(height*.91-abs(tooth.y))*half_open;
	float len=.059+.026*sin(floor(index)*83.+row);
	float teeth=smoothstep(.0,.012,tip)*(1.-smoothstep(len-.012,len,tip+gap*gap*.084))*(1.-smoothstep(.34,.49,gap))*(1.-smoothstep(.7,.97,tooth.x));
	col=mix(col,vec3(.38,.315,.203)*(.58+b.r*.39),teeth);
	float key=max(0.,dot(normalize(vnormal),normalize(vec3(-.48,.26,.88))));
	float exposure=.14+.61*key+.23*bleach;
	ALBEDO=col*exposure*vec3(.87,1.,.97)+shine*dark;
}
