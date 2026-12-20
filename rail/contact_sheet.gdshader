shader_type spatial;
render_mode unshaded, cull_disabled;
// One sheet of 26 tickets, raised only by the waiting-room queue.
uniform float close_up;
float digit(vec2 p,int bits) {
	// Seven segments in the station's mechanical counter type.
	vec2 u=vec2(abs(p.x),abs(p.y));
	float d=1.;
	int mask=1;
	if (u.y<.15) mask=64;
	else if (p.y>.15) mask=8;
	if ((bits & mask)!=0) d=min(d,max(u.x-.09,abs(u.y-(mask==64 ? 0. : .30))-.023));
	if (p.x>0.) mask=(p.y<0.) ? 2 : 4;
	else mask=(p.y<0.) ? 32 : 16;
	if ((bits & mask)!=0) d=min(d,max(abs(u.x-.092)-.023,abs(u.y-.15)-.122));
	return 1.-smoothstep(-.005,.013,d);
}
void fragment(){
	vec2 q=UV-.5;
	float ink=digit(q+vec2(.267,0.),63);
	ink+=digit(q,102);
	ink+=digit(q-vec2(.267,0.),7);
	ink+=smoothstep(.395,.408,abs(q.x))*step(.5,fract(UV.y*8.));
	vec3 paper=mix(vec3(.34,.206,.109),vec3(.76,.636,.371),close_up);
	ALBEDO=mix(paper,vec3(.042,.012,.005),min(1.,ink));
}
