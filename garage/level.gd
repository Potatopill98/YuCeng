extends "res://interior.gd"

const T = preload("res://garage/traffic.gd")
const Effects = preload("res://garage/effects.gd")
const Art = preload("res://garage/art.gd")
const GREEN = "287869"
const PALE = "c5c3b5"
const GOLD = "f6ba45"
const PAINT = "e5debd"
const IRON = "364140"
const PIPE = "9a3325"
const SIGNAL = "ec512a"
const AQUA = "86ffd6"
const FILES = [
	[Vector3(-3.25,1.29,18.13),"保洁交接","23:46    地下车场已清空。","23:57    横道上发现推车。","监控里车轮都锁着。","明天别去捡。站在黄线后面，","看对面柱子上的光。"],
	[Vector3(22.34,1.32,7.22),"排水工单","04 门积水，已停用。","开泵后循轮印向西复查。","玻璃响三声，就把手电打开。","一直照着它的脸。","昨晚它从柱子后面又出来了。"],
	[Vector3(-12.4,1.49,-19.71),"交班存根","23:57    入场车辆     零","23:57    离场车辆     壹","车牌号一栏始终是空的。","前一班把最后一张凭条","塞进了浴室的 047 号柜。"]
]
var lighting = preload("res://office/lighting.gd").new()
var effects = Effects.new()
var watcher = preload("res://garage/window.gd").new()
var booth_call = preload("res://garage/booth_call.gd").new()
var slab = ShaderMaterial.new()
var screen: Label3D
var pump_text: Label3D
var door_text: Label3D
var shutter
var shutter_body
var door
var door_body
var gate
var wet = 1.
var phase = -1
var gate_light
var cabin_light
var pump_light
var lift_doors=[]
var lift_digits
var lift_lamp
var lift_sound=-1
var lift_sign
var capacity
var signal_lamps=[]
var shutter_time=0.
var door_time=0.

var floor_finish

func build(source, with_sound: bool=true):
	grain=source.grain
	font=source.font
	heavy=source.heavy
	lighting.brightness=source.lighting.brightness
	lighting.reduced=source.lighting.reduced
	if has_meta(&"fixed_garage"):
		bind_garage()
		if with_sound:
			effects.start_audio(self)
			watcher.build(self)
			booth_call.build(self)
		return
	var world=WorldEnvironment.new()
	add_child(world)
	world.environment=env
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("122425")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("b7d2cd")
	env.ambient_light_energy=.071
	env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
	env.glow_enabled=true
	env.glow_intensity=.38
	env.glow_hdr_threshold=1.1
	env.fog_enabled=true
	env.fog_density=.029
	env.fog_light_color=Color("85b5ae")
	env.fog_light_energy=.086
	env.ssao_enabled=true
	env.ssao_radius=1.15
	env.ssao_intensity=3.2
	env.ssao_light_affect=.82
	env.adjustment_enabled=true
	env.adjustment_saturation=.83
	env.adjustment_contrast=1.11
	stage=root3(self,Vector3.ZERO)
	stage.name="Parking_B1"
	floor_finish=box(stage,Vector3(0,-.1,0),Vector3(58,.2,56),"646d66",0,true)
	slab.shader=preload("res://garage/slab.gdshader")
	slab.set_shader_parameter("grain",grain)
	floor_finish.material_override=slab
	box(stage,Vector3(0,3.91,0),Vector3(58,.22,56),"959789")
	for s in [-1,1]:
		wall(0,28*s,58,.22)
		wall(29*s,0,.22,56)
	wall(-22.5,-6,13,.34)
	wall(8.5,-6,41,.34)
	parking()
	service_details()
	ceiling()
	entrance()
	ramp()
	wash()
	toll()
	for file in FILES:
		var p=file[0]
		box(stage,p,Vector3(.36,.49,.028),"543c28")
		box(stage,p+Vector3.BACK*.019,Vector3(.321,.447,.012),PAINT)
		box(stage,p+Vector3(0,.226,.03),Vector3(.146,.063,.016),STEEL,4)
		label(stage,p+Vector3(0,.14,.027),file[1],.00068,"792c1a",true,false)
		for i in 6:
			box(stage,p+Vector3(0,.079-i*.039,.026),Vector3(.24 if i!=5 else .13,.006,.003),IRON)
		box(stage,p+Vector3(.088,-.14,.031),Vector3(.061,.062,.005),"a12f16").rotation.z=.21
	box(stage,Vector3(-3.25,.81,18.068),Vector3(.054,1.1,.052),IRON)
	batch_static()
	effects.build(self,with_sound)
	if with_sound:
		watcher.build(self)
		booth_call.build(self)

