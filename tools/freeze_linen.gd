extends SceneTree
# Offline cloth relief for courtyard/linen.gdshader. Bake with:
# godot --headless --path . --script res://tools/freeze_linen.gd
# No imported source images. Everything below is in rest-space metres;
# +Y follows the hanging fabric down, positive height pushes towards the door.
# RG: signed cloth gradients. B: ambient transmittance. A: displacement.
const W:=448
const H:=384
const SPAN:=Vector2(2.245,1.909)
var heights:=PackedFloat32Array()
var openness:=PackedFloat32Array()

static func g(x:float,y:float,width:float,height:float)->float:
	x/=width
	y/=height
	return exp(-(x*x+y*y))

static func bell(x:float,width:float)->float:
	var t:=x/width
	return exp(-t*t)

static func tube(p:Vector2,a:Vector2,b:Vector2,radius:float)->float:
	var ab:=b-a
	var k:=clampf((p-a).dot(ab)/ab.length_squared(),0.,1.)
	return exp(-(p-a-k*ab).length_squared()/(radius*radius))

func cast_at(i:int,p:Vector2)->void:
	# No painted eyes. The hood is taut over a brow, a narrow nose,
	# two cheek bones and a hanging jaw. It recedes over the mouth.
	var q:=(p+Vector2(.085,.147)).rotated(.231)
	var x:=q.x-.12*maxf(0.,q.y-.04)
	var y:=q.y
	var ax:=absf(x)
	var side:=smoothstep(-.06,.05,x)
	var taper:=smoothstep(.024,.21,y)
	var hull:=Vector2(x/(.145-.049*taper),(y-.003)/.202).length()
	var brow:=g(ax-.056,y+.066+.38*ax*ax,.054,.021)
	var pit:=g(ax-.057,y+.027+.81*ax*ax-.012*side,.039,.024+.006*side)
	var socket:=g(ax-.059,y+.023-.01*side,.066,.045)
	var ridge:=g(x+.004,y-.002,.022,.061)
	var tip:=g(x+.006,y-.038,.027,.024)
	var cheek:=g(ax-.096,y-.023+.056*x,.041,.034)
	var mouth_center:=x+.005+.009*sin(29.*y)
	var mouth:=Vector2(mouth_center/(.035+.006*sin(37.*y)),(y-.119)/.062).length()
	var opening:=1.-smoothstep(.53,1.19,mouth)
	var chin:=g(x,y-.188,.075,.042)
	var lip:=bell(mouth-1.12,.31)
	var cranium:=1.-smoothstep(.59,1.71,hull)
	var occiput:=bell(hull-1.2,.19)
	var nostril:=g(ax-.016,y-.05,.013,.007)
	var h:=.048*g(x,y,.34,.407)+.119*cranium
	h+=.03*brow+.036*cheek+.044*ridge+.042*tip+.025*chin+.018*lip
	h-=.029*socket+.024*pit+.046*opening+.012*occiput
	var light:=1.-.37*occiput-.32*socket-.51*pit-.8*opening-.39*nostril
	# One shoulder is higher. The material hangs in narrow flutes between
	# the arms; the lower half has been dragged through the damp ground.
	var shoulder:=g(p.x,p.y-.114+.14*p.x,.396,.096)
	var body:=g(p.x,p.y-.428,.282,.437)
	var drop:=smoothstep(-.12,.462+.31*sin(p.x*8.135),p.y+.042*sin(7.1*p.x)+.052*cos(19.1*p.x))
	var tail:=p.x+.034*sin(p.y*3.3)+.022*sin(p.x*10.+p.y*2.)-.171*p.x*p.y
	var pleat:=sin(tail*30.+3.*sin(p.x*4.6))+.295*sin(tail*63.+3.*sin(p.x*5.7))
	h+=.044*shoulder+.039*body+.013*pleat*drop
	light-=.339*body+.136*g(p.x,p.y-.023,.401,.165)+.139*shoulder
	# Small tension fans originate at two different pressure points.
	var s:=signf(p.x)
	var arm:=Vector2((.41-.035*s)*s,-.027-.135*s)
	var limb:=Vector2((.204-.014*s)*s,.267-.061*s)
	var upper:=tube(p,limb,arm+Vector2(.031*s,.108),.103)
	h+=.062*upper
	light-=.185*upper
	if absf(p.x-arm.x)<.34 and absf(p.y-arm.y)<.43:
		var v:=Vector2((p.x-arm.x)*s,p.y-arm.y).rotated(.153+.21*s)
		var palm:=g(v.x,v.y,.073,.082)
		var pad:=g(v.x-.007,v.y-.038,.052,.035)
		var thumb:=tube(v,Vector2(-.029,.031),Vector2(-.104,-.026),.019)
		var grip:=0.
		var channels:=0.
		# Irregular spread, one buckled finger. Do not mirror the two hands.
		for j in 4:
			var start:=Vector2(-.044+.029*j,-.05+(.013 if j==3 else 0.))
			var end:=Vector2(-.068+j*.053,-[.144,.187,.169,.12][j]+.012*s*j)
			var knuckle:=start.lerp(end,.52)+Vector2(.006*sin(j*1.561+s),0.)
			var finger:=maxf(tube(v,start,knuckle,.016),tube(v,knuckle,end,.0125))
			grip+=finger+.25*g(v.x-end.x,v.y-end.y,.017,.015)
			channels+=tube(v,start,end,.022)
		h+=.098*palm+.032*pad+.038*thumb+.034*grip
		light-=.29*palm+.135*thumb+.149*channels
		var pull:=v.x+.059*sin(3.9*v.y)+.028
		h+=.019*bell(pull,.023)*bell(v.y-.177,.15)
		h-=.011*bell(pull-.043,.014)*bell(v.y-.168,.146)
	# Radial compression lines skim the cheekbones and shoulder edges.
	var ray:=ax-.161-.22*y+.021*sin(y*8.7)
	h+=.012*bell(ray,.047)*bell(y-.26,.237)
	h-=.011*bell(ray+.047,.029)*bell(y-.21,.192)
	h+=.009*bell(ax-.165+.239*y+.025*cos(8.2*y),.027)*bell(y+.089,.113)
	var top:=p.y+SPAN.y*.5
	h+=.038*bell(ax-.842+.129*y+.084*sin(y*3.412),.1)*bell(y,.792)
	h+=.016*bell(ax-.894+.145*y+.104*sin(y*3.817),.034)*bell(y+.014,.632)
	var fan:=ax-.803+top*.147
	h+=.017*bell(fan,.06)*bell(top,.34)
	h+=.012*sin(54.*fan)*bell(fan,.142)*bell(top,.28)
	h+=.006*sin(8.9*p.x+5.7*p.y)*sin(12.1*p.x-4.*p.y)
	var hem:=minf(SPAN.x*.5-absf(p.x),SPAN.y*.5-absf(p.y))
	heights[i]=clampf(h*smoothstep(.0,.153,hem),-.062,.283)
	openness[i]=clampf(light,.044,1.)

