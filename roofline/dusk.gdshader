shader_type sky;
// The last horizon band never moves. No temporal jitter, sky scroll or pulses.
uniform sampler2D grain: repeat_enable, filter_linear_mipmap;

void sky() {
	vec3 v=normalize(EYEDIR);
	float high=smoothstep(0.0,.57,v.y);
	vec3 band=mix(vec3(.50,.283,.176),vec3(.169,.227,.304),smoothstep(-.051,.143,v.y));
	vec3 colour=mix(band,vec3(.029,.067,.118),high);
	vec3 sun=normalize(vec3(.627,.043,-.779));
	float separation=length(v-sun);
	vec2 q=v.xz/max(.07,v.y+.123);
	vec3 sheet=textureLod(grain,q*vec2(.121,.342),1.23).bgr;
	float alto=textureLod(grain,q*vec2(.043,.192),2.0).r;
	float cloud=smoothstep(.313,.692,sheet.g*.36+alto*.64+sheet.b*.08);
	float ceiling=smoothstep(-.008,.132,v.y)*(1.-smoothstep(.68,.989,v.y));
	colour=mix(colour,vec3(.09,.118,.166),cloud*ceiling*.68);
	colour+=vec3(.09,.064,.034)*ceiling*smoothstep(.543,.74,sheet.r*.4+alto*.6);
	colour+=vec3(.383,.157,.051)*pow(max(0.,dot(v,sun)),13.71);
	colour+=vec3(.427,.279,.157)*(1.-smoothstep(.038,.0394,separation));
	COLOR=mix(vec3(.021,.038,.064),colour,smoothstep(-.57,-.002,v.y));
}