func garage_paths(nodes: Array) -> Array:
	var paths := []
	for node in nodes: paths.append(get_path_to(node))
	return paths

func garage_nodes(paths: Array) -> Array:
	var nodes := []
	for path in paths: nodes.append(get_node(path))
	return nodes

func freeze_garage():
	var lighting_world: WorldEnvironment = find_children("*","WorldEnvironment",false,false)[0]
	lighting_world.environment.resource_local_to_scene=true
	slab.resource_local_to_scene=true
	set_meta(&"fixed_garage",{
		"cabin":get_path_to(cabin_light),"version":2,"world":get_path_to(lighting_world),"stage":get_path_to(stage),
		"floor_finish":get_path_to(floor_finish),"blocks":blocks,"shadows":garage_paths(shadow_lamps),
		"screen":get_path_to(screen),"pump_text":get_path_to(pump_text),"door_text":get_path_to(door_text),
		"shutter":get_path_to(shutter),"shutter_body":get_path_to(shutter_body),
		"door":get_path_to(door),"door_body":get_path_to(door_body),"gate":get_path_to(gate),
		"gate_light":get_path_to(gate_light),"pump_light":get_path_to(pump_light),
		"lift_doors":garage_paths(lift_doors),"lift_digits":get_path_to(lift_digits),
		"lift_lamp":get_path_to(lift_lamp),"lift_sign":get_path_to(lift_sign),
		"capacity":get_path_to(capacity),"signals":garage_paths(signal_lamps),"effects":effects.freeze_geometry(self)
	})

func bind_garage():
	var fixed: Dictionary=get_meta(&"fixed_garage")
	assert(fixed.version==2)
	cabin_light=get_node(fixed.cabin)
	env=get_node(fixed.world).environment
	stage=get_node(fixed.stage)
	floor_finish=get_node(fixed.floor_finish)
	slab=floor_finish.material_override
	slab.set_shader_parameter("grain",grain)
	blocks=fixed.blocks.duplicate()
	shadow_lamps=garage_nodes(fixed.shadows)
	screen=get_node(fixed.screen)
	pump_text=get_node(fixed.pump_text)
	door_text=get_node(fixed.door_text)
	shutter=get_node(fixed.shutter)
	shutter_body=get_node(fixed.shutter_body)
	door=get_node(fixed.door)
	door_body=get_node(fixed.door_body)
	gate=get_node(fixed.gate)
	gate_light=get_node(fixed.gate_light)
	pump_light=get_node(fixed.pump_light)
	lift_doors=garage_nodes(fixed.lift_doors)
	lift_digits=get_node(fixed.lift_digits)
	lift_lamp=get_node(fixed.lift_lamp)
	lift_sign=get_node(fixed.lift_sign)
	capacity=get_node(fixed.capacity)
	signal_lamps=garage_nodes(fixed.signals)
	effects.rebind_geometry(self,fixed.effects)




func wall(x,z,w,d):
	box(stage,Vector3(x,1.9,z),Vector3(w,3.8,d),PALE,0,true)
	for band in [[.68,1.36,GREEN],[1.51,.08,GREEN],[.09,.18,IRON]]:
		box(stage,Vector3(x,band[0],z),Vector3(w+.03,band[1],d+.03),band[2])

