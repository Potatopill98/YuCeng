extends "res://staticload/fixtures.gd"
## Local origin is the midpoint of the test well. South = feed, north = receiving,
## west = the only egress. All four moving gates are real collision bodies.
const L:= -RIG.DROP
const RED:=Color("#d4553d")
const BLUE:=Color("#a8cfc8")
var car_a:AnimatableBody3D
var car_b:AnimatableBody3D
var freight:AnimatableBody3D
var gates:Array[AnimatableBody3D]=[]
var thresholds:Array[AnimatableBody3D]=[]
var pivot:Array[Node3D]=[]
var belts:Array[Node3D]=[]
var leaves:Array[AnimatableBody3D]=[]
var outer_light:OmniLight3D
var stripe:OmniLight3D
var clockhands:Array[Node3D]=[]
var readings:Array[Label3D]=[]
var wheels:Array[Node3D]=[]
var lever:Node3D
var cord:Node3D
var south_indicator:Label3D
var rear_indicator:Label3D
var reset_indicator:Label3D
var side_indicator:Label3D
var hot:OmniLight3D
var service:OmniLight3D
var rail_glow:OmniLight3D
var dry:OmniLight3D
var previous:=-1
var wall:StaticBody3D

func build(root:Node3D,grain:ImageTexture)->void:
	prepare(grain)
	wall=StaticBody3D.new()
	root.add_child(wall)
	_shell()
	_detail()
	car_a=_car(root,RIG.A,0.0,true)
	car_b=_car(root,RIG.B,L,false)
	_cart(root)
	_egress(root)
	_sheaves()
	_indicators()
	preload("res://staticload/dressing.gd").new().build(self)
	assemble()

func _wall(at:Vector3,size:Vector3,col:=WALL)->void:
	panel(wall,at,size,col,.42)
	solid(wall,at,size)

func _shell()->void:
	deck(wall,0,0,8.2,14.4,11.6)
	deck(wall,0,L,-8.2,14.4,11.6)
	deck(wall,-9.35,L,0,8.30,4.8)
	_wall(Vector3(0,1.32,14.15),Vector3(14.7,12.5,.30))
	_wall(Vector3(0,1.32,-14.15),Vector3(14.7,12.5,.30))
	_wall(Vector3(7.35,1.32,0),Vector3(.30,12.5,28))
	for z in [-8.2,8.2]:
		_wall(Vector3(-7.35,1.32,z),Vector3(.30,12.5,11.6))
	_wall(Vector3(-7.35,3.30,0),Vector3(.30,8.5,4.8))
	_wall(Vector3(-13.59,L+1.36,0),Vector3(.21,3.0,4.8))
	for s in [-1,1]:
		_wall(Vector3(-9.35,L+1.36,s*2.53),Vector3(8.30,3.0,.26))
	_wall(Vector3(-9.35,L+2.88,0),Vector3(8.30,.28,4.8))
	panel(wall,Vector3(0,-7.1,0),Vector3(14.7,.24,28.0),INK)
	panel(wall,Vector3(0,7.6,0),Vector3(14.7,.24,28.0),STEEL)
	for k in [1,-1]:
		var y:=0.0 if k==1 else L
		var z:float=k*2.48
		for x in [-6.2,6.2]:guard(wall,Vector3(x,y,z),2.0)
		guard(wall,Vector3(0,y,z),1.60)
		for x in [-3,3]:
			panel(wall,Vector3(x,y+.007,k*2.73),Vector3(4.34,.014,.11),YELLOW)
			for i in 10:
				panel(wall,Vector3(x-1.95+i*.42,y+.016,k*2.73),Vector3(.14,.006,.11),INK)
		for x in [-3.46,-2.54]:
			panel(wall,Vector3(x,y+.021,k*5.5),Vector3(.085,.046,6.2),COLD)
			for n in 10:
				panel(wall,Vector3(x,y+.028,k*(2.59+.62*n)),Vector3(.21,.032,.10),STEEL)
		for dx in [-.96,.96]:
			panel(wall,Vector3(-3+dx,y+.012,k*5.7),Vector3(.046,.012,6.48),YELLOW)
	# A solid threshold suspends visitors in front of the rail, not the wheel bogie.
	for i in 3:
		panel(wall,Vector3(-3,.02,3.52+.15*i),Vector3(1.82,.013,.075),YELLOW)
	for x in [-5.39,-.61,.61,5.39]:
		for z in [-2.14,2.14]:
			panel(wall,Vector3(x,.08,z),Vector3(.19,13.6,.19),STEEL)
			for face in [-.11,.11]:
				panel(wall,Vector3(x,.075,z+face),Vector3(.35,13.6,.05),INK)
			for i in range(-5,7):
				panel(wall,Vector3(x,i,z+.151),Vector3(.21,.050,.03),YELLOW if i%3==0 else COLD)
	for z in [-12,-7,-2,2,7,12]:
		panel(wall,Vector3(0,7.05,z),Vector3(14.4,.48,.41),INK)
		for x in [-6.94,6.94]:
			if x<0 and abs(z)==2:continue
			panel(wall,Vector3(x,1.8,z),Vector3(.36,10.8,.46),STEEL)
			panel(wall,Vector3(x,1.8,z+.25),Vector3(.41,10.8,.09),INK)
	# Well cheeks close off the void below each docking floor.
	panel(wall,Vector3(0,-3.6,2.55),Vector3(14.4,6.5,.26),INK)
	panel(wall,Vector3(0,-5.5,-2.55),Vector3(14.4,3.1,.26),INK)
	solid(wall,Vector3(0,-3.6,2.61),Vector3(14.4,6.5,.26))

