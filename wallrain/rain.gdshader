shader_type spatial;
render_mode world_vertex_coords, unshaded, cull_disabled, depth_draw_never, blend_mix;
// Streaks move in world space. A fixed seed determines every ribbon in a shower.
// The same canopy transform that moves the slab clips all covered fragments.
uniform float clock=0.;
uniform float cover=-1.98;
uniform vec2 hinge=vec2(0.,1.);
varying float intensity;
varying float sideways;
void vertex(){
	vec3 point=MODEL_MATRIX[3].xyz;
	float zone=INSTANCE_CUSTOM.w;
	float f=fract(clock*INSTANCE_CUSTOM.y+INSTANCE_CUSTOM.x);
	float size=INSTANCE_CUSTOM.z;
	float power=1.;
	vec3 axis=vec3(.025,-1.,.037);
	float length_rain=3.275;
	if(zone>1.5){
		axis=vec3(-1.,-.065,.014);
		length_rain=8.07;
		float dx=2.569-(point.x-f*length_rain);
		float dy=2.892-(point.y-.065*f*length_rain);
		if(dy<2.737*hinge.x && dx*hinge.x>dy*hinge.y)power=0.;
	}else if(zone>.5){
		length_rain=3.82;
		if(abs(point.x-cover)<1.904)length_rain=.803;
	}
	point+=axis*(f*length_rain);
	vec3 across=normalize(cross(axis,CAMERA_POSITION_WORLD-point)+vec3(.00001));
	float dist=length(CAMERA_POSITION_WORLD-point);
	float width=clamp(dist*.00165,.0046,.018);
	float edge=smoothstep(.015,.131,f)*(1.-smoothstep(.885,.998,f));
	power*=edge*smoothstep(.22,1.57,dist)*(1.-smoothstep(14.,23.,dist));
	VERTEX=point+power*(across*(UV.x-.5)*width+axis*(UV.y-.5)*size);
	intensity=power*(.31+.52*INSTANCE_CUSTOM.x);
	sideways=step(1.5,zone);
}
void fragment(){
	ALBEDO=mix(vec3(.58,.72,.74),vec3(.66,.81,.84),sideways);
	if(OUTPUT_IS_SRGB)ALBEDO=pow(ALBEDO,vec3(.4545));
	ALPHA=.59*intensity*smoothstep(.0,.62,UV.y)*(1.-smoothstep(.79,1.,UV.y));
}