func stripe(x,z,w,d,c,y=.004):
	return box(stage,Vector3(x,y,z),Vector3(w,.005,d),c)

func sign_at(x,y,z,width,title,col="134139",ink=PAINT):
	var board=root3(stage,Vector3(x,y,z))
	box(board,Vector3.ZERO,Vector3(width,.59,.085),col)
	for side in [-1,1]:
		box(board,Vector3(0,.264*side,.045),Vector3(width-.07,.015,.006),ink)
		box(board,Vector3((width*.5-.042)*side,0,.045),Vector3(.015,.54,.006),ink)
	label(board,Vector3(0,-.005,.051),title,minf(.00368,width/(title.length()*89.)),ink,true)
	return board

func hanging(x,z,w,s):
	for dx in [-1,1]:
		box(stage,Vector3(x+dx*w*.37,3.19,z),Vector3(.026,1.18,.026),IRON)
	return sign_at(x,2.54,z,w,s)

func column(x,z,tag):
	var p=root3(stage,Vector3(x,0,z))
	box(p,Vector3(0,1.9,0),Vector3(1.04,3.8,1.04),PALE,0,true)
	box(p,Vector3(0,3.49,0),Vector3(1.48,.44,1.48),"938f82")
	box(p,Vector3(0,1.04,0),Vector3(1.06,2.08,1.06),GREEN)
	box(p,Vector3(0,2.22,0),Vector3(1.06,.054,1.06),GREEN)
	box(p,Vector3(0,.5,0),Vector3(1.08,1.,1.08),IRON)
	for side in [-1,1]:
		var face=root3(p,Vector3.ZERO,PI if side<0 else 0.)
		label(face,Vector3(0,1.66,.536),tag,.0052,PAINT,true,false)
		label(face,Vector3(0,1.22,.536),"B1   /   岭川",.00148,PAINT,true,false)
		for corner in [-1,1]:
			var post=root3(face,Vector3(.5*corner,.51,.5),PI*.25*corner)
			box(post,Vector3.ZERO,Vector3(.19,1.02,.14),BLACK)
			for k in 4: box(post,Vector3(0,k*.24-.34,.072),Vector3(.19,.119,.012),GOLD)

func rail(x,z,w):
	for k in range(0,int(w)+1,2):
		box(stage,Vector3(x-w*.5+k,.5,z),Vector3(.078,1.,.078),GOLD)
	for y in [.27,.87]:
		box(stage,Vector3(x,y,z),Vector3(w,.09,.09),GOLD)
		for k in range(int(w)):
			box(stage,Vector3(x-w*.5+k+.5,y,z),Vector3(.32,.094,.094),BLACK)
	hit(stage,Vector3(x,.5,z),Vector3(w,1.,.14))

func parking():
	for lane in [15,1,-13,-23]:
		for side in [-1,1]:
			stripe(0,lane+side*2.14,56,.105,GOLD)
			stripe(0,lane+side*2.34,56,.042,GOLD)
		for k in range(-26,27,4):
			stripe(k,lane,1.6,.075,PAINT)
	for at in [Vector2(0,15),Vector2(18,1),Vector2(-14,-13),Vector2(11,-23)]:
		for i in range(-3,4): stripe(at.x+i*.47,at.y,.24,3.78,PAINT,.009)
	for side in [-1,1]:
		rail(side*7.5,18,10.)
		stripe(side*7.5,18.6,10.,.09,GOLD)
		for i in 15:
			stripe(side*(3+i*.64),18.32,.14,.56,GOLD).rotation.y=.62
	for row in 4:
		var z=[20,10,-3,-16.25][row]
		for i in 6:
			var x=-20+i*8
			if row==1 and abs(x)==20: continue
			if row==3 and x==-12: continue
			column(x,z,["A","B","C","D"][row]+("%02d" % (i+1)))
	for z in [20.6,7.8,-3.6]:
		for i in range(-9,10):
			var x=i*2.85
			if absf(x)<4 or (z<0 and x< -9) or (z==7.8 and (x< -9 or x>14)): continue
			stripe(x,z,.08,4.7,PAINT)
			stripe(x+.7,z+2.35,1.45,.08,PAINT)
			for dx in [.48,1.78]:
				box(stage,Vector3(x+dx,.066,z+1.73),Vector3(.62,.132,.17),BLACK)
				box(stage,Vector3(x+dx,.12,z+1.73),Vector3(.29,.054,.178),GOLD)
	for z in [12.,-9.6]:
		stripe(0,z,55,.24,IRON)
	Art.drains(self)
	for x in [-19,-6,6,18]:
		sign_at(x,1.98,-5.79,4.2,"←  04   收费出口" if x> -16 else "04   出口  →")
		for y in [.5,1.07]: beam(stage,Vector3(x-2,y,-5.65),Vector3(x+2,y,-5.65),.05,PIPE)

