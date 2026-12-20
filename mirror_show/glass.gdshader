shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;
uniform sampler2D view : source_color, filter_linear, repeat_disable;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform float distortion=.0014;
uniform bool blackout=false;
uniform bool live=false;
uniform float split=0.;
// Local tap travelling outwards from the hand, in physical pane proportions.
uniform float knock=-1.;
uniform float tarnish=0.;
uniform float shattered=0.;

// Unequal shards radiate from the first impact. Z keeps the shard number
// stable so that the glass bends the view without a time-driven shimmer.
vec3 cracks(vec2 uv,float amount,float grain_x){
	vec2 d=(uv-vec2(.362,.475))*vec2(1.125,1.);
	float radius=length(d);
	float theta=atan(d.y,d.x+.00001);
	float axis=theta*2.069014+.15*sin(theta*6.+radius*8.)+.082*cos(radius*34.);
	axis+=.019*sin(radius*115.+theta*4.)+.024*(grain_x-.5);
	float shard=floor(axis);
	float seam=min(fract(axis),1.-fract(axis))*max(radius,.006)*.4833;
	float seed=fract(sin(shard*2.346)*258.237);
	float arc=radius*(1.+.14*fract(axis))+.045*seed+.0029*sin(theta*31.+radius*17.);
	float branch=abs(fract(arc*6.5)-.5)*.15385;
	float edge=min(seam,branch+smoothstep(.17,.57,radius)*.005);
	float advance=1.-smoothstep(.89*amount,.89*amount+.032,radius+.058*seed);
	float chip=1.-smoothstep(.0,.019,radius+.012*(grain_x-.5));
	float line=1.-smoothstep(.00032,.0027,edge);
	return vec3(advance*max(chip,line),advance,seed);
}
void fragment(){
	vec2 uv=UV;
	vec2 end=min(uv,1.-uv);
	float rim=min(end.x,end.y);
	float drip=texture(grain,uv*vec2(8.,.7)).g;
	float stain=texture(grain,uv*1.7).g;
	float tiny=texture(grain,uv*20.).r;
	float patina=1.-smoothstep(.00,.082,rim+.055*(stain-.5)+.028*(drip-.5));
	float slash=abs(uv.x-.18*uv.y-.21);
	float fracture=split*(1.-smoothstep(.004,.011,abs(uv.x-.49+.057*sin(uv.y*16.)+.011*sin(uv.y*81.))));
	vec3 silver=vec3(.006,.009,.009)*(.47+uv.y+.6*drip);
	// A faded starburst on the silvering also gives the second bounce depth.
	vec2 q=uv-.5;
	float angle=atan(q.y,q.x+.00001);
	float frost=.5+.5*cos(angle*32.);
	float rosette=length(q)*(.95+.13*cos(angle*8.));
	float etch=1.-smoothstep(.002,.005,abs(rosette-.245));
	silver+=vec3(.016,.012,.006)*(etch+.19*frost);
	if(blackout)silver=vec3(.00008);
	if(live){
		vec2 p=vec2(1.-uv.x,uv.y)+distortion*(vec2(stain,drip)-.5);
		if(knock>=0.){
			vec2 diff=(uv-vec2(.43,.49))*vec2(1.125,1.);
			float wave=length(diff)-knock*.88;
			p+=diff*exp(-130.*wave*wave)*sin(148.*wave)*.033*(1.-knock);
		}
		vec3 damage=vec3(0.);
		if(shattered>0.){
			damage=cracks(uv,shattered,tiny);
			p+=vec2(damage.z-.5,.5-fract(damage.z*3.33))*.014*damage.y;
		}
		silver=texture(view,p).rgb*vec3(.66,.75,.77);
		if(shattered>0.){
			float reflected=dot(silver,vec3(.21,.72,.07));
			float shine=smoothstep(.001,.13,reflected);
			silver*=1.-.42*damage.x;
			silver+=vec3(.36,.51,.55)*damage.x*shine*(.64+.5*tiny);
		}
		if(tarnish>0.){
			float veil=smoothstep(.02,.87,tarnish*1.27-.42*stain+.19*(drip-.5));
			silver*=mix(vec3(1.),vec3(.026,.055,.066),veil);
		}
	}
	if(!blackout)silver+=vec3(.013,.017,.017)*(.17+.4*drip+.19*stain+.32*exp(-slash*18.));
	if(!blackout)silver=mix(silver,vec3(.049,.041,.027)*(.14+tiny),patina*.86);
	ALBEDO=silver+vec3(.94,.38,.16)*fracture;
}
