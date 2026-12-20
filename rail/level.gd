extends "res://rail/fixtures.gd"

const S=preload("res://rail/service.gd")
const BRASS="b58944"
const CAB="163d3c"
const INK="101616"
var lighting=preload("res://office/lighting.gd").new()
var train=preload("res://rail/train.gd").new()
var imprint=preload("res://rail/imprint.gd").new()
var clerk=preload("res://rail/inspector.gd").new()
var curtains=[]
var blinds=[]
var glasses=[]
var lamps04=[]
var strips=[]
var dispatch_board: Label3D
var route_marks: Array[Node3D]=[]
var route_code:=-99
var worker_template
var gate
var board
var receipt
var last=-1
var last_hit=-30.
var last_bad=-30.
var thump=false
var footfall=-1
var whisper
var alarm
var ambient
var clock_label
var people_label

func build(source):
	grain=source.grain
	font=source.font
	heavy=source.heavy
	lighting.brightness=source.lighting.brightness
	lighting.reduced=source.lighting.reduced
	var world=WorldEnvironment.new()
	add_child(world)
	world.environment=env
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("0b1110")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("a0b4bd")
	env.ambient_light_energy=.071
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.glow_enabled=true
	env.glow_intensity=.47
	env.glow_hdr_threshold=1.04
	env.fog_enabled=true
	env.fog_density=.032
	env.fog_light_color=Color("8da39b")
	env.fog_light_energy=.104
	env.ssao_radius=1.27
	env.ssao_intensity=3.39
	env.ssao_light_affect=.83
	env.adjustment_enabled=true
	env.adjustment_saturation=.83
	env.adjustment_contrast=1.092
	stage=root3(self,Vector3.ZERO)
	stage.name="Line04"
	architecture()
	for i in 3: counter(i)
	clerk.build(self)
	worker_template=passenger()
	for s in [-1,1]: waiting_room(s)
	train.build(self)
	train.gather(self,worker_template)
	worker_template.free()
	imprint.build(self)
	batch_static()
	ambient=sound("rail_tunnel",null,-16.,true)
	sound("ballast",Vector3(0,2.9,11),-17.,true)
	sound("drip",Vector3(-10,1,4),-14.,true)
	whisper=sound("rail_names",null,-64.,true)
	alarm=sound("pulse",null,-64.,true)