func service_details():
	# The car returns through service shutters that stay closed to pedestrians.
	for loc in [[-28.78,15.,PI/2],[28.78,-13.,-PI/2],[-28.78,-23.,PI/2],[-24.,-5.77,0.],[-24.,-6.23,PI]]:
		var p=root3(stage,Vector3(loc[0],0,loc[1]),loc[2])
		box(p,Vector3(0,1.32,0),Vector3(4.16,2.64,.08),"303b39",5)
		box(p,Vector3(0,2.8,0),Vector3(4.45,.32,.29),IRON)
		label(p,Vector3(0,1.35,.06),"车 辆 专 用",.004,GOLD,true,false)
		for s in [-1,1]:
			box(p,Vector3(2.12*s,1.32,0),Vector3(.17,2.64,.17),IRON)
			for i in 6:
				box(p,Vector3(2.12*s,.21+i*.38,.09),Vector3(.17,.17,.012),GOLD)
			box(p,Vector3(1.7*s,2.81,.17),Vector3(.24,.078,.045),SIGNAL,-1,false,2.)
		light(p,Vector3(0,2.64,.56),"ff5f24",.61,4.)
	for x in [-24,25]:
		var z=-6 if x<0 else 8
		for s in [-1,1]: stripe(x+s*2.14,z,.085,14,GOLD)
	for x in [-26,0,26]:
		var p=root3(stage,Vector3(x,0,-5.6))
		if x==-26: p.position.x=-27.5
		box(p,Vector3(0,1.32,0),Vector3(.78,1.16,.38),"993021",0,true)
		box(p,Vector3(0,1.39,.2),Vector3(.66,.84,.034),IRON)
		for side in [-1,1]:
			beam(p,Vector3(side*.16,1.04,.23),Vector3(side*.16,1.58,.23),.108,PIPE,0)
			box(p,Vector3(side*.16,1.62,.23),Vector3(.14,.07,.08),BLACK)
		label(p,Vector3(0,1.88,.21),"消 火 栓",.00169,PAINT,true)
	for pair in [[-9,18],[9,18],[15,6],[-16.65,-4.3],[8,-19.1],[14,-19.1]]:
		var p=root3(stage,Vector3(pair[0],0,pair[1]))
		box(p,Vector3(0,.05,0),Vector3(.4,.1,.4),BLACK)
		var cone=CylinderMesh.new()
		cone.bottom_radius=.177
		cone.top_radius=.043
		cone.height=.65
		var m=MeshInstance3D.new()
		p.add_child(m)
		m.mesh=cone
		m.position.y=.419
		m.material_override=material(SIGNAL)
		for y in [.34,.52]:
			beam(p,Vector3(0,y,0),Vector3(0,y+.066,0),.181-(y-.096)*.203,PAINT,0)
	# The staff passage is tiled like the shower room on the other side.
	for s in [-1,1]:
		box(stage,Vector3(11+2.98*s,1.29,-26.72),Vector3(.05,2.58,2.51),PALE,2)
	box(stage,Vector3(11,2.61,-26.72),Vector3(6,.11,2.57),PALE)
	box(stage,Vector3(11,1.28,-27.84),Vector3(6,2.56,.04),PALE,2)