func _detail()->void:
	# Faded mint tile skirt, supply conduits, valves and wall anchors.
	for x in [-7.11,7.11]:
		for s in [-1,1]:
			var y:=0.0 if s==1 else L
			panel(wall,Vector3(x,y+.71,s*8.2),Vector3(.045,1.42,11.56),Color("#375450"),.14)
			for j in 2:
				panel(wall,Vector3(x,y+1.42+j*.08,s*8.2),Vector3(.055,.036,11.56),YELLOW)
			for j in 3:
				panel(wall,Vector3(x*.934,y+2.16+.21*j,s*8.2),Vector3(.15,.13,11.52),OXIDE if j==0 else STEEL)
			for j in 6:
				panel(wall,Vector3(x*.918,y+2.36,s*(3.03+j*2.0)),Vector3(.19,.76,.075),INK)
	for x in [-5.5,5.5]:
		panel(wall,Vector3(x,5.39,0),Vector3(.4,.16,27.94),INK)
		for z in range(-12,14,3):
			panel(wall,Vector3(x,6.23,z),Vector3(.045,1.72,.045),STEEL)
	for z in [-12.77,-8.55,-4.08]:
		for x in [-5.7,5.7]:
			panel(wall,Vector3(x,L+.89,z),Vector3(.90,1.78,.92),STEEL)
			solid(wall,Vector3(x,L+.89,z),Vector3(.90,1.78,.92))
			for face in [-1,1]:
				for i in 4:
					panel(wall,Vector3(x,L+1.12+i*.081,z+face*.47),Vector3(.57,.031,.034),INK)
				panel(wall,Vector3(x+.24,L+.82,z+face*.49),Vector3(.06,.20,.065),COLD)
	for x in [-3.0,3.0]:
		for z in [5.7,11.5,-6.5,-11.7]:
			var y:=3.83 if z>0 else .33
			for side in [-.81,.81]:
				panel(wall,Vector3(x+side,(7.1+y)*.5,z),Vector3(.028,7.1-y,.028),STEEL)
			panel(wall,Vector3(x,y,z),Vector3(1.88,.16,.31),INK)
			panel(wall,Vector3(x,y-.092,z),Vector3(1.74,.04,.20),BLUE if z>0 else BONE,2.0)
			if z>0 or z> -9.0:
				var fixture:=lamp(wall,Vector3(x,y-.26,z),1.62,7.4,BLUE if z>0 else Color("#e6bc87"))
				if x<0 and z<0: dry=fixture
		var title:="甲  ·  试重" if x<0 else "乙  ·  随车"
		var en:="A   TEST" if x<0 else "B   RIDE"
		plaque(wall,Vector3(x,3.56,2.34),Vector2(2.69,.57),title,en,.0059,0.0,YELLOW if x<0 else BLUE)
		for dx in [-1.14,1.14]:
			panel(wall,Vector3(x+dx,5.28,2.34),Vector3(.037,3.47,.048),INK)
	# The gripping edge and the transfer dog pick up the same warm work light.
	stripe=lamp(wall,Vector3(-3,2.58,8.28),1.35,3.89,Color("#f5bb6b"))
	for x in [-3.93,-2.07]:
		panel(wall,Vector3(x,.064,3.53),Vector3(.18,.128,.42),OXIDE)
		panel(wall,Vector3(x,.14,3.53),Vector3(.132,.04,.22),YELLOW,2.0)
	var cap:="岭 川 市  ·  静 载 检 验 场"
	plaque(wall,Vector3(-3,2.93,8.98),Vector2(4.26,.58),cap,"LINGCHUAN   /   LOAD TEST",.0049)
	for x in [-4.88,-1.12]:
		panel(wall,Vector3(x,4.99,8.98),Vector3(.036,4.14,.036),STEEL)
	plaque(wall,Vector3(-3,2.39,8.98),Vector2(4.26,.47),"黄线交车     乙笼下行     撤场前归零","HAND OFF AT STRIPE  /  RIDE B  /  CHECK ZERO",.0041)
	for d in [-.7,.7]:panel(wall,Vector3(-3+d,L+.20,-8.39),Vector3(.19,.40,.25),OXIDE)
	plaque(wall,Vector3(3,L+1.86,-8.84),Vector2(3.2,.84),"卸车后，空笼应归零。\n请到左侧复核甲笼。","After unloading: check zero.\nInspect car A to your left.",.0051)
	for x in [1.62,4.38]:
		panel(wall,Vector3(x,L+.94,-8.84),Vector3(.084,1.87,.10),STEEL)
	solid(wall,Vector3(3,L+1.1,-8.84),Vector3(3.2,2.2,.14))
	for x in range(-2,5):
		panel(wall,Vector3(x,L+.012,-5.36),Vector3(.63,.023,.09),YELLOW)
	for i in 3:
		panel(wall,Vector3(-1.73,L+.012,-4.37+.48*i),Vector3(.09,.023,.27),YELLOW)
	for x in [-8.41,-11.74]:
		panel(wall,Vector3(x,L+2.69,0),Vector3(.21,.071,1.70),JADE,2.0)
		var glow_leaf:=lamp(wall,Vector3(x,L+2.43,0),.97,4.5,JADE)
		if x< -11.0:outer_light=glow_leaf
	for z in [-1.4,1.4]:
		panel(wall,Vector3(-10.1,L+.02,z),Vector3(6.69,.026,.08),JADE,.82)
	for i in 7:
		panel(wall,Vector3(-13.40,L+1.31,-1.92+.64*i),Vector3(.11,2.62,.62),Color("#36544c"))
	plaque(wall,Vector3(-13.30,L+1.70,0),Vector2(2.56,.52),"四号井   ·   交接间","SHAFT 04   /   CHANGE",.0053,PI*.5,JADE)
	hot=lamp(wall,Vector3(-2.85,L+2.45,-1.39),.84,5.6,Color("#ed9766"))
	rail_glow=lamp(wall,Vector3(-2.85,2.33,.85),1.18,6.36,Color("#e7ae6b"))
	service=lamp(wall,Vector3(3,2.35,.2),1.63,6.66,BLUE)
	lamp(wall,Vector3(3,L+2.2,.38),1.06,5.23,Color("#99c1b8"))
	lamp(wall,Vector3(0,5.45,.13),2.5,7.08,Color("#89a6a7"))