func _initialize():
	heights.resize(W*H)
	openness.resize(W*H)
	for j in H:
		for i in W:
			var pos:=(Vector2(i+.5,j+.5)/Vector2(W,H)-Vector2(.5,.5))*SPAN
			cast_at(W*j+i,pos)
	var pixels:=Image.create(W,H,false,Image.FORMAT_RGBA8)
	var lo:=1.
	var hi:=-1.
	for j in H:
		for i in W:
			var index:=W*j+i
			var height:=heights[index]
			lo=minf(lo,height)
			hi=maxf(hi,height)
			var dx:=(heights[W*j+mini(i+1,W-1)]-heights[W*j+maxi(i-1,0)])*.5*W/SPAN.x
			var dy:=(heights[W*mini(j+1,H-1)+i]-heights[W*maxi(j-1,0)+i])*.5*H/SPAN.y
			pixels.set_pixel(i,j,Color(.5+.138*dx,.5+.138*dy,openness[index],(height+.064)/.35).clamp())
	pixels.generate_mipmaps()
	var tex:=ImageTexture.create_from_image(pixels)
	tex.resource_name="Curtain | corner under tension"
	var path:="res://courtyard/linen_impression.res"
	var args:=OS.get_cmdline_user_args()
	if args.size()>0 and args[0].is_absolute_path(): path=args[0].path_join("linen_impression.res")
	var ok:=ResourceSaver.save(tex,path,ResourceSaver.FLAG_COMPRESS)
	print("BAKE RESULT ",ok," size ",tex.get_size()," relief range ",lo," .. ",hi)
	quit(ok)