func ceiling():
	for z in range(-24,25,8):
		box(stage,Vector3(0,3.61,z+2.7),Vector3(58,.39,.45),"948f7c")
		for x in range(-24,25,8):
			var lamp=root3(stage,Vector3(x,3.25,z))
			box(lamp,Vector3(0,.04,0),Vector3(1.84,.093,.32),IRON)
			for s in [-1,1]:
				box(lamp,Vector3(.7*s,.31,0),Vector3(.019,.56,.019),IRON)
			var active=posmod(x/8+z/4,5)!=1 and not (z==8 and abs(x)==8) and not (z==0 and x==0)
			# Leave the center aisle and interaction pools lit; let the perimeter recede.
			var standby: bool = active and z==0 and abs(x)==24
			for d in [-.082,.082]:
				box(lamp,Vector3(0,-.02,d),Vector3(1.68,.045,.054),"a3c0ac" if standby else ("d5fff1" if active else "726e59"),-1,false,.63 if standby else (3.6 if active else 0.))
			if active and not standby:
				var bulb=light(stage,Vector3(x,2.96,z),"c9ffed" if z!= -16 else "ffddaa",1.15,6.84)
				bulb.omni_attenuation=1.08
	for x in [-22,-14,-6,2,10,18,26]:
		for i in 2:
			var dx=x+i*.29
			beam(stage,Vector3(dx,3.1,-28),Vector3(dx,3.1,28),.09 if not i else .047,PIPE if not i else IRON,0)
		for z in range(-26,27,4):
			box(stage,Vector3(x+.14,3.,z),Vector3(.61,.046,.073),IRON)
			for s in [-1,1]: box(stage,Vector3(x+.14+.27*s,3.4,z),Vector3(.021,.8,.03),IRON)
			beam(stage,Vector3(x,3.1,z-.07),Vector3(x,3.1,z+.07),.115,"641f14",0)
	for z in [-18,-4,9,20]:
		beam(stage,Vector3(-29,2.91,z),Vector3(29,2.91,z),.067,PIPE,0)
		for x in range(-24,25,4):
			beam(stage,Vector3(x,2.91,z),Vector3(x,2.73,z),.026,PIPE)
			box(stage,Vector3(x,2.72,z),Vector3(.094,.017,.094),STEEL)

func entrance():
	lift_lamp=light(self,Vector3(0,2.02,22.9),"ffa246",.46,3.)
	lift_sign=root3(self,Vector3(0,1.83,22.46))
	box(lift_sign,Vector3.ZERO,Vector3(.66,.29,.05),BLACK)
	lift_digits=label(lift_sign,Vector3(0,0,.03),"↓ 00",.00246,"ff7228",true)
	for s in [-1,1]:
		var leaf=root3(self,Vector3(.93*s,0,22.34))
		lift_doors.append(leaf)
		box(leaf,Vector3(0,1.24,0),Vector3(1.855,2.46,.09),"a0947d",4)
		for x in [-.87,.87]:
			box(leaf,Vector3(x,1.24,.05),Vector3(.018,2.46,.015),IRON)
		for y in [.18,.24,1.12,1.16]:
			box(leaf,Vector3(0,y,.05),Vector3(1.85,.018,.015),IRON)
		label(leaf,Vector3(0,1.31,.059),"岭川市总务处" if s<0 else "核载  04 人",.00173,PAINT,true,false)
		wall(s*2.04,25.1,.26,5.8)
		box(stage,Vector3(s*1.87,1.31,22.2),Vector3(.21,2.62,.23),STEEL,4)
		for i in 4:
			box(stage,Vector3(s*1.87,1.24,22.95+i*1.21),Vector3(.055,2.48,1.18),"967e5f",4)
		beam(stage,Vector3(s*1.76,.93,22.8),Vector3(s*1.76,.93,27.3),.04,STEEL)
	box(stage,Vector3(0,2.54,25),Vector3(4,.23,5.8),IRON)
	box(stage,Vector3(0,2.41,24),Vector3(2.71,.04,.63),"ffdeb1",-1,false,2.)
	light(stage,Vector3(0,2.18,24),"ffca7d",.95,5.)
	hanging(0,19.4,4.6,"B1   /   03 洗车间   →")
	sign_at(-5.,1.4,17.88,3.45,"黄线内等候",IRON,GOLD)
	sign_at(5.,1.4,18.06,3.45,"当心来车",IRON,GOLD)
	for x in [-5,5]: box(stage,Vector3(x,.75,18),Vector3(.06,1.5,.07),IRON)
	for i in 2:
		stripe(0,20.75+i*.18,3.6,.06,GOLD)
	var panel=sign_at(0,1.82,27.65,2.5,"",BLACK,SIGNAL)
	panel.rotation.y=PI
	label(panel,Vector3(0,0,.052),"B1   /   23:57",.0031,SIGNAL,true)