func _egress(root:Node3D)->void:
	# Physical sliding doors, not a fade in the middle of an open corridor.
	for sign_z in [-1,1]:
		_wall(Vector3(-11.07,L+1.16,sign_z*1.965),Vector3(.37,2.32,.87),STEEL)
		panel(wall,Vector3(-10.86,L+1.16,sign_z*1.58),Vector3(.09,2.32,.13),INK)
		var leaf:=motor(root,Vector3(-11.07,L,sign_z*.763))
		leaves.append(leaf)
		solid(leaf,Vector3(0,1.14,0),Vector3(.09,2.28,1.526))
		panel(leaf,Vector3(0,1.14,0),Vector3(.09,2.28,1.522),Color("#3c544e"))
		panel(leaf,Vector3(.062,1.14,-sign_z*.708),Vector3(.038,2.28,.067),YELLOW)
		for height in [.17,.87,1.93]:
			panel(leaf,Vector3(.061,height,0),Vector3(.038,.058,1.37),COLD)
		for j in 4:
			panel(leaf,Vector3(.065,1.43+j*.072,0),Vector3(.042,.041,.89),INK)
	_wall(Vector3(-11.07,L+2.49,0),Vector3(.37,.43,3.06),STEEL)
	panel(wall,Vector3(-10.86,L+2.45,0),Vector3(.09,.043,2.58),JADE,2.0)

