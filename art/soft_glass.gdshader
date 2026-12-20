shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
// Variant for reduced motion only. In particular there is no VERTEX write:
// the same original baked triangle fans stay on the tank throughout.
uniform sampler2D grime: repeat_enable, filter_linear_mipmap;
uniform float elapsed = -1.;
varying float broken;
void vertex() {
	float shock=length((UV2-vec2(.495,.46))*vec2(1.,.733));
	broken=smoothstep(.004,.176,elapsed-shock*.137);
}
void fragment() {
	vec2 uv=UV;
	vec3 haze=texture(grime,uv*vec2(2.7,.76)).rgb;
	vec3 fog=texture(grime,uv*vec2(6.2,3.7)).rgb;
	float dew=smoothstep(.47,.712,haze.r*.67+fog.g*.33);
	float edge=1.-abs(dot(normalize(NORMAL),normalize(VIEW)));
	float film=.099+dew*.223+edge*edge*.293;
	float rim=1.-smoothstep(.0,.153,min(uv.y,1.-uv.y));
	float residue=uv.y+.211*(haze.r-.5)+.069*(fog.g-.5)+(.5-uv.x)*.428;
	float silt=1.-smoothstep(.318,.622,residue);
	float wisp=1.-smoothstep(.039,.162,abs(residue-.533));
	float streak=smoothstep(.31,.683, .49*haze.g+.51*fog.r);
	film+=rim*.176+silt*(.519+.198*streak)+.152*wisp;
	film+=.181*smoothstep(.714,.91,residue)*(.62+.54*streak);
	// Cover the 0.307 s handoff with local condensate, then dissipate.
	float scar=(1.-smoothstep(.003,.069,COLOR.a))*broken*.37;
	float mist=smoothstep(.055,.289,elapsed)*(1.-smoothstep(.336,.704,elapsed));
	float thaw=smoothstep(.213,.774,elapsed);
	film=mix((film+scar*.216)*mix(1.,.032+rim*.72,thaw),.905,mist);
	vec3 shade=vec3(.238,.476,.463)+vec3(.176,.191,.179)*dew;
	shade=mix(shade,vec3(.128,.281,.278),mist*.58);
	ALBEDO=mix(shade,vec3(.853,.932,.863),scar*.95);
	ALPHA=clamp(film,.0,.907);
}