func architecture():
	box(stage,Vector3(0,-.111,.95),Vector3(35,.222,38.1),"867d70",1,true)
	box(stage,Vector3(0,H+.124,.95),Vector3(35,.248,38.1),"827868",3)
	wall(0,20,15,PI)
	wall(0,-17.61,35,0)
	for s in [-1,1]:
		wall(7.5*s,11.75,3.5,-s*PI*.5)
		wall(7.5*s,18.25,3.5,-s*PI*.5)
		hang(Vector3(7.35*s,2.87,15),2.93,"西  /  牵引配电" if s<0 else "东  /  电报室","04   •   STAFF",MINT,-s*PI*.5)
		wall(12.5*s,10,10,PI)
		wall(17.5*s,-3.82,27.65,-s*PI*.5)
		for z in [15.8,8.28,2.51,-5.38,-10.9]:
			pillar(4.65*s,z,"B2" if z>9 else "04")
		for z in [5.4,-6.2,-11.]:
			pillar(10.62*s,z,"04")
		for z in [11.86,18.21]: bench(Vector3(s*6.93,0,z),-s*PI*.5)
		poster(Vector3(7.42*s,1.76,12.64),-s*PI*.5,1)
		bench(Vector3(s*12.91,0,9.44),PI)
		bench(Vector3(s*8.91,0,-9.14),PI)
		bench(Vector3(s*13.64,0,-9.14),PI)
		track(6.5*s,1.03,13.,PI*.5)
		track(13*s,-1.,4.1)
		track(7.6*s,-5.74,13.57)
		signboard(stage,Vector3(12.96*s,2.18,9.87),4.48,"←   南 闸 封 窗" if s<0 else "南 闸 封 窗   →","EMERGENCY    /    SOUTH",RED,PI)
		for j in 4: poster(Vector3(17.42*s,1.51,-8.1+j*1.58),-s*PI*.5,j%3)
		for z in [14.,8.,1.,-6.,-12.]:
			var x=6.42*s
			for j in 3:
				beam(stage,Vector3(x+.19*j,3.22,z-3.46),Vector3(x+.19*j,3.22,z+3.46),.048 if j else .069,"69432e")
			box(stage,Vector3(x+.19,3.146,z),Vector3(.781,.047,.098),DARK,4)
		for z in [13.2,18.1]: fixture(5.89*s,z,.72,"83b9b3",PI*.5)
		for z in [-10.73,-4.48,1.86,7.47]:
			fixture(7.71*s,z,.98,"9ad7ce",PI*.5)
			fixture(13.31*s,z,.98 if z<3 else .56,"f4c68d",0,true)
		hang(Vector3(7.65*s,2.629,-6.87),3.49,"↑   04   站 台","NORTH   /   PLATFORM",MINT)
		for j in 2:
			var x=(5.75+9.3*j)*s
			box(stage,Vector3(x,.003,-13.615),Vector3(9.31,.006,.125),BRASS)
			for i in 17: box(stage,Vector3(x-4.46+.54*i,.011,-13.61),Vector3(.116,.007,.117),DARK)
		light(stage,Vector3(2.21*s,1.72,-12.1),"80adc3",.76,5.3)
	for i in 7:
		var z=18.71-i*5.05
		box(stage,Vector3(0,3.54,z),Vector3(35,.29,.48),"685f54")
		fixture(0,z-1.49,1.46 if i!=3 else .38,"d1f9e0" if i%2 else "ffe2a8",0,i==2)
	track(0,8.,22.)
	track(0,-12.46,34.78,PI*.5)
	turnstiles()
	dispatch_layout()
	gate=entrance.find_children("*","StaticBody3D",false,false)[0]
	for s in [-1,1]:
		var booth=root3(stage,Vector3(.96*s,0,9.43),PI)
		box(booth,Vector3(0,.828,.06),Vector3(.317,.237,.087),DARK,4)
		box(booth,Vector3(0,.842,.11),Vector3(.248,.077,.009),RED,-1,false,1.56)
		light(booth,Vector3(0,1.06,.37),"ff6231",.44,2.3)
	light(stage,Vector3(0,2,11.69),"ffca79",.78,4.6)
	hang(Vector3(0,2.69,4.823),5.29,"←  ○  退票       04  ↑       退票  △  →","WEST         /         VALIDATION         /         EAST",AMBER)
	hang(Vector3(0,2.62,4.57),3.36,"↑   南 闸 封 窗","EMERGENCY",RED,PI)
	# The running count belongs on the hall side of the closed shutter.
	var led=root3(stage,Vector3(0,2.523,-8.202))
	box(led,Vector3.ZERO,Vector3(5.87,.836,.218),DARK,4)
	box(led,Vector3(0,0,.112),Vector3(5.74,.726,.036),INK)
	clock_label=label(led,Vector3(0,.135,.144),"04   总务处家属院    23:57",.00314,AMBER,true)
	people_label=label(led,Vector3(0,-.194,.145),"末班车     /     候车人数   00",.00248,MINT,true)
	for s in [-1,1]: beam(led,Vector3(s*2.53,.4,0),Vector3(s*2.53,1.16,0),.024,STEEL)
	# The platform stays hidden until the hall has been sealed.
	var partition=root3(self,Vector3(0,0,-8.48))
	board=partition
	box(partition,Vector3(0,1.606,0),Vector3(35,3.215,.144),"595947",5)
	box(partition,Vector3(0,.186,.094),Vector3(35,.223,.069),DARK,4)
	for i in 12: box(partition,Vector3(-16.5+i*3.,1.6,.084),Vector3(.072,3.2,.044),STEEL,4)
	hit(partition,Vector3(0,1.63,0),Vector3(35,3.26,.16),false)
	for s in [-1,1]:
		signboard(partition,Vector3(s*7.58,1.75,.092),3.42,"末 班 已 过","SERVICE   ENDED",RED)
		poster(Vector3(s*4.65,1.671,8.742),0,2)
	var rng=RandomNumberGenerator.new()
	rng.seed=47
	for i in 92:
		var x=rng.randf_range(-15.,15.)
		var z=rng.randf_range(-7.,9.)
		var scrap=root3(stage,Vector3(x,.022+rng.randf()*.004,z),rng.randf()*PI)
		box(scrap,Vector3.ZERO,Vector3(.148,.003,.227),"b4a684")
		for k in 3: box(scrap,Vector3(0,.003,-.064+k*.033),Vector3(.112,.001,.006),"604b38")
		if i%2: continue
		var strip=root3(self,Vector3(x,3.605,z),rng.randf()*PI)
		strips.append(strip)
		box(strip,Vector3(0,-1.118,0),Vector3(.152,2.236,.006),"cabc91")
		for j in 8: box(strip,Vector3(0,-.121-.262*j,0),Vector3(.157,.029,.009),"7f3425")
		strip.hide()

