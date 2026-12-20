shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec3 p;
varying vec3 axis;
void vertex() {
	// Batch local coordinates stay welded to a moving lift or weight.
	p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	axis=abs(normalize(MODEL_NORMAL_MATRIX*NORMAL));
}
void fragment() {
	vec2 q=axis.y>.65?p.xz:(axis.x>.65?p.zy:p.xy);
	vec2 size=vec2(1.27,.635);
	vec2 cell=(.5-abs(fract(q/size)-.5))*size;
	vec2 px=max(fwidth(q),vec2(.0005));
	vec4 damp=texture(grain,q*vec2(.19,.075));
	vec4 speck=texture(grain,q*.509);
	float rust=smoothstep(.52,.88,damp.g*.62+speck.b*.38);
	// Stock, signal paint and fixtures use the same cheap texture field.
	vec3 base=COLOR.rgb;
	float pass=COLOR.a;
	vec3 diffuse=base*(.78+.26*speck.g+.12*damp.b);
	float roughness=.68;
	float reflection=.04;
	if (pass<.25) {
		float line=max(1.-smoothstep(.002,.012+px.x,cell.x),1.-smoothstep(.002,.012+px.y,cell.y));
		float bolt=1.-smoothstep(.009,.024+px.x,length(cell-vec2(.061)));
		line*=1.-smoothstep(.025,.08,max(px.x,px.y));
		float pools=smoothstep(.48,.68,damp.r*.8+speck.b*.2);
		diffuse*=1.-line*.52-bolt*.28-.18*pools;
		roughness=mix(.76,.33,pools);
		reflection+=pools*.12;
	} else if (pass<.55) {
		float streak=smoothstep(.51,.76,damp.g*.74+speck.r*.26);
		float bay=min(cell.x,cell.y);
		diffuse*=.82+.15*smoothstep(.0,.023,bay)-streak*.21;
		roughness=.84;
	} else {
		diffuse*=mix(vec3(1.),vec3(.95,.72,.49),rust*.49);
		roughness=.51+.29*rust;
	}
	vec3 paint=OUTPUT_IS_SRGB?diffuse:pow(max(diffuse,vec3(.001)),vec3(2.2));
	ALBEDO=paint;
	ROUGHNESS=roughness;
	METALLIC=pass>.55?.27:.056;
	EMISSION=paint*reflection;
}