func ramp():
	for z in [5.65,10.35]: wall(-20.5,z,16.9,.23)
	var portal=hanging(-13,8,4.1,"↑  出口    STREET")
	portal.rotation.y=PI/2
	for x in [-15,-19,-23,-27]:
		box(stage,Vector3(x,2.65,8),Vector3(.36,.34,4.54),IRON)
		box(stage,Vector3(x,2.45,8),Vector3(.12,.04,2.6),"ff963e",-1,false,1.8)
		light(stage,Vector3(x,2.15,8),"ffa344",.57,4.)
		for s in [-1,1]:
			stripe(x,8+.58*s,.14,1.5,GOLD).rotation.y=s*.64
	sign_at(-17,1.45,10.51,6.5,"坡上下来还是这儿。跟湿轮印走。","493d2d")

func wash():
	wall(21.26,6.63,3.66,.32)
	sign_at(20.88,2.44,7.24,4.3,"03 洗车间  /  排水泵")
	for n in 3:
		var x=21.+n*.8
		Art.pump_plate(self,x,n+1)
		box(stage,Vector3(x,1.32,6.94),Vector3(.65,1.63,.16),IRON,5)
		for i in 4: beam(stage,Vector3(x-.2,1.98-i*.4,7.05),Vector3(x+.2,1.98-i*.4,7.05),.035,PIPE)
	control(T.PUMP)
	pump_text=label(stage,T.PUMP+Vector3(0,.17,.23),"积水  /  启泵",.00132,GOLD,true)
	pump_light=light(stage,T.PUMP+Vector3(0,.3,.56),"ff9938",.68,3.6)
	for i in 3:
		var p=Vector3(21+i*.81,0,8.3)
		beam(stage,p,p+Vector3.UP*.96,.32,"206687",0)
		hit(stage,p+Vector3.UP*.48,Vector3(.61,.96,.61))
		for y in [.12,.72]: beam(stage,p+Vector3.UP*y,p+Vector3.UP*(y+.085),.33,PAINT,0)
	hanging(-14,-5.4,3.92,"04    /    收费亭  ↑")
	shutter=root3(self,Vector3(-14,0,-6))
	box(shutter,Vector3(0,1.37,0),Vector3(4.04,2.74,.19),"69736d",5)
	box(shutter,Vector3(0,.12,0),Vector3(4.06,.24,.21),GOLD)
	label(shutter,Vector3(0,1.37,.11),"积水封闭\n东侧洗车间排水",.0033,PAINT,true)
	shutter_body=hit(self,Vector3(-14,1.4,-6),Vector3(4,2.8,.34),false)
	light(stage,Vector3(-14,2.23,-4.4),"ff9e45",1.12,5.)