func counter(i):
	var x=(i-1)*13.
	var p=root3(stage,Vector3(x,0,-3.73))
	box(p,Vector3(0,.516,0),Vector3(4.36,1.032,1.23),CAB,2,true)
	box(p,Vector3(0,1.072,.09),Vector3(4.58,.09,1.461),DARK,4)
	box(p,Vector3(0,2.72,0),Vector3(4.58,.928,1.26),CAB,4)
	box(p,Vector3(0,1.67,-1.428),Vector3(4.48,3.34,.148),INK,5,true)
	for s in [-1,1]:
		box(p,Vector3(2.113*s,1.61,-.381),Vector3(.16,3.22,2.135),CAB,4,true)
		box(p,Vector3(1.234*s,1.679,.501),Vector3(.047,1.183,.057),STEEL,4)
		for j in 5: beam(p,Vector3((1.37+j*.145)*s,1.1,.507),Vector3((1.37+j*.145)*s,2.33,.507),.017,STEEL)
		box(p,Vector3(1.628*s,1.674,.154),Vector3(.812,1.21,.069),"514137",5)
		var curtain=root3(self,Vector3(x+1.229*s,1.689,-3.414))
		curtains.append(curtain)
		for j in 12:
			box(curtain,Vector3(-s*(.057+j*.102),.0,.028*sin(j*2.)),Vector3(.116,1.164,.066),"582520" if j%2 else "74362c").rotation.y=.33*s
		box(curtain,Vector3(-s*.618,-.472,.078),Vector3(1.216,.024,.02),BRASS)
	var plaque=signboard(p,Vector3(0,2.663,.658),4.286,["○    西 侧 退 票","04    人 工 复 核","△    东 侧 退 票"][i],["RETURN   /   WEST","MANUAL   VALIDATION","RETURN   /   EAST"][i],MINT if i==0 else AMBER)
	imprint.register_counter(plaque)
	box(p,Vector3(0,2.262,.64),Vector3(2.393,.044,.126),"ffdea7",-1,false,2.53)
	var glass=MeshInstance3D.new()
	p.add_child(glass)
	glass.position=Vector3(0,1.677,.522)
	glass.mesh=QuadMesh.new()
	glass.mesh.size=Vector2(2.44,1.162)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://rail/frost.gdshader")
	mat.set_shader_parameter("grain",grain)
	glasses.append(mat)
	glass.material_override=mat
	glass.cast_shadow=0
	hit(p,Vector3(0,1.71,.524),Vector3(4.2,1.232,.08))
	var slot=root3(p,Vector3(0,1.195,.653))
	box(slot,Vector3.ZERO,Vector3(.768,.18,.253),STEEL,4)
	box(slot,Vector3(0,.013,.137),Vector3(.567,.061,.029),INK)
	if i==1:
		receipt=box(self,Vector3(0,1.19,-2.785),Vector3(.412,.012,.35),CREAM,-1,false,.45)
		receipt.rotation.x=.15
		label(p,Vector3(0,.72,.622),"只退后印票，认准存根",.00218,AMBER,true)
		label(p,Vector3(0,.445,.623),"熄灯走齿孔 · 蹲下揭副联",.00187,MINT,true)
	else: label(p,Vector3(0,.602,.625),"○" if i==0 else "△",.0075,MINT if i==0 else AMBER,true)
	lamps04.append(light(p,Vector3(-.76,1.782,1.14),"ffc383",1.,4.8))

