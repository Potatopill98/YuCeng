shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, depth_test_disabled, fog_disabled;
uniform sampler2D depth_tex : hint_depth_texture, repeat_disable, filter_nearest;
uniform float intensity = 1.;
varying vec3 point;
varying vec3 eye;

void vertex(){
	point=VERTEX;
	eye=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz;
}

void fragment(){
	float depth=texture(depth_tex,SCREEN_UV).r;
	vec4 view=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,depth,1.);
	vec3 ray=point-eye;
	float ray_length=length(ray);
	vec3 dir=ray/max(.0001,ray_length);
	float far_t=min(length(view.xyz)/max(.0001,view.w),ray_length);
	vec3 edge=(-sign(dir)*vec3(2.8,1.28,7.)-eye)/(dir+vec3(.00001));
	float near_t=max(0.,max(edge.x,max(edge.y,edge.z)));
	// No haze is visible if opaque geometry ends the ray before the box.
	if(far_t<=near_t) discard;
	float step_size=(far_t-near_t)/12.;
	vec3 step_ray=dir*step_size;
	vec3 p=eye+dir*(near_t+.5*step_size);
	float glow=0.;
	for(int i=0;i<12;i++){
		float z=7.-p.z;
		vec2 offset=vec2(abs(p.x)-.67,p.y+z*.06);
		float radius=.1+.16*z;
		float s=dot(offset,offset*vec2(1.,2.5))/(radius*radius);
		float falloff=max(0.,1.-z/14.);
		glow+=max(0.,1.-s)*falloff*falloff;
		p+=step_ray;
	}
	ALBEDO=vec3(1.,.88,.62)*glow*step_size*.082*intensity;
	ALPHA=1.;
}
