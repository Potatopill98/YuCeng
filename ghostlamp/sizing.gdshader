shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain: repeat_enable, filter_linear_mipmap;
uniform vec3 bulb;
uniform float truck;
uniform vec4 holes; // left centre, right centre, half opening, half depth
uniform vec2 caps;
uniform vec2 cells;
uniform vec3 low_lamp;
uniform float volts=1.;
varying vec3 p;
varying vec3 ax;
varying vec3 local;
float hash(vec2 q){
	vec3 h=fract(q.xyx*vec3(.1415,.1634,.2175));
	h+=dot(h,h.yzx+37.79);
	return fract((h.x+h.y)*h.z);
}
float zone(vec2 q,vec2 halfsizes,float falloff){
	return 1.-smoothstep(0.,falloff,length(max(abs(q)-halfsizes,vec2(0.))));
}
float opening(vec2 v,float spread){
	float gap=min(abs(v.x-holes.x),abs(v.x-holes.y))-holes.z;
	float uy=max(caps.x-v.y,v.y-caps.y);
	float edge=max(gap,uy);
	float chimney=zone(v-vec2(-2.0585,3.135),vec2(.3785,.325),spread);
	float rise=zone(v-vec2(.4205,2.943),vec2(1.3945,.132),spread);
	float plate=zone(v-vec2(0.,(caps.x+2.81)*.5),vec2(2.85,(2.81-caps.x)*.5),spread);
	float slot=1.-smoothstep(-spread,spread,edge);
	return 1.-clamp(plate*(1.-slot)+chimney+rise,0.,1.);
}
float pass(vec3 pos,float spread){
	vec2 v=(bulb.xy-pos.xy)/max(.025,bulb.z-pos.z);
	vec2 centre=bulb.xy-v*(bulb.z-truck);
	return min(opening(centre+v*holes.w,spread),opening(centre-v*holes.w,spread));
}
void vertex(){
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	ax=abs(normalize(MODEL_NORMAL_MATRIX*NORMAL));
	local=VERTEX;
}
void fragment(){
	vec2 q=ax.y>.65?p.xz:(ax.x>.65?p.zy:p.xy);
	vec2 pix=fwidth(q);
	float aa=max(pix.x,pix.y);
	vec4 n=texture(grain,q*vec2(.55,.351));
	vec4 broad=texture(grain,q*vec2(.114,.163));
	float fine=1.-smoothstep(.004,.032,aa);
	float mat=COLOR.a;
	vec3 c=COLOR.rgb*(.752+.34*n.g+.153*broad.b);
	float rough=.706;
	float shine=.42;
	float steel=.016;
	float soft=.077;
	vec3 paint=vec3(0.);
	if(mat<.13){
		// Staggered timber floor and pin heads, darker ends and aged shellac.
		vec2 strip=vec2(q.x/2.918+hash(vec2(floor(q.y/.197),2.)),q.y/.197);
		vec2 border=.5-abs(fract(strip)-.5);
		float seam=1.-smoothstep(.0004,.004+aa*.55,min(border.x*2.918,border.y*.197));
		float nail=1.-smoothstep(.004,.011+aa,length((border-vec2(.014,.195))*vec2(2.918,.197)));
		float grain_x=texture(grain,q*vec2(.256,5.9)).g;
		float rubbed=smoothstep(.184,.701,grain_x*.421+broad.r*.579);
		c*=.78+.26*grain_x+.26*hash(floor(strip))-(.336*seam+.314*nail)*fine;
		float shade=.6*smoothstep(6.173,7.31,abs(p.x));
		shade+=.49*zone(p.xz-vec2(0.,4.127),vec2(1.082,.366),.46);
		shade+=.57*zone(p.xz-low_lamp.xz,vec2(.21,.23),.375);
		shade+=.61*zone(p.xz-vec2(4.502,-8.636),vec2(.248,.239),.353);
		shade+=.65*zone(p.xz-vec2(.0,truck),vec2(2.71,.28),.45);
		shade+=.43*zone(p.xz-vec2(.0,-3.46),vec2(3.14,.19),.33);
		c*=1.-min(.793,shade);
		rough=.542-.234*rubbed;
		vec3 refl=reflect(normalize(p-CAMERA_POSITION_WORLD),vec3(0.,1.,0.));
		vec2 lampprint=p.xz+refl.xz*bulb.y/max(.15,refl.y)-bulb.xz;
		float wick=1.-smoothstep(.01,1.34,length(lampprint*vec2(1.,.47)+(n.rg-.51)*.468));
		paint+=vec3(.134,.064,.018)*wick*rubbed;
		vec2 aisle=p.xz-vec2(4.71,-.47);
		float blue=zone(aisle,vec2(.596,2.881),.798);
		paint+=vec3(.012,.039,.051)*blue*(.21+rubbed);
		if(p.z<truck-.15 && p.z> -3.27 && abs(p.x)<3.49){
			float line=pass(p,.026+aa*.53);
			float spot=1.-smoothstep(1.73,3.23,length((p.xz-vec2(bulb.x*.19,-3.26))*vec2(1.,1.58)));
			paint+=vec3(.293,.118,.038)*line*spot*(.31+.88*rubbed)*(.66+.58*grain_x);
		}
	}else if(mat<.24){
		float stains=smoothstep(.561,.81,broad.g*.46+n.b*.54);
		c*=1.-.177*stains-.34*smoothstep(3.32,6.3,p.y)-.446*(1.-smoothstep(.03,.61,p.y+.22*(n.r-.5)));
		rough=.894;
	}else if(mat<.30){
		float r=texture(grain,vec2(q.x*.38,q.y*3.71)).b;
		c*=.767+.419*r+.058*sin(q.y*81.+n.g*4.45)*fine;
		rough=.615-.193*r;
	}else if(mat<.37){
		// Painted tenement panels: stencil block walls, a hot lamp just below the cornice.
		vec2 b=vec2(p.x/.372+floor(p.y/.156)*.5,p.y/.156);
		vec2 edge=.5-abs(fract(b)-.5);
		float chip=smoothstep(.652,.78,n.b*.67+broad.r*.33);
		c*=.89+.126*hash(floor(b))-.232*chip-.138*(1.-smoothstep(.004,.057+aa*2.,min(edge.x,edge.y)))*fine;
		float pool=1.-smoothstep(.28,2.66,length((p.xy-vec2(bulb.x*.694,1.893+truck*.285))*vec2(.88,1.06)));
		paint+=c*vec3(.386,.166,.061)*pool*(.69+.52*n.b);
		rough=.788;
	}else if(mat<.447){
		// Aged velvet, directional nap over the corrugation geometry.
		float sheen=pow(max(.0,1.-max(.0,dot(VIEW,NORMAL))),1.83);
		float ridges=.84+.1*sin(q.x*34.11+p.y*.25)+.033*sin(q.x*68.22);
		c*=ridges*(.881+.22*n.g);
		paint+=c*vec3(.071,.012,.012)*(.34+1.23*sheen)*(.33+.68*smoothstep(.0,.927,p.y));
		rough=.946;
		shine=.138;
		soft=.043;
	}else if(mat<.571){
		float oxide=smoothstep(.493,.76,broad.g*.55+n.b*.45);
		c=mix(c,c*vec3(.675,.42,.267),oxide*.688);
		steel=.73-.41*oxide;
		rough=.234+.412*oxide;
		soft=.108;
	}else if(mat<.659){
		float hem=1.-smoothstep(.021,.12+aa*4.,abs(fract(q.y*15.)-.5));
		c*=.794+.36*n.g+.071*hem*fine;
		rough=.86;shine=.151;soft=.052;
	}else if(mat<.738){
		float loss=smoothstep(.629,.812,n.r*.653+broad.g*.347);
		c*=1.-.384*loss;
		rough=.317+.337*loss;
		soft=.305;
	}else if(mat<.86){
		c*=.92+.19*texture(grain,q*2.37).r;
		steel=.134;
		rough=.46+.191*broad.r;
	}else if(mat<.914){
		// The projected light on the muslin is clipped by the two faces of the moving flat.
		float thread=.773+.33*n.g+.059*cos(q.x*16.+p.y*.28);
		float pool=1.-smoothstep(.716,1.133,length((p.xy-vec2(.29*bulb.x,1.32))*vec2(.31,.353)));
		float light=pass(p,.016+aa*.632);
		paint+=vec3(.793,.442,.174)*(.05+.95*light)*pool*thread;
		c*=thread;
		rough=.964;
	}else if(mat<.941){
		float cell=p.x<0.?cells.x:cells.y;
		paint+=vec3(.977,.623,.219)*cell;
		soft=.184;
	}else if(mat<.972){
		paint+=vec3(1.24,.651,.232)*volts;
		soft=.02;
	}else{
		paint+=vec3(1.41,.929,.49);
	}
	vec3 ink=OUTPUT_IS_SRGB?c:pow(max(c,vec3(.001)),vec3(2.2));
	ALBEDO=ink;
	SPECULAR=shine;
	ROUGHNESS=rough;
	METALLIC=steel;
	EMISSION=ink*soft+paint;
}