func passenger():
	var worker=preload("res://office/models/passenger.glb").instantiate()
	train.Worker.dress(worker,self,0)
	var hood=worker.find_child("Hood",true,false)
	var head=root3(worker,Vector3(0,1.625,.033))
	hood.owner=null
	hood.reparent(head,false)
	hood.scale=Vector3.ONE*1.14
	beam(worker,Vector3(0,1.46,.01),Vector3(0,1.76,.021),.072,"201b17",0)
	worker.move_child(head,-1)
	var mask=MeshInstance3D.new()
	head.add_child(mask)
	mask.mesh=clerk.skull
	mask.scale=Vector3(.133,.161,.142)
	mask.material_override=ShaderMaterial.new()
	mask.material_override.shader=preload("res://rail/passenger.gdshader")
	mask.material_override.set_shader_parameter("grain",grain)
	return worker

func waiting_room(s):
	var p=root3(stage,Vector3(s*15.41,0,3.76),-s*PI*.5)
	var blind=root3(self,p.position,p.rotation.y)
	blinds.append(blind)
	box(blind,Vector3(0,1.47,.12),Vector3(10.29,2.94,.101),"59615b",5)
	box(blind,Vector3(0,.097,.18),Vector3(10.28,.137,.051),DARK,4)
	signboard(blind,Vector3(0,1.732,.22),3.5,"候 车 室    封 闭","WAITING   ROOM",AMBER)
	for side in [-1,1]:
		box(p,Vector3(5.19*side,1.64,-.932),Vector3(.164,3.28,2.32),CAB,2,true)
	box(p,Vector3(0,3.139,0),Vector3(10.56,.44,.49),CAB,4)
	hit(p,Vector3(0,1.5,0),Vector3(10.43,3.,.151))
	for h in [.35,1.08,2.46]: beam(p,Vector3(-5.14,h,0),Vector3(5.14,h,0),.036,STEEL)
	# Empty, visibly installed seating replaces the non-hazard crowd in B2.
	for j in 3:
		var x=(j-1)*3.32
		box(p,Vector3(x,2.735,-.814),Vector3(2.918,.071,.11),"aa9769",4)
		box(p,Vector3(x,.46,-1.21),Vector3(2.58,.115,.399),"424940",4)
		box(p,Vector3(x,.622,-1.403),Vector3(2.58,.29,.085),"4f5549",4)
		for u in [-1,1]:
			box(p,Vector3(x+u*.919,.239,-1.21),Vector3(.09,.448,.124),"30362f",4)
	box(p,Vector3(0,2.706,-.746),Vector3(.52,.033,.043),"a88d47",-1,false,.57)
	light(p,Vector3(0,2.38,-.79),"d9b07b",.29,3.18)

