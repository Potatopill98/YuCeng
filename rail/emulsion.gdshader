shader_type spatial;
// Two rectangles share one material; no extra lights or shadow passes.
// Distance and width use the host's physical units, not camera projection.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float center;
uniform float shade;
uniform float winding;
uniform float exposing;
uniform float softness;
uniform float fringe;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 station;

void vertex() {
	station=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}

void fragment() {
	float x=abs(station.x);
	float gap=abs(station.y-center);
	float distance_to_edge=gap-shade;
	float aa=max(.009,fwidth(gap));
	float in_roll=1.-smoothstep(-aa,aa,distance_to_edge);
	float paper=texture(grain,station*.41).g;
	// Rectangular negative perforations on the two edges, with a hairline
	// inside each one. The brass tactile paving stays readable in the middle.
	float teeth=abs(fract(x*3.)-.5);
	float tooth=(1.-smoothstep(.208,.268,teeth))*(1.-smoothstep(.045,.045+aa,abs(distance_to_edge+.126)));
	float line=(1.-smoothstep(.009,.009+aa,abs(distance_to_edge+.245)));
	float trim=(1.-smoothstep(.011,.011+aa,abs(distance_to_edge+.039)));
	float edge=max(trim,max(line*.73,tooth));
	vec3 cream=vec3(.71,.57,.30);
	vec3 ice=vec3(.14,.64,.53);
	vec3 film=mix(cream,ice,fringe);
	float bars=1.-smoothstep(.16,.34,abs(fract((x+gap)*1.24)-.5));
	float rim=1.-smoothstep(0.,.06,min(UV.x,1.-UV.x));
	float beam=.32+.68*max(rim,max(.6*bars,.44*paper));
	vec3 warning=vec3(.80,.32,.032);
	vec3 hot=mix(vec3(.66,.065,.031),vec3(.50,.218,.051),softness);
	float strength=max(winding*.5,exposing);
	vec3 light=mix(warning,hot,exposing)*(.69+.31*paper);
	float shade_alpha=max(edge*.90,.054*in_roll);
	ALBEDO=mix(light,film*(.76+.36*paper),in_roll);
	ALPHA=mix(beam*strength*(.47-.13*softness),shade_alpha,in_roll);
}
