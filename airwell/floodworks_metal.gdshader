shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Sample the same workwear atlas as the entry. The material shares one sampler
// between enameled pipes, damp concrete and the three walkway finishes.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform bool has_grain = false;
uniform int stock = 0; // steel, wet board, cast lining, punched plate
uniform float glass_clock=0.;
uniform bool still_glass=false;
varying vec2 pane;
varying vec3 wp;
varying vec3 wn;

void vertex() {
	pane=VERTEX.zy;
	wp = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 axis = abs(wn);
	vec2 p = axis.y > .65 ? wp.xz : (axis.x > .65 ? wp.zy : wp.xy);
	vec2 px = max(vec2(.001), fwidth(p));
	vec2 st = stock == 1 ? p * vec2(.83,.11) : p * vec2(.17,.047);
	vec3 stain = has_grain ? texture(grain,st).rgb : vec3(.51);
	vec3 grit = has_grain ? texture(grain,p*.77 + vec2(.68,.12)).rgb : vec3(.53);
	float oxide = smoothstep(.54,.78, dot(stain,vec3(.48,.31,.21)) + .28 * (grit.r-.54));
	float waterline = 1.0-smoothstep(-1.24,-.20,wp.y+.32*stain.g);
	vec3 paint = COLOR.rgb;
	float rough = .52 + .27*oxide;
	float metal = .25;
	float high = .5;
	float light = 0.;
	if (stock==0) {
		float chipped=smoothstep(.52,.68,grit.g*.61+stain.r*.39);
		float top=smoothstep(.35,.95,wn.y);
		float wear=top*chipped;
		metal=mix(.31,.63,wear);
		rough=mix(rough,.32,wear);
		paint=mix(paint,vec3(.55,.52,.42),wear*.34);
		high+=.27*grit.r-.4*oxide;
	}
	if (stock==1) {
		float seam = abs(fract((p.x+.061)*3.46)-.5)*.289;
		float joint = 1.0-smoothstep(.002,.005+px.x,seam);
		float fiber = sin(p.x*124.+stain.r*24.+grit.b*3.)*(1.-smoothstep(.005,.02,px.x));
		paint *= .89+.36*(stain.g-.32)+fiber*.093-.54*joint;
		high += fiber*.17-joint*.6;
		metal = .025;
		rough = mix(.74,.30,smoothstep(.38,.68,stain.r));
	} else if (stock==2) {
		vec2 cell = abs(fract(p/vec2(2.4,1.16))-.5)*vec2(2.4,1.16);
		vec2 seams = 1.0-smoothstep(vec2(.004),vec2(.016)+px,cell);
		float tie = 1.-smoothstep(.028,.044+px.x,length(cell-vec2(.24,.21)));
		float streak=stain.r;
		float drain=(1.-smoothstep(.042,.129+px.x,abs(cell.x-.24)+(streak-.49)*.08))*smoothstep(.44,.67,streak);
		paint*=mix(vec3(1.),vec3(.63,.48,.32),drain*.64*(1.-axis.y));
		float mortar = max(seams.x,seams.y);
		paint *= 1.0-.25*mortar-.53*tie;
		high -= .49*mortar+.67*tie;
		rough = .87;
		metal = .005;
		if(wp.y<-.80) {
			float glint = smoothstep(.47,.74,stain.b)*smoothstep(.33,.69,grit.g);
			paint = mix(paint,vec3(.18,.34,.31),glint*.65);
			light = .19+glint*.26;
		}
	} else if (stock==3) {
		vec2 slot = abs(fract((p * mat2(vec2(.707,.707),vec2(.707,-.707)))*vec2(11.,5.))-.5);
		// Pressed lozenges have a worn crown and a recessed, oxidised rim.
		float dist=slot.x+.66*max(0.,slot.y-.21);
		float pattern=smoothstep(.045,.115,dist)-.79;
		float crown=(1.-smoothstep(.026,.078,dist))*(1.-smoothstep(.012,.046,max(px.x,px.y)));
		paint=mix(paint,vec3(.57,.59,.55),crown*.38);
		rough=mix(rough,.31,crown*.76);
		metal=.43+.23*crown;
		pattern *= 1.-smoothstep(.009,.044,max(px.x,px.y));
		high -= pattern*.39;
		paint *= 1.-pattern*.35;
	}
	paint *= (.79+.37*grit.g) * mix(vec3(1.),vec3(.92,.58,.40),oxide*.79);
	paint *= mix(vec3(1.),vec3(.55,.77,.70),waterline);
	// Tower materials. Break up the repetition along the length of the
	// bridge with short plank end grain and darker, soaked margins.
	if (wp.z < -24.) {
		float patch=smoothstep(.36,.69,stain.r*.69+grit.g*.31);
		if(stock==1 && axis.y>.68) {
			float board=floor((p.x+.061)*3.46+.5);
			float cut=abs(fract(p.y*.294+board*.373)-.5)*3.4;
			float joint=1.-smoothstep(.003,.012+px.y,cut);
			float grainline=sin(p.x*95.+sin(p.y*2.6)*.86+stain.g*9.);
			float polish=smoothstep(.34,.68,stain.b+.09*grainline);
			paint*=.86+.10*sin(board*11.34)+.13*polish-.49*joint;
			paint=mix(paint,vec3(.118,.112,.094),patch*.26);
			rough=mix(.67,.29,polish);
			high-=.47*joint;
		}
		if(stock==2 && axis.y<.68) {
			float tide=1.-smoothstep(.04,.27,abs(wp.y+.79+grit.r*.13));
			float ghost=1.-smoothstep(.07,.18,abs(wp.y-.57+stain.g*.15));
			float streak=smoothstep(.41,.65,stain.r+grit.g*.091);
			paint=mix(paint,vec3(.36,.28,.17),(.12+.43*streak)*max(tide,ghost*.54));
			paint*=1.-streak*.18;
			rough=mix(.84,.44,streak*smoothstep(4.,5.9,6.-wp.y));
		}
		if(wp.y < -.86) {
			vec2 ca=wp.xz+wp.y*vec2(.45,-.31);
			float band=sin(dot(ca,vec2(2.1,4.8))+TIME*.47+stain.b*1.84);
			float wave=sin(dot(ca,vec2(4.2,-1.7))-TIME*.57+grit.g);
			float caustic=1.-smoothstep(.015,.37,abs(band+.72*wave));
			float spill=smoothstep(-4.9,-1.3,wp.y);
			light+=(.12+.62*caustic)*spill;
			rough=mix(rough,.53,.37);
			if(stock==2 && axis.y>.65) {
				paint=mix(paint,vec3(.119,.143,.126),.37*patch);
			}
		}
	}
	// The upstream retaining wall has a permanent scum band. Damp patches
	// follow gravity on the steel and taper out above the splash zone.
	if(wp.z > -20. && abs(wp.x) > 1.66 && wp.y < 3.6) {
		float streak = smoothstep(.40,.69,stain.g+.09*grit.r);
		float level = wp.y+.88+.043*(grit.r-.5)+.19*(stain.r-.5);
		float tide = 1.-smoothstep(.048,.177,abs(level));
		float wet = 1.-smoothstep(-.01,.57,level-.27*streak);
		paint = mix(paint,vec3(.28,.26,.138),tide*(.36+.48*streak));
		paint *= 1.-streak*(1.-axis.y)*.19;
		rough = mix(rough,.46,wet*.64);
		if (level < .0) {
			// Diffuse light ribbons fade with depth and never brighten the fog.
			vec2 floor_uv=wp.xz+wp.y*vec2(.31,-.45);
			float a=sin(dot(floor_uv,vec2(3.5,2.5))+.61*TIME+1.8*stain.r);
			float b=sin(dot(floor_uv,vec2(-2.3,5.1))-.46*TIME+1.3*grit.b);
			float ribbon=1.-smoothstep(.02,.36,abs(a+b*.65));
			float spill=smoothstep(-4.1,-.91,wp.y);
			light+=spill*(.13+.54*ribbon);
			if(stock==2) {
				paint=mix(paint,vec3(.245,.283,.241),.27+.15*streak);
			}
		}
	}
	vec3 dx = dFdx(VERTEX);
	vec3 dy = dFdy(VERTEX);
	vec3 along = cross(dy,NORMAL);
	vec3 across = cross(NORMAL,dx);
	float det = dot(dx,along);
	float relief = .0032*high+.0017*grit.b;
	NORMAL = normalize(max(1e-7,abs(det))*NORMAL - sign(det)*(dFdx(relief)*along+dFdy(relief)*across));
	ALBEDO = OUTPUT_IS_SRGB ? paint : pow(max(paint,vec3(0.)),vec3(2.2));
	METALLIC = metal;
	ROUGHNESS = max(.25,rough-.23*waterline);
	SPECULAR = .42;
	EMISSION = ALBEDO*(light+.042);
	if(stock==4) {
		// Backlit wire glass. The shadow moves behind the steel mullions.
		bool deep=wp.y<-.8;
		float offset=wp.x>0. ? 0. : 7.3;
		float clock=glass_clock+offset+(wp.z< -88. ? 4.1 : 0.);
		vec2 q=pane+vec2(grit.r-.5,stain.r-.5)*.036;
		q.x*=deep ? 1.39 : 2.18;
		float pass=(mod(clock+11.,36.)-11.)*.069;
		vec2 projected=q-vec2(3.3*(pass-.5),.102+.013*sin(clock*8.));
		float crown=length((projected-vec2(.009,.0))*vec2(1.15,.88));
		float hood=1.-smoothstep(.057,.105,crown);
		float body=1.-smoothstep(.022,.088,abs(projected.x)-.077-.056*smoothstep(.066,.18,-projected.y));
		body*=1.-smoothstep(-.12,-.038,projected.y+.39*abs(projected.x));
		float neck=1.-smoothstep(.024,.07,length((projected+vec2(.004,.087))*vec2(1.2,.7)));
		float silhouette=still_glass ? 0. : max(neck,max(body,hood));
		vec2 grid=abs(fract(vec2(q.x+q.y,q.x-q.y)*12.)-.5);
		float wire=(1.-smoothstep(.018,.075,min(grid.x,grid.y)))*(1.-smoothstep(.002,.018,fwidth(q.x)));
		float haze=clamp(.86+.32*grit.b-.34*stain.r-.45*wire,.24,1.);
		float bevel=1.-smoothstep(.24,.52,max(abs(pane.x),abs(pane.y)));
		vec3 tint=deep ? vec3(.27,.57,.52) : (wp.z> -88. ? vec3(.44,.62,.61) : vec3(.68,.42,.21));
		vec3 glow=tint*(.29+.66*bevel)*haze*(1.-silhouette*.94);
		ALBEDO*=.19;
		METALLIC=.06;
		ROUGHNESS=.49;
		EMISSION=OUTPUT_IS_SRGB ? glow : pow(glow,vec3(2.2));
	}
}
