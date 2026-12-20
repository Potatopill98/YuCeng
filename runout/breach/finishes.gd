extends "res://office/site_finishes.gd"
## Battery-backed fittings repeat on BOTH real corridors and blind branches.
## Derive wall positions from the same occupied cells as geometry.gd.
func circuits(stage, section:int):
	var track=stage.track
	for cell in track.cells:
		var d:float=track.cells[cell]
		if d<18. or d>754. or int(d/40.)!=section:continue
		var band:int=track.band(d)
		if d>232. and d<247. or d>280. and d<295.:continue
		var outside:bool=(d>=247. and d<=280.) or d>=688.
		for a in [Vector2i.RIGHT,Vector2i.LEFT,Vector2i.UP,Vector2i.DOWN]:
			if track.cells.has(cell+a):continue
			if not outside and posmod(cell.x*3+cell.y+a.x+a.y,2)!=0:continue
			var out:=Vector3(a.x,0,a.y)
			var at:Vector3=track.pos(cell)+Vector3.UP*track.deck(d)
			origin(at+out*(2.283 if outside else 2.205),atan2(-out.x,-out.z))
			if outside:
				# Counterbored cat's eyes set into the concrete parapet.
				for x in [-1.71,1.71]:
					box(Vector3(x,.359,0),Vector3(.317,.131,.043),INK)
					box(Vector3(x,.364,.027),Vector3(.245,.067,.017),"c38c53",Color(.33,.1,.67))
					for s in [-1,1]:bolt(Vector3(x+s*.137,.359,.021),.011)
				continue
			# A low caged twin lamp, weather seal and inspection handle.
			var base:=Vector3(0,.412,0)
			box(base,Vector3(.63,.278,.093),"253735",METAL,Vector3.ZERO,true)
			box(base+Vector3.BACK*.047,Vector3(.536,.195,.032),INK)
			var tint:String=["cbba90","c79875","e0ba83","97cdd5","d3bb93","77afaf","d3c79d","a1cddd"][band]
			for j in 2:
				box(base+Vector3(0,-.041+.082*j,.073),Vector3(.442,.049,.018),tint,Color(.29,.09,.45 if band==5 else .78))
			for i in 5:
				var x:float=(i-2)*.105
				rod(base+Vector3(x,-.094,.092),base+Vector3(x,.094,.092),.008,EDGE)
			for s in [-1,1]:
				bolt(base+Vector3(s*.283,0,.045),.019)
				rod(base+Vector3(.319*s,0,-.128),base+Vector3(.319*s,0,.025),.034,EDGE)
	bake(39.)

func dispatch(stage):
	origin(stage.track.at(stage.track.total))
	# The original sign, screen, switch and slip remain in front of the shutter.
	box(Vector3(0,1.59,-1.008),Vector3(4.768,3.25,.168),INK,METAL)
	for k in 23:
		var y:float=.084+k*.131
		box(Vector3(0,y,-.906),Vector3(4.28,.122,.052),"415455",METAL)
		box(Vector3(0,y+.049,-.869),Vector3(4.3,.012,.017),"72847c",METAL)
	for s in [-1,1]:
		box(Vector3(2.13*s,1.603,-.747),Vector3(.232,3.21,.402),PAINT,METAL)
		box(Vector3(2.125*s,1.603,-.53),Vector3(.115,3.17,.033),EDGE,METAL)
		for k in 8:bolt(Vector3(2.125*s,.192+k*.4,-.512),.029)
		for k in 6:
			box(Vector3(1.914*s,.231+k*.153,-.719),Vector3(.177,.082,.026),BRASS,INLAY,Vector3(0,0,s*.61))
		cable([Vector3(s*1.67,2.69,-.756),Vector3(s*1.81,2.51,-.771),Vector3(s*1.81,.12,-.771)],.024,OXIDE)
	box(Vector3(0,3.015,-.548),Vector3(4.67,.192,1.52),PAINT,METAL)
	box(Vector3(0,2.904,-.213),Vector3(2.44,.056,.274),INK)
	box(Vector3(0,2.867,-.21),Vector3(2.257,.027,.204),"e7dfbc",Color(.48,.08,2.4))
	# Floor-mounted conduit runs behind the live terminal.
	rod(Vector3(.81,.275,-.409),Vector3(.81,.275,-.845),.048,INK)
	rod(Vector3(.81,.275,-.843),Vector3(1.794,.275,-.843),.044,BRASS)
	bake(40.)
	var lamp:=OmniLight3D.new()
	lamp.position=pose*Vector3(0,2.61,.332)
	lamp.light_color=Color("ffdca4")
	lamp.light_energy=2.1
	lamp.omni_range=4.73
	lamp.distance_fade_enabled=true
	lamp.distance_fade_begin=17.
	lamp.distance_fade_length=4.
	anchor.add_child(lamp)

func terminal():
	# Side louvres and drip hood stop short of the actual moving paper path.
	box(Vector3(0,.204,-.032),Vector3(.579,.034,.31),PAINT,METAL,Vector3.ZERO,true)
	box(Vector3(0,.188,.098),Vector3(.531,.022,.036),BRASS,METAL)
	for s in [-1,1]:
		box(Vector3(s*.253,0,-.032),Vector3(.023,.388,.185),PAINT,METAL)
		box(Vector3(s*.238,-.036,.055),Vector3(.036,.283,.069),INK,METAL)
		for h in [-.16,.09]:bolt(Vector3(s*.239,h,.091),.009)
		for i in 8:box(Vector3(s*.266,-.105+i*.028,-.032),Vector3(.008,.012,.122),INK)
		box(Vector3(s*.071,-.659,-.056),Vector3(.021,.97,.166),PAINT,METAL)
		rod(Vector3(s*.15,-.18,-.036),Vector3(s*.075,-.35,-.036),.026,EDGE)
	box(Vector3(0,-.411,.027),Vector3(.132,.339,.041),INK,METAL)
	for j in 6:box(Vector3(0,-.304-j*.039,.056),Vector3(.106,.013,.022),EDGE,METAL)
	for h in [-1.11,-1.02,-.59,-.246]:box(Vector3(0,h,-.055),Vector3(.186,.028,.188),BRASS,METAL)
	box(Vector3(0,-.004,.01),Vector3(.394,.171,.015),"22302e",ENAMEL)
	for k in 3:
		box(Vector3(-.214+.031*k,.152,.05),Vector3(.019,.008,.008),"83cca4" if k==0 else INK,INLAY)
	bake(13.)

func sleeve():
	# Clamp bands follow the pipe's actual drop and stay above its bottom.
	for x in [-1.55,0.,1.55]:
		for s in [-1,1]:
			rod(Vector3(x+.06*s,-.47,0),Vector3(x+.089*s,-.47,0),.443,"dbb875",Color(.56,.26,.49))
		for i in range(-2,3):
			var a:float=i*.394
			var p:=Vector3(x,-.47+.434*sin(a),.434*cos(a))
			rod(p,p+Vector3(0,.033*sin(a),.034*cos(a)),.023,EDGE)
	bake(21.)

func bumper():
	# Low bumper set just inside the existing 0.50 m obstacle.
	box(Vector3(0,.071,.421),Vector3(4.702,.154,.056),INK,METAL)
	for side in [-1.,1.]:
		for j in 4:
			var x:float=side*(.36+j*.514)
			box(Vector3(x,.074,.453),Vector3(.368,.088,.009),"b79154",Color(.46,.21,.35))
			for sx in [-.207,.207]:bolt(Vector3(x+sx,.074,.448),.016)
	bake(24.)