func _car(root:Node3D,x:float,y:float,is_a:bool)->AnimatableBody3D:
	var b:=motor(root,Vector3(x,y,0))
	panel(b,Vector3(0,-.15,0),Vector3(4.39,.30,4.78),Color("#5e6c68"),.12)
	solid(b,Vector3(0,-.15,0),Vector3(4.4,.30,4.80))
	for s in [-1,1]:
		panel(b,Vector3(0,-.11,s*2.395),Vector3(4.32,.20,.027),OXIDE if is_a else BLUE)
		panel(b,Vector3(0,.01,s*2.21),Vector3(4.18,.02,.066),YELLOW)
		panel(b,Vector3(s*2.10,.02,0),Vector3(.064,.02,4.42),YELLOW)
		# Raise the shared observation header; the discharge is visible through
		# the inter-car opening instead of directly behind the old crossmember.
		var viewing:bool=is_a and s==1
		panel(b,Vector3(s*2.12,3.425 if viewing else 2.69,0),Vector3(.14,.158 if viewing else .21,4.65),STEEL)
		if viewing:
			for z in [-2.25,.0,2.25]:
				panel(b,Vector3(s*2.12,3.065,z),Vector3(.12,.82,.12),STEEL)
		panel(b,Vector3(0,2.69,s*2.25),Vector3(4.22,.22,.14),STEEL)
		for side in [-1,1]:
			panel(b,Vector3(side*2.12,1.35,s*2.25),Vector3(.12,2.7,.12),STEEL)
			panel(b,Vector3(side*2.12,1.11,s*2.25),Vector3(.15,.21,.16),YELLOW)
		if is_a:
			panel(b,Vector3(s*.46,.014,0),Vector3(.082,.048,4.76),COLD)
		else:
			guard(b,Vector3(s*2.13,0,0),4.48,true,s==-1)
	if is_a:
		guard(b,Vector3(2.13,0,0),4.48,true)
		_bar(b,Vector3(0,0,2.28),false)
		panel(b,Vector3(1.49,2.66,.67),Vector3(.093,.082,1.38),STEEL)
		panel(b,Vector3(1.49,1.72,1.31),Vector3(.055,1.90,.055),RED)
		panel(b,Vector3(1.49,.83,1.31),Vector3(.33,.085,.082),RED)
		reset_indicator=plaque(b,Vector3(1.49,1.53,1.31),Vector2(.98,.235),"回座绳","",.00315,PI)
	else:
		panel(b,Vector3(-1.83,.64,.12),Vector3(.36,1.28,.51),STEEL)
		solid(b,Vector3(-1.83,.64,.12),Vector3(.36,1.28,.51))
		cord=part(b,Vector3(-1.82,1.26,.12))
		panel(cord,Vector3(.065,.18,0),Vector3(.066,.39,.066),COLD)
		panel(cord,Vector3(.065,.37,0),Vector3(.31,.078,.082),RED)
		plaque(b,Vector3(-1.69,1.7,.15),Vector2(.97,.33),"卸车索","UNLOAD",.0037)
		for side in [-1,1]:
			panel(b,Vector3(-.60+side*.97,.017,0),Vector3(.058,.022,1.94),BLUE,2.0)
			panel(b,Vector3(-.60,.017,.97*side),Vector3(1.94,.022,.065),BLUE,2.0)
	return b

