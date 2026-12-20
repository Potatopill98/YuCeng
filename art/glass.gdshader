shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never;
uniform sampler2D grime: repeat_enable, filter_linear_mipmap;
uniform float elapsed = -1.;
uniform bool bridge = false;
varying float broken;
varying float pin;
varying vec2 pane;
void vertex() {
	broken=0.;
	pin=0.;
	pane=bridge?(VERTEX.zy-vec2(-55.1055,3.4515))/vec2(10.211,3.247):UV;
	if(!bridge){
		float theta=mix(-1.705,1.705,UV2.x);
		vec3 normal=vec3(sin(theta),0.,cos(theta));
		vec3 center=normal*1.051+vec3(0.,.811+UV2.y*2.419,0.);
		float shock=length((UV2-vec2(.495,.46))*vec2(1.,.733));
		float age=elapsed-shock*.137;
		pin=step(.476,abs(UV2.x-.5))+step(.467,abs(UV2.y-.5))*step(.42,COLOR.g);
		broken=smoothstep(.0,.044,age);
		float t=clamp(age-.068,.0,.775);
		if(pin<.5 && t>.0) {
			vec3 q=VERTEX-center;
			float a=(COLOR.g-.5)*t*14.;
			float b=(COLOR.b-.5)*t*17.;
			q.xy=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*q.xy;
			q.yz=mat2(vec2(cos(b),sin(b)),vec2(-sin(b),cos(b)))*q.yz;
			float lift=t*(.16+COLOR.r*1.44)-6.6*t*t;
			vec3 fall=normal*t*(1.06+1.32*COLOR.b)+vec3(.0,lift,.0);
			VERTEX=center+q+fall;
			VERTEX.y=max(.024+.011*COLOR.r,VERTEX.y);
		}
	}
}
void fragment() {
	vec2 uv=pane;
	vec3 haze=texture(grime,uv*vec2(2.7,.76)).rgb;
	vec3 fog=texture(grime,uv*vec2(6.2,3.7)).rgb;
	float dew=smoothstep(.47,.712,haze.r*.67+fog.g*.33);
	float edge=1.-abs(dot(normalize(NORMAL),normalize(VIEW)));
	float film=.099+dew*.223+edge*edge*.293;
	float scar=.0;
	float glint=.0;
	if(bridge){
		vec2 lines=fract((uv*vec2(10.21,3.247))*6.403);
		vec2 d=min(lines,1.-lines);
		float edge_aa=min(.139,max(.019,fwidth(min(d.x,d.y))*.7));
		float grid=1.-smoothstep(.03-edge_aa,.03+edge_aa,min(d.x,d.y));
		film=.103+.129*dew+grid*.084;
	} else {
		float rim=1.-smoothstep(.0,.153,min(uv.y,1.-uv.y));
		// Residue rises on one side of the vessel. Keep one upper
		// patch of clear glass; the centre silhouette never reads as a portrait.
		float residue=uv.y+.211*(haze.r-.5)+.069*(fog.g-.5)+(.5-uv.x)*.428;
		float silt=1.-smoothstep(.318,.622,residue);
		float wisp=1.-smoothstep(.039,.162,abs(residue-.533));
		float streak=smoothstep(.31,.683, .49*haze.g+.51*fog.r);
		film+=rim*.176+silt*(.519+.198*streak)+.152*wisp;
		film+=.181*smoothstep(.714,.91,residue)*(.62+.54*streak);
		// Condensation drains from the top gasket. Interrupt each runnel,
		// then fade the reflection before the first shards separate.
		float intact=1.-smoothstep(.0,.085,elapsed);
		vec2 trail=vec2(uv.x*17.+.015*haze.b+.006*fog.r,uv.y*1.38);
		vec2 runs=texture(grime,trail).rg;
		float streaks=smoothstep(.57,.73,runs.x)*smoothstep(.33,.59,runs.y);
		float bead=length((fract(uv*vec2(86.,44.)+.26*fog.rg)-.5)*vec2(1.,1.44));
		float aa=min(.14,fwidth(bead));
		float drops=(1.-smoothstep(.078,.13+aa,bead))*smoothstep(.53,.63,fog.b);
		float sheen=dot(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL),normalize(vec3(.82,.10,.57)));
		float strip=smoothstep(.993,1.,sheen+.003*(haze.b-.5));
		glint=intact*(.31*strip+.16*streaks+.39*drops+.086*wisp);
		film+=intact*(.082*streaks+.29*drops+.084*strip-.083*wisp);
		float cut=1.-smoothstep(.013,.113,COLOR.a);
		scar=cut*broken;
		float fading=1.-smoothstep(.47,.799,elapsed);
		film=(film+scar*.432)*(pin>.5?1.:fading);
	}
	vec3 shade=vec3(.238,.476,.463)+vec3(.176,.191,.179)*dew+glint*vec3(.78,1.,.97);
	ALBEDO=mix(shade,vec3(.853,.932,.863),scar*.95);
	ALPHA=clamp(film,.0,.907);
}
