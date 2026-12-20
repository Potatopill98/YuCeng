shader_type canvas_item;
render_mode unshaded;
uniform sampler2D scene : hint_screen_texture, filter_linear, repeat_disable;
uniform float phase;
uniform float depth;
uniform float grip;
uniform float danger;
uniform float gentle;
void fragment(){
	vec2 uv=SCREEN_UV;
	vec2 p=uv-.5;
	float r=dot(p,p);
	float swirl=.36*sin(uv.y*16.+phase*1.89)+.64*sin(uv.y*27.-phase*.87+sin(uv.x*9.1));
	vec2 warp=vec2(swirl,sin(phase*1.12+uv.x*14.))*.0027*depth;
	vec2 bend=p*(.022*depth+.072*grip)*(1.-gentle);
	vec2 sample_uv=uv+warp*(1.-gentle)+bend*r;
	vec3 col=texture(scene,sample_uv).rgb;
	vec2 shift=bend*(.11+r*.53);
	col.r=texture(scene,sample_uv+shift).r;
	col.b=texture(scene,sample_uv-shift).b;
	vec3 cold=vec3(.53,.91,1.04)*col+vec3(.002,.022,.034);
	// Soft broken shafts and peripheral scattering. Reduced motion fixes
	// their phase and leaves the camera centre and the rungs unobscured.
	float clock=phase*(1.-gentle);
	float ray=(uv.x-.39)/(1.+uv.y*.53)+.19*uv.y;
	float pool=sin(ray*14.+clock*.34+sin(ray*23.+clock*.18)*.43);
	float veil=sin(ray*45.-clock*.54+uv.y*.79)+.57*sin(ray*91.+clock*.24);
	float shafts=smoothstep(.21,1.12,pool+.34*veil)*pow(1.-uv.y,2.);
	cold+=vec3(.026,.084,.081)*shafts;
	cold*=1.-.1*smoothstep(.42,.93,uv.y);
	col=mix(col,cold,depth);
	float edge=smoothstep(.05,.51,r);
	col*=1.-edge*(.51*depth+.12*danger+.23*grip);
	col+=vec3(.14,.016,.008)*edge*danger;
	float close=smoothstep(.54,.98,grip);
	col*=1.-smoothstep(.49-close*.56,.59-close*.56,abs(p.y)+p.x*p.x*.23)*close;
	COLOR=vec4(col,1.);
}
