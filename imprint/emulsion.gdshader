shader_type spatial;
render_mode unshaded;
uniform sampler2D plan : filter_nearest, repeat_disable;
uniform float registration=0.;
uniform float exposure=0.;
uniform float seated=0.;
uniform bool table=false;

float band(float a,float width,float f) {
	return 1.0-smoothstep(width-f,width+f,abs(a));
}

void fragment() {
	vec2 q=(UV-vec2(.055,.083))/vec2(.89,.834);
	vec2 px=max(fwidth(q),vec2(.0015));
	float strip=q.x+registration;
	vec2 m=vec2(fract(strip),q.y);
	bool outside=any(lessThan(q,vec2(0.)))||any(greaterThan(q,vec2(1.)));
	// Both billboards read through the same aperture, no second camera.
	float ink=texture(plan,vec2(strip*.5,q.y)).r;
	float wall=min(min(m.x,1.-m.x),min(m.y*.625,(1.-m.y)*.625));
	vec2 grid=(.5-abs(fract(m*vec2(8.,5.))-.5))/vec2(8.,5.);
	float lines=max(band(grid.x,.0018,px.x*.5),band(grid.y,.003,px.y*.5));
	float fog=max(0.,1.0-abs(q.y-exposure)*9.0);
	vec3 track=vec3(.83,.72,.47);
	vec3 color=mix(vec3(.035,.125,.134),track,ink);
	color=mix(color,vec3(.41,.52,.41),lines*.42);
	color=mix(color,vec3(.89,.72,.39),band(wall,.008,px.x*.6));
	// Contact mask origin mark. Inset dots show the selected negative even in grey.
	float seal1=length((m-vec2(.068,.114))*vec2(1.,.625));
	float seal2=length((m-vec2(.146,.114))*vec2(1.,.625));
	float seal=band(seal1,.027,px.x)+float(strip>=1.)*band(seal2,.027,px.x);
	color=mix(color,vec3(.99,.96,.87),seal);
	if(outside) {
		color=vec3(.072,.058,.037);
		if(abs(UV.y-.50)>.427 && abs(fract(strip*15.)-.5)<.26 && abs(UV.y-.50)<.48)
			color=vec3(.71,.62,.44);
	}
	// A metal pointer and a register notch line up. Neither depends on hue.
	float cut=band(abs(m.x-.5),max(0.,(.113-UV.y)*.50),px.x*.5)*float(UV.y<.11);
	float pin=band(UV.x-.50,.017,px.x*.5)*float(UV.y>.887);
	color=mix(color,vec3(.99),max(cut,pin));
	if(exposure>0.)color+=vec3(.086,.096,.053)*fog;
	if(table) color*=.96+seated*.10;
	ALBEDO=OUTPUT_IS_SRGB?color:pow(color,vec3(2.2));
}