func _bar(b:AnimatableBody3D,origin:Vector3,cross:bool)->void:
	var rot:=Vector3(0,PI*.5 if cross else 0.0,0)
	for level in [1.18,1.43]:
		panel(b,origin+Vector3.UP*level,Vector3(4.20,.094,.09),YELLOW,.8,rot)
	for n in range(-4,5):
		panel(b,origin+Vector3(n*.46,1.30,0).rotated(Vector3.UP,rot.y),Vector3(.083,.335,.105),INK,.8,rot)
	solid(b,origin+Vector3.UP*1.55,Vector3(.15,.86,4.49) if cross else Vector3(4.27,.86,.15))

func _cart(root:Node3D)->void:
	for origin in [Vector3(3,0,2.49),Vector3(3,L,-2.49),Vector3(-3,L,-2.49),Vector3(-3,0,2.49)]:
		var sill:=motor(root,origin)
		_bar(sill,Vector3.ZERO,false)
		thresholds.append(sill)
	for i in RIG.Gate.size():
		var g:=motor(root,Vector3.ZERO)
		_bar(g,Vector3.ZERO,i==RIG.Gate.SIDE_A)
		gates.append(g)
	freight=motor(root,Vector3(-3,0,RIG.START))
	panel(freight,Vector3(0,.30,0),Vector3(1.29,.16,1.62),OXIDE)
	for h in 4:
		panel(freight,Vector3(0,.454+h*.138,0),Vector3(1.095,.126,1.18),Color("#48504b") if h%2==0 else Color("#333f40"))
		for s in [-1,1]:
			panel(freight,Vector3(.551*s,.456+h*.138,0),Vector3(.035,.047,.19),YELLOW)
	for s in [-1,1]:
		panel(freight,Vector3(.54*s,.938,0),Vector3(.043,.038,1.19),YELLOW,2.0)
		panel(freight,Vector3(.40*s,.662,.77),Vector3(.059,.65,.070),YELLOW)
		panel(freight,Vector3(.352*s,.664,0),Vector3(.068,.57,1.21),OXIDE)
		for end in [-1,1]:
			var wheel:=part(freight,Vector3(.462*s,.169,.54*end))
			wheels.append(wheel)
			for n in 6:
				panel(wheel,Vector3.ZERO,Vector3(.18,.257,.096),INK,.85,Vector3(PI*n/6,0,0))
			panel(wheel,Vector3(.099*s,0,0),Vector3(.046,.211,.054),COLD)
	panel(freight,Vector3(0,.976,.775),Vector3(1.04,.070,.085),YELLOW,2.0)
	for s in [-1,1]:
		panel(freight,Vector3(.506*s,.976,.775),Vector3(.086,.094,.102),INK)
		for n in 4:
			panel(freight,Vector3((.149+n*.061)*s,.976,.775),Vector3(.024,.079,.098),Color("#82532b"))
		panel(freight,Vector3(.396*s,.855,.803),Vector3(.072,.16,.036),Color("#e8bf72"),2.0)
	plaque(freight,Vector3(0,.657,.63),Vector2(.743,.258),"240 kg","",.0037)
	plaque(freight,Vector3(.577,.663,.00),Vector2(1.04,.381),"240 kg","",.0050,PI*.5,YELLOW)
	solid(freight,Vector3(0,.49,.00),Vector3(1.26,.98,1.59))

func _sheaves()->void:
	for x in [-3.0,3.0]:
		var drum:=part(wall,Vector3(x,5.72,0))
		pivot.append(drum)
		for j in 14:
			var angle:=j*TAU/14.0
			for z in [-.42,.42]:
				panel(drum,Vector3(.96*cos(angle),.96*sin(angle),z),Vector3(.13,.45,.12),OXIDE if j%7==0 else COLD,.81,Vector3(0,0,angle))
			if j%2==0:panel(drum,Vector3(.52*cos(angle),.52*sin(angle),0),Vector3(.97,.085,.67),STEEL,.89,Vector3(0,0,angle))
		panel(drum,Vector3.ZERO,Vector3(.37,.37,1.52),INK)
		for s in [-1,1]:
			panel(wall,Vector3(x,6.51,s*.85),Vector3(.21,1.73,.22),INK)
			panel(wall,Vector3(x,5.74,s*.85),Vector3(.43,.43,.15),YELLOW)
	for z in [-.42,.42]:
		panel(wall,Vector3(0,6.68,z),Vector3(6,.078,.052),COLD)
	for b in [car_a,car_b]:
		var x:float=-.96 if b==car_a else .96
		# Continuous steel strips end at the drums throughout the 3.60 m stroke.
		# The ferrules belong to the car and keep their actual pitch, not a scale.
		var suspension:=part(b,Vector3(x,2.93,0))
		belts.append(suspension)
		for z in [-.42,.42]:
			panel(b,Vector3(x,2.79,z),Vector3(.36,.32,.31),OXIDE)
			panel(suspension,Vector3(0,.50,z),Vector3(.097,1.0,.069),STEEL)
			for n in 12:
				panel(b,Vector3(x,3.04+.218*n,z),Vector3(.142,.076,.098),BONE if n%5==0 else INK)
		panel(b,Vector3(0,2.68,0),Vector3(4.20,.23,1.01),STEEL)
		panel(b,Vector3(0,2.55,.19),Vector3(1.01,.048,.143),BLUE if b==car_b else BONE,2.0)

