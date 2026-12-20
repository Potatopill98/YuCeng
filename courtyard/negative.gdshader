shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform float clock;
uniform vec3 figure[4];
uniform vec3 stencil;
uniform float shutter;
uniform float develop;
uniform float flash;
uniform bool hunt;
uniform bool cut;
uniform bool cotton;
uniform bool steady;
uniform int owner;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
float hash(vec2 p){
	vec3 a=fract(p.xyx*.1031);
	a+=dot(a,a.yzx+33.33);
	return fract((a.x+a.y)*a.z);
}
float limb(vec2 p,vec2 a,vec2 b,float r,float s){
	vec2 v=b-a;
	float u=clamp(dot(p-a,v)/dot(v,v),0.,1.);
	return length(p-a-u*v)-mix(r,s,u);
}
float player(vec2 p,vec3 pose){
	p=(p-vec2(pose.x,.68))/pose.y;
	float c=pose.z;
	float h=.90-.32*c;
	vec2 neck=vec2(.05*c,h);
	float d=length((p-neck)*vec2(1.,.93))-.085;
	d=min(d,limb(p,neck-vec2(.09,.005),neck+vec2(.09,.005),.012,.012));
	vec2 hip=vec2(-.042*c,.47-.21*c);
	vec2 chest=vec2(.04*c,h-.155);
	d=min(d,limb(p,chest,hip,.143,.099));
	d=min(d,limb(p,chest,neck,.099,.045));
	for(int k=0;k<2;k++){
		float side=float(k)*2.-1.;
		vec2 knee=vec2(side*(.08+c*.09),.254-c*.052);
		vec2 shoe=vec2(side*(.104+.05*c),.042);
		vec2 arm=chest+vec2(side*(.178+.055*c),-.155+.08*c);
		d=min(d,limb(p,hip+vec2(side*.055,0.),knee,.074,.054));
		d=min(d,limb(p,knee,shoe,.052,.037));
		d=min(d,limb(p,shoe,shoe+vec2(.036*side,-.014),.043,.028));
		d=min(d,limb(p,chest+vec2(side*.113,.043),arm,.061,.043));
		d=min(d,limb(p,arm,arm+vec2(-.014*side,-.151),.043,.034));
	}
	return d*pose.y;
}
float mask(float d){return 1.-smoothstep(-.018,.021,d);}
// A second pair of hands on the emulsion closes towards the sitter.
// Their wrist lines grow from outside the frame.
float fingers(vec2 q, float reach){
	vec2 p=vec2(abs(q.x),q.y);
	p.x-=mix(6.98,2.56,reach);
	p.y+=.62+sin(clock*1.7+sign(q.x))*.11;
	float d=limb(p,vec2(6.7,2.13),vec2(1.4,.01),.69,.33);
	d=min(d,limb(p,vec2(1.64,.09),vec2(.56,-.21),.36,.51));
	for(int k=0;k<5;k++){
		float i=float(k);
		vec2 joint=vec2(.47,-.63+.21*i);
		vec2 middle=joint+vec2(-.61-.07*i,.17*(i-2.)+.18*reach);
		vec2 nail=middle+vec2(-.61+.094*abs(i-2.),-.52*reach+.078*sin(i*2.+clock*4.));
		d=min(d,limb(p,joint,middle,.151,.093));
		d=min(d,limb(p,middle,nail,.097,.041));
	}
	return mask(d);
}
void vertex(){
	VERTEX.z+=.042*sin(VERTEX.x*5.1+.53*sin(clock)+VERTEX.y*.22)+.02*cos(VERTEX.x*9.);
	VERTEX.y-=.10*(1.-4.*pow(abs(UV.x-.5),2.));
}
void fragment(){
	vec2 uv=vec2(UV.x,1.-UV.y);
	float tick=floor(clock*16.);
	float j=hash(vec2(tick,73.));
	vec2 p=(uv-vec2(.5,0.))*vec2(18.,6.8);
	p.y+=steady?0.:.017*(j-.5);
	vec2 q=p-vec2(0.,3.4);
	float dirt=texture(grain,uv*vec2(2.6,1.)).r;
	float g=texture(grain,uv*vec2(5.,2.)+j).r;
	float v=clamp(1.-dot(q*vec2(.089,.19),q*vec2(.089,.19)),.06,1.);
	vec3 paper=mix(vec3(.086,.04,.018),vec3(.88,.49,.21),v);
	if(hunt)paper=mix(vec3(.043,.051,.053),vec3(.24,.43,.414),v);
	if(cotton)paper=mix(vec3(.22,.153,.33),vec3(.92,.65,.49),v);
	float edge=abs(p.x);
	// Film gates and a scratched optical soundtrack.
	if(edge>8.36){
		float sprocket=max(abs(edge-8.66)-.128,abs(fract(p.y*2.4)-.5)-.30);
		paper*=.06+mask(sprocket)*1.46;
	}
	float scene=hash(vec2(floor((p.x+.7)*.85),2.));
	float roof=.68+scene*1.18;
	if(p.y<roof && edge<8.29){
		vec2 cell=fract(p*vec2(4.3,3.6));
		paper*=.32+.6*step(.67,hash(floor(p*vec2(4.3,3.6))))*step(.42,cell.x)*step(.4,cell.y);
	}
	float red=smoothstep(.02,.72,shutter);
	// The extra print is unassigned. It leans over the live shadows.
	vec3 stare=vec3(0.);
	if(hunt && !cotton){
		vec2 f=q-vec2(2.25*sin(clock*.42)*(1.-red),1.55-.52*red);
		f.x+=f.y*.19+.042*sin(f.y*6.+clock);
		float head=length(f*vec2(.77,.56))-1.1-1.1*red;
		float hair=max(abs(f.x)-1.36-.67*red+.18*sin(f.x*27.+f.y),f.y);
		float shoulder=abs(f.x)*.39+f.y+1.39;
		paper*=mix(1.,.088,1.-smoothstep(-.17,.12,min(head,min(hair,shoulder))));
		vec2 e=vec2(abs(f.x)-(.52+.85*red),f.y+.13);
		float eye=abs(e.y-.18*e.x*e.x)+e.x*e.x*(.86+.84*red)-.034-.207*red;
		stare=vec3(1.46,1.08,.62)*mask(eye)*(1.-mask(length(e)-.139*red));
		stare+=vec3(.54,.15,.056)*mask(length(e+vec2(.037,.025))-.047)*red;
		float smile=abs(f.y+1.05-.46*f.x*f.x)-.014-.26*red;
		stare+=vec3(.46,.22,.08)*mask(max(smile,abs(f.x)-.69))*(.45+.4*sin(f.x*71.));
		paper*=1.-.91*fingers(q,smoothstep(.08,1.,shutter));
		paper=mix(paper,vec3(1.94,.024,.007)*(.1+paper.g*2.3),red*.86);
	}
	if(cotton && hunt){
		vec2 a=q-vec2(3.7*cos(.52*clock),1.12);
		float cat=min(length(a)-1.26,length(vec2(abs(a.x)-.87,a.y-.85))-.55);
		paper=mix(paper,vec3(.41,.14,.07),mask(cat));
		paper+=vec3(.8,.48,.2)*mask(length(vec2(abs(a.x)-.52,a.y))-.08-.12*red);
	}
	if(!cut){
		float d=player(p,stencil);
		paper=mix(paper,vec3(.2,.058,.009),.63*mask(d));
		for(int i=0;i<4;i++){
			if(figure[i].y<.1)continue;
			float body=player(p,figure[i]);
			vec3 ink=(i==owner)?vec3(.012,.01,.017):vec3(.024,.114,.148);
			paper=mix(paper,ink,mask(body));
			paper+=mask(abs(body)-.019)*vec3(.05,.49,.76);
		}
		vec3 line=mix(vec3(1.33,1.14,.91),vec3(.14,1.96,.89),develop);
		paper+=line*mask(abs(d)-.042)+.24*line*exp(-abs(d)*12.);
		if(abs(p.y-.36)<.042 && abs(p.x)<7.45)paper+=(step(p.x,14.9*develop-7.45)+.1)*vec3(.14,1.6,.92);
	}
	paper+=stare;
	float scratch=step(.984,hash(vec2(floor(uv.x*490.),floor(tick*.21))))*step(.19,g);
	float wear=.91+.066*sin(p.x*5.1+uv.y)+.036*cos(p.x*10.)+.05*sin(uv.y*805.);
	paper*=wear*(.74+.48*dirt)*(.90+.18*g);
	if(!steady)paper*=.93+.115*j;
	paper+=vec3(.115,.078,.04)*scratch;
	ALBEDO=mix(paper,paper.bgr*.24+vec3(.54,.27,.105),flash*(steady?.15:.75));
}
