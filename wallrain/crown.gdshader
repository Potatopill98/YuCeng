shader_type spatial;
render_mode world_vertex_coords,unshaded,cull_disabled,depth_draw_never,blend_mix;
uniform vec3 point_0;
uniform vec3 point_1;
uniform vec3 point_2;
uniform float clock;
varying float brightness;
void vertex(){
	vec3 o=INSTANCE_CUSTOM.x<.5?point_0:(INSTANCE_CUSTOM.x<1.5?point_1:point_2);
	float t=fract(clock*(1.23+1.846*INSTANCE_CUSTOM.z)+INSTANCE_CUSTOM.y);
	float polar=6.283185*INSTANCE_CUSTOM.w;
	float radius=t*(.149+.486*INSTANCE_CUSTOM.z);
	float height=4.*t*(1.-t)*(.096+.379*INSTANCE_CUSTOM.y);
	bool blocked=o.y>.0;
	vec3 jump=vec3((cos(polar)-.326)*radius,height,sin(polar)*radius);
	if(blocked)jump=vec3(height+.074,-.431*t,jump.z);
	vec3 q=o+jump;
	float wid=.019+.035*INSTANCE_CUSTOM.z;
	vec3 crosswise=normalize(cross(vec3(0.,1.,0.),CAMERA_POSITION_WORLD-q));
	VERTEX=q+crosswise*(UV.x-.5)*wid+vec3(0.,(UV.y-.5)*wid*1.9,0.);
	brightness=(1.-smoothstep(.55,1.,t))*(.442+.379*INSTANCE_CUSTOM.y);
}
void fragment(){
	ALBEDO=vec3(.671,.839,.932);
	ALPHA=brightness*(1.-smoothstep(.16,.5,length(UV-.5)));
}