func _indicators()->void:
	# Two faces share one mechanical reading. Lower one is read while facing +Z.
	for n in 2:
		var at:=Vector3(0,1.58,2.93) if n==0 else Vector3(-.24,L+1.71,-2.97)
		var stand:=part(wall,at)
		if n==1:stand.rotation.y=PI
		panel(stand,Vector3(0,-.86,0),Vector3(.25,1.68,.20),STEEL)
		panel(stand,Vector3.ZERO,Vector3(1.22,1.18,.18),Color("#745d42"))
		panel(stand,Vector3(0,0,.108),Vector3(1.14,1.10,.05),INK)
		solid(wall,at-Vector3.UP*.51,Vector3(1.22,2.08,.24))
		if n==0:label3(stand,Vector3(0,.428,.155),"甲笼 · 载重","A   LOAD",.00368)
		else:label3(stand,Vector3(0,.428,.155),"甲笼 · 空载归零","A   EMPTY = 0 kg",.00318)
		for j in 13:
			var ang:float=lerpf(1.18,-1.18,j/12.0)
			panel(stand,Vector3(-sin(ang)*.39,cos(ang)*.39-.115,.159),Vector3(.021,.077 if j%3==0 else .043,.026),YELLOW if j<4 else BONE,2.0,Vector3(0,0,ang))
		var dial:=part(stand,Vector3(0,-.112,.193))
		panel(dial,Vector3(0,.169,0),Vector3(.033,.362,.032),Color("#f18a53"),2.0)
		clockhands.append(dial)
		readings.append(label3(stand,Vector3(0,-.334,.151),"000 kg","",.0052,0.0,JADE))
	south_indicator=plaque(wall,Vector3(3,2.43,2.48),Vector2(2.32,.38),"乙笼未到","",.0046)
	rear_indicator=plaque(wall,Vector3(-3,L+2.52,-2.47),Vector2(3.39,.42),"空笼复核","",.00482,PI)
	side_indicator=plaque(wall,Vector3(-4.87,L+2.1,0),Vector2(2.47,.42),"闸闭","",.00451,PI*.5)
	lever=part(wall,Vector3(-1.47,L+.98,-3.30))
	panel(wall,Vector3(-1.47,L+.67,-3.23),Vector3(.46,1.34,.40),OXIDE)
	solid(wall,Vector3(-1.47,L+.67,-3.23),Vector3(.46,1.34,.40))
	panel(lever,Vector3(0,.12,-.172),Vector3(.076,.43,.084),COLD)
	panel(lever,Vector3(0,.36,-.186),Vector3(.48,.108,.124),RED,2.0)
	for dx in [-.248,.248]:panel(lever,Vector3(dx,.36,-.186),Vector3(.038,.12,.13),INK)
	plaque(wall,Vector3(-1.47,L+.78,-3.486),Vector2(.75,.31),"抱闸","BRAKE",.0041,PI)