func dispatch_layout():
	var board_face=signboard(stage,Vector3(0,2.59,10.70),4.25,"04   南 闸 打 票","出票口   ·   南厅",AMBER)
	dispatch_board=board_face.get_child(-1)
	var strips_at=[
		[Vector3(-.77,.012,15.18),Vector3(-.77,.012,11.28)],
		[Vector3(-1.29,.012,14.27),Vector3(-6.91,.012,14.27)],
		[Vector3(1.29,.012,14.27),Vector3(6.91,.012,14.27)],
		[Vector3(.74,.012,8.96),Vector3(.74,.012,-.67)]
	]
	for i in strips_at.size():
		var path=root3(self,Vector3.ZERO)
		path.name=["GateTiles","WestTractionTiles","EastTapeTiles","Window04Tiles"][i]
		route_marks.append(path)
		var a:Vector3=strips_at[i][0]
		var b:Vector3=strips_at[i][1]
		var axis:Vector3=(b-a).normalized()
		var side:Vector3=Vector3(-axis.z,0,axis.x)
		var color:String=["e6b870","b8c28c","addaad","e6b870"][i]
		var n:int=clampi(roundi(a.distance_to(b)/.62),4,17)
		for j in n:
			var at:Vector3=a.lerp(b,float(j)/float(n-1))
			var shank:Vector3=at-axis*.163
			beam(path,shank+side*.105,at,.039,color)
			beam(path,shank-side*.105,at,.039,color)
		path.hide()

func dispatch_access(b):
	var traction:bool=b.lights==15
	var telegraph:bool=b.heard==4
	var flags:int=(1 if b.phase==S.ENTRY else 0) | (2 if b.phase==S.CHECK and not traction else 0) | (4 if b.phase==S.CHECK and not telegraph else 0) | (8 if b.phase==S.CHECK and traction and telegraph else 0)
	if flags==route_code:return
	route_code=flags
	for i in route_marks.size(): route_marks[i].visible=bool(flags&(1<<i))
	dispatch_board.text="出票口   ·   南厅" if flags==1 else ("两翼检修   ·   西牵引 / 东电报" if flags in [2,4,6] else ("走中线   ·   04人工复核" if flags==8 else "04 线   ·   南闸"))

