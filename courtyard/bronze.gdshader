shader_type spatial;
uniform sampler2D wear : repeat_enable, filter_linear_mipmap;
uniform sampler2D oxide : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D relief : hint_normal, repeat_enable, filter_linear_mipmap;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
	vec2 uv=vec2(atan(p.x,p.z)*.159155,p.y);
	vec2 grad=vec2(fwidth(p.x)+fwidth(p.z),fwidth(p.y));
	vec2 st=vec2(uv.x,uv.y*1.15);
	float fine=texture(wear,st*vec2(5.,4.)).r;
	float grit=texture(wear,st+vec2(.67,.12)).r;
	vec3 rust=texture(oxide,st).rgb;
	float age=smoothstep(.44,.73,grit*.76+fine*.36+.09*sin(uv.x*151.));
	float edge=1.-smoothstep(.001,.005+grad.y,min(min(abs(p.y+.483),abs(p.y+.462)),abs(p.y+.196)));
	float rope=step(.35,COLOR.a);
	vec3 alloy=pow(COLOR.rgb,vec3(2.2));
	alloy*=.56+rust.r*.78+fine*.48;
	alloy=mix(alloy,vec3(.036,.073,.062),age*.87*(1.-rope));
	alloy=mix(alloy,vec3(.56,.298,.086),edge*.82);
	ALBEDO=alloy;
	ROUGHNESS=clamp(.29+age*.46-.11*edge+.33*rope,.21,.92);
	METALLIC=mix(.81,.27,age)*(1.-rope);
	NORMAL_MAP=texture(relief,st).rgb;
	NORMAL_MAP_DEPTH=.36+age*.47;
	// A broad reflected sky strip for the yard's reflection-disabled environment.
	float band=pow(max(dot(reflect(-VIEW,NORMAL),normalize(vec3(-.42,.77,.34))),0.),5.);
	EMISSION=alloy*(.12+band*.93*(1.-age))*(1.-rope);
}