func control(p):
	box(stage,p,Vector3(1.02,.91,.39),IRON,0,true)
	box(stage,p+Vector3(0,.16,.204),Vector3(.88,.41,.026),BLACK)
	for s in [-1,1]:
		var button=p+Vector3(s*.23,-.215,.21)
		beam(stage,button,button+Vector3.BACK*.08,.104,BLACK)
		box(stage,button+Vector3.BACK*.089,Vector3(.129,.129,.035),AQUA if s>0 else SIGNAL,-1,false,1.24)
	box(stage,p-Vector3.UP*.91,Vector3(.28,.94,.26),IRON,4,true)

func toll():
	# A lit cabin recessed behind the payment terminal.
	var cabin=root3(stage,Vector3(-11,0,-20.57))
	box(cabin,Vector3(0,.49,0),Vector3(4,.98,1.46),GREEN,0,true)
	box(cabin,Vector3(0,1.45,-.69),Vector3(4,2.9,.09),"c49559",0,true)
	box(cabin,Vector3(0,2.88,0),Vector3(4.47,.24,1.94),GREEN)
	box(cabin,Vector3(0,1.01,.72),Vector3(4,.095,.36),STEEL,4)
	for x in [-1.97,-.87,.87,1.97]: box(cabin,Vector3(x,1.88,.68),Vector3(.064,1.81,.082),IRON)
	for i in 8:
		box(cabin,Vector3(-1.8+i*.086,1.21,0),Vector3(.079,.37,.28),"774534" if i%2 else "93755b")
	label(cabin,Vector3(.55,1.78,-.63),"内部车辆\n凭票放行",.00272,BLACK,true,false)
	hit(cabin,Vector3(0,1.6,0),Vector3(4,1.6,1.4))
	cabin_light=light(stage,Vector3(-11,2.26,-20.27),"ffbc66",1.62,5.)
	sign_at(-11,2.58,-19.77,4.2,"出口收费   /   04",IRON,GOLD)
	control(T.BOOTH)
	screen=label(stage,T.BOOTH+Vector3(0,.16,.23),"场内车辆  001",.00149,AQUA,true)
	box(stage,Vector3(0,.62,-20.92),Vector3(.52,1.24,.52),GOLD,0,true)
	gate=root3(self,Vector3(0,1.,-20.92))
	for i in 12: box(gate,Vector3(0,0,-.19-i*.35),Vector3(.12,.16,.35),SIGNAL if i%2 else PAINT)
	gate_light=light(stage,Vector3(0,1.49,-20.92),"ff4d1a",.71,3.)
	var counter=root3(stage,Vector3(-3.1,0,-20.75))
	for s in [-1,1]:
		box(counter,Vector3(s*1.26,1.2,0),Vector3(.075,2.4,.075),IRON,4,true)
	box(counter,Vector3(0,1.98,0),Vector3(3.5,1.32,.16),IRON)
	box(counter,Vector3(0,1.98,.085),Vector3(3.36,1.19,.027),BLACK)
	label(counter,Vector3(0,2.33,.107),"岭川内部车场   /   总位  328",.00189,PAINT,true)
	capacity=label(counter,Vector3(0,1.89,.107),"",.00285,GOLD,true)
	for s in [-1,1]:
		wall(11+s*3.15,-26.65,.24,2.6)
		rail(11+s*7.,-19.6,10.)
		var x=11+s*2.4
		box(stage,Vector3(x,1.,-19.6),Vector3(.094,2.,.094),IRON,4,true)
		box(stage,Vector3(x,1.7,-19.6),Vector3(.46,.71,.24),BLACK)
		for i in 2:
			var lamp=oval(stage,Vector3(x,1.85-.31*i,-19.46),Vector3(.25,.25,.06),SIGNAL if i==0 else AQUA,-1,2.)
			signal_lamps.append(lamp)
	door=root3(self,Vector3(11,0,-25.38))
	box(door,Vector3(0,1.32,0),Vector3(6.16,2.64,.18),GREEN,5)
	door_body=hit(self,Vector3(11,1.3,-25.38),Vector3(6.16,2.6,.18),false)
	door_text=label(stage,Vector3(11,2.88,-25.14),"职工通道   /   等待放行",.0033,GOLD,true)
	light(stage,Vector3(11,2.19,-26.2),"9adfff",1.87,5.)
	sign_at(11,1.7,-27.76,4.6,"02   /   职工浴室   ↑")