func update_rail(game,dt):
	var r=game.game
	var b=r.service
	var t=r.time_passed
	var phase=b.phase
	var age=t-b.stamp
	var opening=phase==S.BOARD
	var hunt=phase==S.RUN
	var unveil=phase==S.REFUND
	var show=unveil or hunt
	var rejected=t-b.rejected_at
	var soft=lighting.reduced or lighting.cotton
	if phase!=last:
		if phase==S.ENTRY:
			last_hit=-30.
			last_bad=-30.
		if phase==S.CHECK: sound("print",null,-9.).pitch_scale=.61
		if phase==S.PRINTING: sound("rail_rip",null,-11.)
		if unveil: sound("motor",null,-10.).pitch_scale=.74
		if hunt: sound("rail_scream",null,-10.).pitch_scale=.693
		if opening: sound("rail_arrive",null,-7.)
		last=phase
		thump=false
		footfall=-1
	if hunt and age>S.WINDUP:
		var stride=floori((age-S.WINDUP)*11./PI)
		if stride!=footfall:
			footfall=stride
			sound("step%d"%(stride%4),r.keeper_pos+Vector3.UP*.11,-6.).pitch_scale=.59
	if b.caught_at>last_hit:
		last_hit=b.caught_at
		if t-last_hit<.65: sound("rail_scream",null,-8.)
	if b.rejected_at>last_bad:
		last_bad=b.rejected_at
		if rejected<.69: sound("rail_rip",null,-8.)
	if phase in [S.PRINTING,S.RUN] and age>1.22 and not thump:
		thump=true
		sound("rail_glass",null,-9.)
	var raised=smoothstep(0.,1.74,age) if unveil else (1. if hunt else 0.)
	for i in 2: blinds[i].position.y=raised*3.
	dispatch_access(b)
	for i in strips.size():
		var strip=strips[i]
		strip.visible=show
		if show:
			strip.scale.y=maxf(.01,raised*(.69+.31*sin(i*5.6)))
			strip.rotation.z=.12*sin(2.*t+i*6.47)
	board.position.y=3.4*smoothstep(0.,1.96,age) if opening else 0.
	entrance.position.y=0. if phase==S.ENTRY else -1.2
	gate.collision_layer=1 if phase==S.ENTRY else 0
	gate_light.light_energy=2.09 if hunt or phase==S.ENTRY else .21
	show_tickets(b,age,soft)
	receipt.visible=phase==S.PRINTING and age>S.READ-.37
	receipt.position.z=-2.968+.251*smoothstep(S.READ-.37,S.READ,age)
	imprint.update(self,game,dt)
	people_label.text="请 勿 靠 近 黄 线" if opening else "末班车    /    候车人数   %02d"%(26 if show else 0)
	for i in 3:
		var active=(i==1 and phase in [S.CHECK,S.PRINTING]) or (i!=1 and unveil)
		var seen=clerk_visible(b,i,rejected)
		var size=smoothstep(.0,.75,rejected if unveil else age) if seen else 0.
		for j in 2: curtains[i*2+j].scale.x=maxf(.04,1.-.93*size)
		glasses[i].set_shader_parameter("frost",lerpf(.74,.13,size))
		glasses[i].set_shader_parameter("lift",smoothstep(.33,.62,age) if hunt and seen else 0.)
		lamps04[i].light_energy=.94 if active else .33
		lamps04[i].light_color=Color("ff481e") if hunt else Color("ffc383")
	var dark=1. if hunt else .57 if unveil else .0
	var hit=exp(-6.*absf(age-1.26)) if phase in [S.PRINTING,S.RUN] else 0.
	for f in fixtures:
		var lamp=f[0]
		var depth=lamp.global_position.z
		var dim=clampf(dark+hit,0.,1.)*(.44 if soft else .89)
		var color=Color("ffb665" if lighting.cotton else "ee5030") if hunt else Color("91c2d1") if opening else Color("96bcae") if unveil else Color("edd2a1") if f[3] else Color("c9ecda")
		if imprint.safelight>0. and b.photo_floor(lamp.global_position):
			color=color.lerp(Color("ff9f53" if soft else "f35e38"),imprint.safelight)
		lamp.light_color=color
		lamp.light_energy=f[1]*(1.-dim if not hunt or depth<0 else .85)
		for tube in f[2]: tube.visible=not (dim>.58 and depth<6.)
	lighting.alarm=dark
	env.fog_light_color=Color("708d86").lerp(Color("964432"),.87 if hunt else .0)
	env.fog_density=.047 if hunt else (.037 if unveil and not soft else .033)
	env.ambient_light_energy=.197 if lighting.cotton else .071
	env.tonemap_exposure=lighting.brightness*(1.-hit*(.13 if soft else .39))
	whisper.volume_db=move_toward(whisper.volume_db,-62.,dt*71.)
	alarm.volume_db=-11. if hunt and not lighting.cotton else -60.
	clerk.pose(self,r)
	var prev=train.turn_at
	train.update(self,b,t,game.current)
	if prev<0. and train.turn_at>=0.:
		sound("rail_rip",null,-10.).pitch_scale=.57
	if not lighting.cotton and train.turn_at>=0 and not train.gone:
		whisper.volume_db=-11.
	return maxf(hit*.51,.54+.36*clampf(1.-game.current.distance_to(r.keeper_pos)/7.,0.,1.) if hunt else .0)

func clerk_visible(b,i,rejected):
	return i==b.office and (b.phase==S.PRINTING or b.phase==S.RUN or (b.phase==S.REFUND and rejected<1.85))

var passengers
var conductor
func dress(on):
	clerk.dress(on)
	if on and not passengers:
		passengers=preload("res://office/cotton.gd").new()
		var crowd=[]
		for person in train.outside: crowd.append(person.get_child(-1))
		passengers.riders(crowd)
	if passengers: passengers.wear(on)
	if on and not conductor:
		conductor=preload("res://office/cotton.gd").new()
		conductor.double_mask(train.extra,3)
	if conductor: conductor.wear(on)

func sound(key,pos=null,vol=-8.,loop=false):
	if lighting.cotton and not loop:
		var cue=preload("res://office/cotton.gd").CUES.get(key,"")
		if cue!="": return super.sound(cue,pos,minf(-13.,vol-3.),false)
	return super.sound(key,pos,vol,loop)