func sync(r,dt:float,en:bool)->void:
	car_a.position.y=r.a_y()
	car_b.position.y=r.b_y()
	var gap:=smoothstep(.0,1.0,r.exit_slide)
	for i in 2:leaves[i].position.z=(-1.0 if i==0 else 1.0)*(.763+gap*1.52)
	outer_light.light_energy=.97+gap*.91
	freight.position=Vector3(-3,r.cart_y(),r.cart)
	for w in wheels:w.rotation.x=(r.cart-RIG.START)/.142
	for d in pivot:d.rotation.z=r.stroke/.96
	belts[0].scale.y=5.72-2.93-r.a_y()
	belts[1].scale.y=5.72-2.93-r.b_y()
	for n in RIG.Gate.size():
		var origin:=Vector3(3,r.b_y(),2.28)
		if n==RIG.Gate.BACK_B:origin=Vector3(3,r.b_y(),-2.28)
		if n==RIG.Gate.BACK_A:origin=Vector3(-3,r.a_y(),-2.28)
		if n==RIG.Gate.SIDE_A:origin=Vector3(-5.11,r.a_y(),0)
		gates[n].position=origin+Vector3.UP*1.62*smoothstep(0.0,1.0,r.gates[n])
	for i in 3:
		thresholds[i].position.y=(0.0 if i==0 else L)+1.62*smoothstep(0.0,1.0,r.gates[i])
	for node in clockhands:node.rotation.z=lerpf(1.18,-1.18,r.load_a/RIG.CART_KG)
	for read in readings:
		var value:="%03d kg"%roundi(r.load_a)
		if read.text!=value:read.text=value
	lever.rotation.x=move_toward(lever.rotation.x,-1.14 if r.latched else 0.0,dt*3.0)
	cord.rotation.x=move_toward(cord.rotation.x,1.28 if r.phase>=RIG.Phase.OFFLOAD else 0.0,dt*3.6)
	var cue:=1.0 if r.phase>=RIG.Phase.WEIGH else 0.0
	dry.light_energy=move_toward(dry.light_energy,1.62-.91*cue,dt*.90)
	var unload:float=1.0 if r.phase==RIG.Phase.OFFLOAD else 0.0
	hot.light_energy=move_toward(hot.light_energy,.84+cue*1.57+unload*2.0,dt*2.40)
	rail_glow.light_energy=1.18-.65*r.stroke/RIG.DROP
	service.light_energy=move_toward(service.light_energy,1.63-.71*cue,dt*.7)
	stripe.light_energy=move_toward(stripe.light_energy,.6 if r.phase>=RIG.Phase.LOAD else 1.35,dt*.55)
	var side_clear:bool=r.gates[RIG.Gate.SIDE_A]>=1.0
	var code:int=r.phase*8+int(en)*4+int(r.latched)*2+int(side_clear)
	if previous==code:return
	previous=code
	var open:bool=r.phase==RIG.Phase.BOARD
	south_indicator.text=("BOARD" if en else "乙笼到站") if open else ("STAND BY" if en else "请候梯")
	south_indicator.modulate=JADE if open else YELLOW
	var safe:bool=r.phase==RIG.Phase.SAFE
	side_indicator.text=("SERVICE EXIT" if en else "检修通道  ·  已开") if side_clear else ("GATE OPENING" if en else "检修门开启中") if safe else ("LOCKED" if en else "检修通道  ·  已闭")
	side_indicator.modulate=JADE if side_clear else YELLOW
	rear_indicator.text="A   /   VERIFY TARE" if en else "甲笼  ·  卸毕应归零"
	rear_indicator.modulate=JADE if safe else YELLOW
	rear_indicator.pixel_size=.00418
	reset_indicator.text="RESET CORD" if en else "回座绳"
	match r.phase:
		RIG.Phase.RUNAWAY:reset_indicator.text="A RISING" if en else "甲笼反升"
		RIG.Phase.CAUGHT:reset_indicator.text="PULL CORD" if en else "拉绳回座"
		RIG.Phase.RESET:reset_indicator.text="LOWERING" if en else "正在回座"
	match r.phase:
		RIG.Phase.WEIGH:
			if r.latched:rear_indicator.text="BRAKE ARMED" if en else "抱闸待扣"
		RIG.Phase.WARN:rear_indicator.text="BRAKE FIRST" if en else "先抱闸，再进笼"
		RIG.Phase.RUNAWAY:rear_indicator.text="A RISING" if en else "甲笼反升"
		RIG.Phase.CAUGHT:rear_indicator.text="CATCH ENGAGED" if en else "安全钳已咬合"
		RIG.Phase.RESET:rear_indicator.text="LOWERING TO DOCK" if en else "甲笼回座中"
		RIG.Phase.SAFE:rear_indicator.text="LOCKED" if en else "制动销已落"
