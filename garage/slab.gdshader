shader_type spatial;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap_anisotropic;
uniform float water = 1.;
varying vec3 wp;

void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

float tread(vec2 p){
	float wheel=abs(abs(p.x)-.74);
	float ridges=abs(fract((p.y+abs(p.x)*.52)*9.)-.5);
	float grooves=abs(fract((p.x+.01)*23.)-.5);
	float d=max(.002,fwidth(wheel));
	return (1.-smoothstep(.087-d,.098+d,wheel))*
		(.42+.4*smoothstep(.13,.21,ridges)+.18*smoothstep(.08,.16,grooves));
}

void fragment(){
	vec2 p=wp.xz;
	vec4 a=texture(grain,p*.067);
	vec4 b=texture(grain,p*.32);
	vec4 c=texture(grain,p*1.79);
	vec2 cell=abs(fract(p/4.+.5)-.5)*4.;
	float joint=smoothstep(.0,.018,min(cell.x,cell.y));
	float f=a.r*.53+a.g*.21+b.r*.20+c.b*.06;
	float pool=1.-smoothstep(1.,4.,length((p-vec2(-14.,-5.))*vec2(.56,1.)));
	float wet=smoothstep(.534,.553,f+.16*pool*water);
	float stain=smoothstep(.39,.64,b.g*.62+a.g*.38);
	vec3 paint=vec3(.152,.165,.161)*(.56+.54*b.a+.31*c.b+.21*a.g-.31*stain);
	paint*=mix(.4,1.,joint);
	// Continuous tyre tracks, turning west out of the wash bay.
	float mark=0.;
	if(p.y>2. && p.y<9.) mark=tread(p-vec2(19.,0.));
	if(p.y<2. && p.x>16.) mark=tread(vec2(length(p-vec2(16.,2.))-3.,p.x-p.y));
	if(p.x<=16. && p.x>=-11.) mark=tread(p.yx+vec2(1.,0.));
	if(p.x< -11. && p.y> -4.) mark=tread(vec2(length(p-vec2(-11.,-4.))-3.,p.x-p.y));
	if(p.y<=-4. && p.y> -11.) mark=tread(p+vec2(14.,0.));
	float shadow=mix(.48,1.,smoothstep(0.,.86,min(29.-abs(p.x),28.-abs(p.y))));
	ALBEDO=paint*(1.-wet*.44)*(1.-mark*.78)*shadow;
	ROUGHNESS=mix(.57+.26*b.b,.135,wet);
	SPECULAR=.5;
	// A broken reflection of the strip-light grid through the film of water.
	vec3 ray=reflect(normalize(wp-CAMERA_POSITION_WORLD),vec3(0.,1.,0.));
	vec2 reflected=p+ray.xz*(3.23/max(.05,ray.y))+(c.rg-.5)*.24;
	vec2 q=abs(mod(reflected+vec2(4.,4.),8.)-4.);
	float strip=exp(-q.x*q.x*2.9-q.y*q.y*26.);
	float spill=exp(-q.x*q.x*.54-q.y*q.y*2.);
	float fresnel=pow(1.-max(0.,ray.y),3.);
	EMISSION=vec3(.64,.85,.81)*(strip*.75+spill*.08)*(.06+wet*.9)*fresnel*(1.-mark*.8);
	NORMAL=normalize(NORMAL+vec3((c.rg-.5)*mix(.12,.018,wet),0.));
}
