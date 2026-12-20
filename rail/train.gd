extends RefCounted
const Worker=preload("res://office/worker.gd")
const S=preload("res://rail/service.gd")
const BLUE="154e58"
const PAINT="e2d5af"
const CHAR="171e20"
var car
var leaves=[]
var barrier
var lamps=[]
var extra
var punch
var end_time=0.
var knocked=false
var doors=false
var outside=[]
var turn_at=-1.
var gone=false

func build(g):
	car=g.root3(g,Vector3(43,0,-14.18))
	car.name="LastService"
	# Fixed collision keeps the moving train behind the platform lip.
	barrier=g.hit(g,Vector3(0,1.54,-14.16),Vector3(2.53,3.08,.18),false)
	for s in [-1,1]:
		g.hit(g,Vector3(9.699*s,1.6,-14.16),Vector3(16.94,3.2,.19))
		g.hit(g,Vector3(4.26*s,1.52,-15.78),Vector3(.27,3.,3.23))
		g.hit(g,Vector3(2.28*s,.49,-16.87),Vector3(3.39,.97,.58))
	g.box(car,Vector3(0,2.84,-1.63),Vector3(36,.24,3.36),PAINT)
	g.box(car,Vector3(0,2.365,0),Vector3(36,.694,.151),PAINT)
	g.box(car,Vector3(0,2.649,.085),Vector3(36,.096,.034),BLUE)
	g.box(car,Vector3(0,1.35,-3.262),Vector3(36,2.7,.168),PAINT)
	g.box(car,Vector3(0,.31,-3.159),Vector3(36,.62,.072),BLUE)
	g.box(car,Vector3(0,.008,-1.67),Vector3(36,.016,3.274),"776951",4)
	for s in [-1,1]:
		var leaf=g.root3(car,Vector3(.615*s,0,.014))
		leaves.append(leaf)
		for item in [[.413,.826],[1.902,.23]]:
			g.box(leaf,Vector3(0,item[0],0),Vector3(1.227,item[1],.09),PAINT)
		for j in [-1,1]:
			g.box(leaf,Vector3(.545*j,1.308,0),Vector3(.134,.972,.09),CHAR)
		g.box(leaf,Vector3(0,.593,.002),Vector3(1.231,.247,.098),BLUE)
		g.label(leaf,Vector3(0,.596,.058),"小 心 夹 手",.0018,PAINT,true)
		g.box(leaf,Vector3(0,.301,-.053),Vector3(.72,.051,.008),"8a321b")
		g.box(car,Vector3(s*9.615,.408,0),Vector3(16.77,.816,.146),PAINT)
		g.box(car,Vector3(s*9.615,.59,.079),Vector3(16.77,.249,.021),BLUE)
		g.box(car,Vector3(s*9.615,.155,.076),Vector3(16.77,.065,.026),CHAR)
		g.label(car,Vector3(s*3.64,.602,.099),"岭 川 地 铁    LC 04",.0021,PAINT,true)
		for j in 7:
			var x=s*(2.441+2.395*j)
			for z in [0.,-3.149]:
				g.box(car,Vector3(x,1.408,z),Vector3(2.365,1.221,.174),PAINT)
				g.box(car,Vector3(x,1.406,z+.098),Vector3(2.02,.956,.039),CHAR)
				g.box(car,Vector3(x,1.417,z+.125),Vector3(1.899,.839,.016),"172e30",4)
				g.box(car,Vector3(x,1.635,z+.141),Vector3(1.945,.037,.024),"65645c",4)
				g.box(car,Vector3(x,1.479,z+.147),Vector3(.022,.846,.015),CHAR)
				g.box(car,Vector3(x-.216,1.764,z+.154),Vector3(1.19,.012,.01),"74a694",-1,false,.46)
		for j in 6:
			var x=s*(.926+.524*j)
			g.box(car,Vector3(x,.463,-2.873),Vector3(.508,.117,.552),"386861")
			g.box(car,Vector3(x,.751,-3.071),Vector3(.505,.499,.084),"386861").rotation.x=-.085
			g.box(car,Vector3(x,.209,-2.905),Vector3(.526,.398,.419),"606c62")
		for x in [.681,3.851]:
			g.beam(car,Vector3(x*s,.02,-2.525),Vector3(x*s,2.707,-2.525),.032,"b59c56")
		g.box(car,Vector3(s*3.958,1.35,-1.749),Vector3(.121,2.71,3.05),PAINT,2)
		g.beam(car,Vector3(-4,2.24,-1.57+.81*s),Vector3(4,2.24,-1.57+.81*s),.03,"b29351")
		for j in 13:
			var x=-3.54+.59*j
			var z=-1.57+.81*s
			g.beam(car,Vector3(x,2.25,z),Vector3(x,2.067,z),.019,CHAR)
			for k in [-1,1]: g.beam(car,Vector3(x,2.092,z),Vector3(x+k*.089,1.961,z),.017,"ba7027")
			g.beam(car,Vector3(x-.089,1.961,z),Vector3(x+.089,1.961,z),.016,"ba7027")
		g.box(car,Vector3(0,2.673,-1.59+.58*s),Vector3(7.72,.081,.251),"ffeec3",-1,false,2.1)
		lamps.append(g.light(car,Vector3(1.97*s,2.34,-1.46),"ffdd99",1.27,5.1))
	g.signboard(car,Vector3(0,2.324,.103),3.79,"04   总务处家属院","LAST   SERVICE     /    23:57",g.AMBER)
	g.signboard(car,Vector3(0,1.61,-3.115),2.85,"04   关  门","MIND   THE   GAP",g.AMBER)
	g.label(car,Vector3(0,1.101,-3.008),"请 勿 遗 留 随 身 物 品",.0017,CHAR,true,false)
	extra=Worker.new()
	g.add_child(extra)
	extra.construct(g,0)
	extra.number.hide()
	extra.rotation.y=PI
	extra.hide()
	punch=g.root3(extra,Vector3(.216,1.57,.43))
	g.box(punch,Vector3.ZERO,Vector3(.268,.166,.012),PAINT,-1,false,.65)
	g.label(punch,Vector3(0,0,.015),"047",.00112,CHAR,true)

