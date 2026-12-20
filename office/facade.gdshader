shader_type spatial;
render_mode diffuse_burley;
uniform sampler2D render_coat : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D grime : repeat_enable, filter_linear_mipmap;
uniform float night=1.;
varying vec3 pos;
varying vec3 normal_ws;
varying vec3 local;
varying vec3 camera_ray;
void vertex(){
	pos=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_ws=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	local=VERTEX;
	camera_ray=normalize(CAMERA_POSITION_WORLD-pos);
}
float gridline(float x,float w){
	return 1.-smoothstep(w,w+min(.074,fwidth(x)*.61),abs(fract(x+.5)-.5));
}
void fragment(){
	float kind=round(COLOR.a*10.);
	vec3 n=normal_ws;
	float facing=abs(n.z)>.71?1.:0.;
	vec2 uv=abs(n.y)>.55 ? pos.xz : vec2(mix(pos.z,pos.x,facing),pos.y);
	vec3 base=pow(COLOR.rgb,vec3(2.2));
	float damp=texture(grime,uv*vec2(.37,.063)).r;
	vec3 cement=texture(render_coat,uv*.194).rgb;
	float course=fract(local.y/3.);
	float stain=(1.-smoothstep(.04,.42,course))*.41+(.45-smoothstep(.1,.76,1.-course))*.19;
	float soot=clamp(.89+.97*cement.r-.5*damp-stain,.26,1.31);
	vec3 lit=vec3(0.);
	float sky=.56+.36*max(dot(n,normalize(vec3(-.36,.79,-.52))),0.)+.08*n.y;
	if(kind<.5){
		float grout=max(gridline(uv.x*2.36,.016),gridline(uv.y*5.,.031));
		base*=soot*(.98-.28*grout*(1.-smoothstep(.32,.72,fwidth(uv.x)*3.)));
	}else if(kind==2. || kind==3.){
		// Parallax behind the near frame. Each pane is part of the facade,
		// including dark rooms, without a transparent or emissive light pass.
		vec2 q=UV;
		float seed=fract(sin(dot(floor(vec2(local.x/3.64+.5,local.y/3.)),vec2(17.18,47.47)))*171.6);
		vec2 inside=q+vec2(dot(camera_ray,cross(vec3(0.,1.,0.),n)),camera_ray.y)*.16;
		float blind=step(.46,seed)*smoothstep(.11,.65,inside.y);
		float curtain=smoothstep(.18+seed*.08,.24+seed*.08,abs(inside.x-.51));
		float folds=.6+.19*cos(inside.x*45.+seed*10.);
		float room=(1.-.79*blind)*mix(.9,folds*.49,curtain);
		float frame=max(gridline(q.x*3.,.043),gridline(q.y*1.34,.023));
		float edge=smoothstep(.0,.12,min(min(q.x,1.-q.x),min(q.y,1.-q.y)));
		float lamp=kind==2.?1.:0.;
		lit=mix(vec3(1.,.554,.233),vec3(.53,.774,.799),step(.72,seed))*lamp*room*edge*(.21+night*.61)*(.49+seed);
		base=mix(vec3(.043,.058,.069)*room,vec3(.173,.161,.127),lamp);
		base+=vec3(.047,.064,.082)*(.45+.55*inside.y)*(1.-lamp);
		base=mix(base,vec3(.147,.158,.151),frame);
		lit*=1.-frame;
	}else if(kind==5.){
		float r=length((UV-vec2(.37,.5))*vec2(1.58,1.));
		base*=mix(.13+.11*cos(r*91.),.82,smoothstep(.36,.43,r));
	}else if(kind==6.){
		base*=.59+.39*gridline(UV.y*6.,.16);
	}else{
		base*=.66+.44*soot;
	}
	float floor_light=.32+.68*smoothstep(.4,15.,local.y);
	float overhang=smoothstep(2.13,2.96,course*3.);
	float ao=1.-.41*overhang*(1.-abs(n.y));
	if(kind==4. && n.y<-.1)ao*=.37;
	base*=ao;
	ALBEDO=base*mix(.73,.27,night)*sky;
	ROUGHNESS=.86;
	SPECULAR=.12;
	EMISSION=lit+base*night*vec3(.094,.159,.204)*sky*floor_light;
}