func status(t):
	if phase!=t.phase:
		shutter_time=0. if t.phase==T.DRAIN else (1. if t.checkpoint else shutter_time)
		if t.phase!=T.CLEAR: door_time=0.
	phase=t.phase
	set_openings(0.)
	pump_text.text="积水  /  启泵" if phase==T.DRAIN else "04   已排水"
	pump_light.light_color=Color("ff9938" if phase==T.DRAIN else AQUA)
	screen.text=["04  积水封闭","场内车辆  001","正在放行…","场内车辆  000"][phase]
	capacity.text="余位 328   场内 000" if phase==T.CLEAR else "余位 327   场内 001"
	for i in signal_lamps.size(): signal_lamps[i].visible=(i%2==int(phase==T.CLEAR))
	gate_light.light_color=Color("ff4d1a" if phase<T.LEAVING else AQUA)
	door_text.text="职工通道   /   已开放" if phase==T.CLEAR else "职工通道   /   等待放行"
	door_text.modulate=Color(AQUA if phase==T.CLEAR else GOLD)

# Both collision and geometry are stepped by physics, even with a low render FPS.
func set_openings(dt):
	if phase!=T.DRAIN: shutter_time=minf(1.,shutter_time+dt*.85)
	if phase==T.CLEAR: door_time=minf(1.,door_time+dt)
	shutter.position.y=2.75*smoothstep(0.,1.,shutter_time)
	door.position.y=2.75*smoothstep(0.,1.,door_time)
	shutter_body.collision_layer=1 if shutter.position.y<1.8 else 0
	door_body.collision_layer=1 if door.position.y<1.8 else 0

func update_scene(r,dt,here):
	var t=r.traffic
	var clock=r.time_passed
	var slide=smoothstep(2.68,T.OPEN_AT,clock) if not t.checkpoint else 1.
	lift_doors[0].position.x=-.93-slide*1.91
	lift_doors[1].position.x=.93+slide*1.91
	lift_sign.position.x=-slide*1.91
	lift_sign.visible=slide<.985
	var index=mini(5,int(clock*2.1))
	if slide<1.:
		lift_digits.text=["↓ 00","↓ 01","↓ 02","↓ 03","↓ 04","B1"][index]
		if lift_sound!=index: sound("chime" if index==5 else "punch",null,-15. if index==5 else -28.)
	lift_sound=index
	lift_lamp.light_energy=.43*(1.-slide)
	gate.rotation.x=move_toward(gate.rotation.x,1.5 if phase>=T.LEAVING else 0.,dt*1.32)
	var target_water=1. if phase==T.DRAIN else 0.
	if wet!=target_water:
		wet=move_toward(wet,target_water,dt*.36)
		slab.set_shader_parameter("water",wet)
	var fear=watcher.update(self,r,dt,here)
	booth_call.update(self,r)
	lighting.alarm=move_toward(lighting.alarm,maxf(fear,1. if t.warning(here) else 0.),dt*4.)
	var shade=fear*(.18 if lighting.reduced else .52)
	env.ambient_light_energy=.205 if lighting.cotton else .071
	env.tonemap_exposure=lighting.brightness*(1.11-shade*.17 if lighting.cotton else 1.-shade)
	env.fog_light_color=Color("85b5ae").lerp(Color("ffc997" if lighting.cotton else "c54834"),shade)
	effects.animate(self,r,dt,here)
	return lighting.alarm

func sound(key,pos=null,vol=-8.,loop=false):
	if lighting.cotton and not loop:
		var cue=preload("res://office/cotton.gd").CUES.get(key,"")
		if cue!="": return super.sound(cue,pos,minf(-13.,vol-3.),false)
	return super.sound(key,pos,vol,loop)