func gather(g,template):
	for i in 26:
		var clone=template.duplicate(0)
		g.add_child(clone)
		clone.rotation.y=PI
		clone.hide()
		outside.append(clone)

func platform(g,t,observer):
	if turn_at<0 and observer.z< -8.64: turn_at=t
	if observer.z< -14.45: gone=true
	var age=t-turn_at if turn_at>=0 else -1.
	for i in outside.size():
		var worker=outside[i]
		var s=1 if i>=13 else -1
		var delay=.035*(i%13)
		var snap=smoothstep(.39+delay,(.852 if g.lighting.reduced else .579)+delay,age)
		var x=(1.67+1.1*(i%13))*s
		worker.visible=not gone
		worker.position=Vector3(x,0.,-13.12-.22*sin(i*15.))
		worker.scale.y=.977+.061*cos(11.*i)
		var head=worker.get_child(-1)
		var d=observer-worker.position
		head.rotation.y=(PI+atan2(d.x,maxf(.1,d.z)))*snap
		head.rotation.z=(.49+.267*cos(i*7.))*snap
		head.position.y=1.625+.162*snap
		if d.length()<.76: worker.hide()

func update(g,b,t,observer):
	extra.hide()
	for clone in outside: clone.hide()
	for lamp in lamps: lamp.light_energy=1.27
	end_time=0.
	knocked=false
	var age=t-b.stamp if b.phase==S.BOARD else -1.
	car.visible=age>=0.
	barrier.collision_layer=0 if age>=S.ARRIVAL else 1
	if not car.visible:
		doors=false
		turn_at=-1.
		gone=false
		return
	platform(g,t,observer)
	car.position.x=44.*pow(1.-clampf(age/4.79,0.,1.),2.)
	var opened=smoothstep(4.96,S.ARRIVAL,age)
	if opened>0 and not doors:
		doors=true
		g.sound("rail_doors",Vector3(0,2,-14),-6.)
	slide(opened)

func slide(opened):
	for i in 2: leaves[i].position.x=(2*i-1)*(.615+1.212*opened)

func depart(game,dt):
	var g=game.level
	end_time+=dt
	var t=end_time
	car.visible=true
	car.position.x=0.
	slide(1.-smoothstep(.06,1.18,t))
	if not knocked and t>1.42:
		knocked=true
		g.sound("rail_glass",null,-10.)
	extra.visible=t>.32
	var rush=smoothstep(1.13,1.61 if g.lighting.reduced else 1.44,t)
	extra.position=Vector3(-.504,0,-10.32-3.298*rush)
	extra.head_tilt=-.46*rush
	extra.animate(dt,g)
	extra.turn("ArmL",-1.15,0.,.076)
	extra.turn("ElbowL",-1.169)
	punch.position=extra.rig.get_bone_global_pose(extra.bones.WristL).origin+Vector3(.039,.12,.119)
	punch.rotation.z=-.31
	for i in outside.size():
		var worker=outside[i]
		var delay=float(i%3)*.061
		var impact=smoothstep(1.42+delay,1.87+delay,t)
		var row=i/5
		worker.visible=t>1.38+delay
		worker.scale.y=.983+.032*sin(i*33.)
		worker.get_child(-1).position.y=1.625
		worker.position=Vector3(.08+.515*(i%5)+.155*(row%2),0.,-9.943-impact*3.87+.628*row)
		worker.get_child(-1).rotation.z=(.22+.48*sin(i*7.13))*impact
		worker.get_child(-1).rotation.y=-.12*(i%5)
	for lamp in lamps: lamp.light_energy=1.27-.83*rush
	game.cam.position=Vector3(.29,1.544,-15.89)
	game.cam.look_at(Vector3(.097,1.463,-13.6))
	game.cam.fov=54.-4.*rush
