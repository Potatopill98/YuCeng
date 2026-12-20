extends "res://interior.gd"

const PAPER = preload("res://office/paper.gdshader")
const Lore = preload("res://lore/slips.gd")
const StoryPrinter=preload("res://lore/receipt_printer.gd")
var room_receipt
var saw_office_progress=false

const INK = "252922"
const WOOD = "785234"
const OAK = "bd9062"
const IVORY = "e2dbb5"
const TANGERINE = "ffad50"
const PETROL = "245044"
const HEIGHT = 3.04
const BOARD = Vector3(0,1.48,7.75)
const LIFT = Vector3(0,1.4,14.74)
const PANELS = [Vector3(-17.73,1.46,0), Vector3(17.73,1.46,0), Vector3(0,1.46,-14.73)]
const LETTERS = ["A","B","C"]
const SECTORS = ["西档案室","东文印室","北会议室"]
const MARKS = ["○","△"]
const STARTS = [Vector3(0,0,12.5),Vector3(-1.3,0,12),Vector3(1.3,0,12),Vector3(.67,0,13.36)]
var board_text: Label3D
var elevator_text: Label3D
var indicators = []
var lights = []
var panels = []
var elevator_doors = []
var grid = AStarGrid2D.new()
var open_cells = []
var rng = RandomNumberGenerator.new()
var lift_open = false
var enabled_count = 0
var props = preload("res://office/props.gd").new()
var warning_lights = []
var switch_lights = []
var lighting = preload("res://office/lighting.gd").new()


func material(hex,k=0,glow=0.0):
	var mat = super.material(hex,k,glow)
	if mat is ShaderMaterial and mat.shader != PAPER:
		mat.shader = PAPER
		var color = Color(hex)
		mat.set_shader_parameter("pigment",Vector3(color.r,color.g,color.b))
		mat.set_shader_parameter("kind",k)
		mat.set_shader_parameter("grain",grain)
	return mat

func build():
	if has_meta(&"fixed_office"):
		bind_fixed()
		install_night_notice()
		install_office_receipt()
		return
	rng.seed = 41107
	props.g = self
	init_environment()
	box(stage,Vector3(0,-.1,0),Vector3(36,.2,30),"93754a",11,true)
	box(stage,Vector3(0,HEIGHT+.08,0),Vector3(36,.16,30),"c7c1a1",12)
	layout()
	furniture()
	ceiling()
	duty_station()
	for i in 3:
		switch_box(i)
	elevator()
	lighting.prepare(self)
	batch_static()
	build_grid()
	props.title_set()
	install_night_notice()
	install_office_receipt()

func install_office_receipt():
	var assembly=elevator_text.get_parent()
	room_receipt=StoryPrinter.install(assembly,Vector3(1.43,1.84,.307),0.,heavy,"轿内有记录","LiftReceipt")
	room_receipt.reveal_radius=4.60
	room_receipt.playback_rate=.78

func install_night_notice():
	if stage.has_node("NightMaintenanceNotice"): return
	var mount=root3(stage,Vector3(.72,1.184,8.337),-.09)
	mount.name="NightMaintenanceNotice"
	var card=box(mount,Vector3.ZERO,Vector3(1.17,.36,.018),"b99c6a",-1,false,.023)
	card.cast_shadow=0
	card.visibility_range_end=13.
	for i in 3:
		var line=label(mount,Vector3(0.,.112-i*.111,.012),Lore.BOARD[i],.00093,
			"733927" if i==2 else "302a21",i<2)
		line.visibility_range_end=13.

func init_environment():
	var world = WorldEnvironment.new()
	add_child(world)
	world.environment = env
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("211e11")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("ffe7ae")
	env.ambient_light_energy = .063
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = .93
	env.glow_enabled = true
	env.glow_intensity = .24
	env.glow_hdr_threshold = 1.05
	env.ssao_enabled = true
	env.ssao_radius = 1.0
	env.ssao_intensity = 3.5
	env.ssao_light_affect = .82
	env.fog_enabled = true
	env.fog_density = .027
	env.fog_light_color = Color("cfb471")
	env.fog_light_energy = .128
	env.adjustment_enabled = true
	env.adjustment_saturation = .77
	env.adjustment_contrast = 1.115
	var data = FileAccess.get_file_as_bytes("res://station.bin")
	var img = Image.create_from_data(1024,1024,false,Image.FORMAT_RGBA8,data)
	img.generate_mipmaps()
	grain = ImageTexture.create_from_image(img)
	font.font_names = ["Microsoft YaHei","Noto Sans CJK SC","SimHei"]
	heavy.font_names = font.font_names
	heavy.font_weight = 700
	stage = root3(self,Vector3.ZERO)
	stage.name = "EmptyOffice"

func partition(x,z,w,d):
	box(stage,Vector3(x,HEIGHT*.5,z),Vector3(w,HEIGHT,d),"e3be6d",10,true)
	box(stage,Vector3(x,.078,z),Vector3(w+.05,.156,d+.05),"513824",13)
	box(stage,Vector3(x,.161,z),Vector3(w+.062,.019,d+.062),OAK,13)
	box(stage,Vector3(x,HEIGHT-.046,z),Vector3(w+.047,.092,d+.047),"ae9565",13)

func layout():
	for s in [-1,1]:
		partition(0,s*15.13,36.5,.26)
		partition(s*18.13,0,.26,30)
		partition(s*4.8,11.4,.4,7.2)
		partition(s*4.8,3.8,.4,3.2)
		partition(s*4.8,-5,.4,5.6)
		partition(s*7.8,2.4,5.7,.38)
		partition(s*8.5,-2.4,3.8,.38)
		partition(s*12,8.4,.38,7.2)
		partition(s*12,-8.6,.38,8.8)
		partition(s*14.4,-4.32,4.8,.35)
		partition(s*3.5,-10.2,3.7,.35)
		partition(s*9.45,-10.2,2.3,.35)
		partition(s*2.85,3.62,.94,1.36)
		partition(s*2.85,-4.8,.94,1.36)
		partition(s*15,7.2,1.16,1.16)
		partition(s*9,6.6,.72,.72)
		partition(s*8.9,-6.6,.72,.72)
		partition(s*15,-10.8,1.16,1.16)
		partition(s*2.85,10.8,.94,1.36)
		blind(Vector3(s*3.6,1.62,14.95),PI,1.86)
		blind(Vector3(s*17.96,1.65,10),-s*PI/2,6.55)
		blind(Vector3(s*17.96,1.65,-10),-s*PI/2,5.32)
		blind(Vector3(s*7.8,1.65,-14.95),0,5.6)
		var zone = "A" if s<0 else "B"
		var title = "档 案 室" if s<0 else "文 印 室"
		signpost(Vector3(s*8.1,2.53,0),-s*PI/2,zone+"     "+title,2.35)
		signpost(Vector3(s*12.5,2.53,0),s*PI/2,"总 台    /    电 梯    ↑",2.4)
		signpost(Vector3(s*8,2.53,7.1),0,zone+" 区       ↑",1.9)
		signpost(Vector3(s*7,2.53,-8.9),PI,"↑     "+zone+" 区",1.9)
		signpost(Vector3(s*6.65,2.53,-12),-s*PI/2,"会 议 室    C",2.25)
		wall_id(Vector3(s*2.85,1.6,11.49),0,"00","层   /   FLOOR")
		wall_id(Vector3(s*2.85,1.6,4.31),0,zone,"← 档案" if s<0 else "文印 →")
		wall_id(Vector3(s*2.85,1.6,-5.49),PI,"00","电梯  ↑")
		wall_id(Vector3(s*11.78,1.6,6.7),-s*PI/2,zone,"档案  ↑" if s<0 else "文印  ↑")
		for i in 5:
			var a = root3(stage,Vector3(s*17.97,0,2.4+i*.55),-s*PI/2)
			box(a,Vector3(0,1.2,0),Vector3(.49,2.4,.12),WOOD,13)
	signpost(Vector3(0,2.57,-7.5),0,"C      北  /  会 议 室",2.48)
	signpost(Vector3(0,2.57,2),PI,"总 台    /    电 梯    ↑",2.48)
	signpost(Vector3(0,2.57,2),0,"←  A      C  ↑     B  →",2.95)
	partition(0,7.15,1.5,.62)

func wall_id(pos,yaw,code,sub):
	var a = root3(stage,pos,yaw)
	label(a,Vector3(0,.12,0),code,.008,"573519",true,false)
	label(a,Vector3(0,-.29,.003),sub,.00155,"49341f",true,false)
	box(a,Vector3(0,-.171,.002),Vector3(.58,.018,.008),"683a18")

func signpost(pos,yaw,title,w):
	var a = root3(stage,pos,yaw)
	for side in [-1,1]:
		beam(a,Vector3(side*w*.39,.17,0),Vector3(side*w*.39,HEIGHT-pos.y,0),.009,INK)
	box(a,Vector3.ZERO,Vector3(w,.38,.082),INK)
	box(a,Vector3(0,0,.046),Vector3(w-.044,.33,.014),PETROL,-1,false,.23)
	box(a,Vector3(-w*.5+.058,0,.055),Vector3(.058,.33,.016),TANGERINE,-1,false,1.3)
	label(a,Vector3(0,0,.061),title,.00239,IVORY,true)

func blind(pos,yaw,w):
	var a = root3(stage,pos,yaw)
	box(a,Vector3.ZERO,Vector3(w,1.91,.08),WOOD,13)
	box(a,Vector3(0,0,.046),Vector3(w-.1,1.8,.02),"4a493a")
	for i in 28:
		var slat = box(a,Vector3(0,.856-.063*i,.09),Vector3(w-.09,.064,.034),"bda77d")
		slat.rotation.x = -.59 if i!=21 else -.2
	for i in [-1,0,1]:
		box(a,Vector3(w*.41*i,0,.14),Vector3(.018,1.78,.01),"907854")
	box(a,Vector3(0,-.95,.08),Vector3(w+.12,.054,.29),IVORY)
	beam(a,Vector3(w*.5-.16,.83,.16),Vector3(w*.5-.16,-.51,.16),.007,"463720")

func ceiling():
	for x in range(-3,4):
		for z in range(-2,3):
			var pt = Vector3(x*5.1,HEIGHT-.043,z*5.4+.3)
			if x!=0: pt.x += .3
			else: pt.x = .3
			if abs(x)==1: pt.x += sign(x)*1.2
			if abs(x)==2: pt.x -= sign(x)*.6
			if x==0 and z==1: pt.z -= .6
			if x==0 and z==2: pt.z -= 1.2
			var a = root3(stage,pt)
			var alt = rng.randf()
			var color = "fff6ce" if alt>.31 else "ffdb94"
			var off = (abs(x)==2 and z==2) or (x==-2 and z==-2) or (x==1 and z==1)
			box(a,Vector3.ZERO,Vector3(.6,.088,1.8),"7c7760")
			box(a,Vector3(0,-.052,0),Vector3(.56,.02,1.76),"aca681")
			var lit = root3(self,pt)
			for side in [-1,1]:
				box(lit,Vector3(.126*side,-.069,0),Vector3(.183,.019,1.67),color,-1,false,3.15)
			for j in 10:
				box(a,Vector3(0,-.088,-.84+j*.186),Vector3(.564,.022,.013),"999780")
			var zone = (0 if x<0 else 1) if abs(x)>=2 and abs(z)<=1 else (2 if z<0 and abs(x)<=1 else -1)
			var power = .84+alt*.52
			var casts = (abs(x)==3 and abs(z)<=1) or (x==0) or (abs(x)==1 and z==0)
			var lamp = light(self,pt-Vector3(0,.38,0),color,power,6.66,casts)
			lamp.omni_attenuation = 1.24
			lamp.light_size = .35
			lit.visible = not off
			lamp.visible = not off
			if not off:
				lights.append([lamp,lit,zone,power,Color(color)])
				lighting.fixture(self,a,zone,pt)
	for loc in [Vector3(2.1,3.02,8.1),Vector3(8.1,3.02,3.9),Vector3(-1.5,3.02,-8.1),Vector3(-8.1,3.02,3.9)]:
		box(stage,loc,Vector3(.59,.045,.59),"473c2c")
		for i in 14:
			box(stage,loc+Vector3(0,-.028,i*.039-.25),Vector3(.57,.04,.017),"9a8967")

func desk(pos,yaw,powered=false):
	var a = root3(stage,pos,yaw)
	box(a,Vector3(0,.737,0),Vector3(1.82,.065,.85),OAK,13)
	box(a,Vector3(0,.686,0),Vector3(1.8,.04,.81),WOOD,13)
	hit(a,Vector3(0,.37,0),Vector3(1.79,.74,.83))
	box(a,Vector3(0,.45,-.372),Vector3(1.72,.44,.035),WOOD,13)
	for x in [-.843,.843]:
		box(a,Vector3(x,.336,0),Vector3(.054,.68,.78),WOOD,13)
	box(a,Vector3(.61,.36,0),Vector3(.432,.64,.78),WOOD,13)
	for j in 3:
		box(a,Vector3(.605,.172+j*.207,.398),Vector3(.419,.199,.025),OAK,13)
		box(a,Vector3(.605,.21+j*.207,.43),Vector3(.166,.025,.045),INK)
	var crt = root3(a,Vector3(-.27,.77,-.115),.14)
	box(crt,Vector3(0,.046,0),Vector3(.38,.09,.31),"aaa27e")
	box(crt,Vector3(0,.268,-.038),Vector3(.437,.352,.397),"aea57e")
	box(crt,Vector3(0,.266,.148),Vector3(.48,.39,.157),IVORY)
	box(crt,Vector3(0,.282,.23),Vector3(.422,.306,.013),"545043")
	box(crt,Vector3(0,.282,.24),Vector3(.39,.283,.014),"173c34" if powered else "1b211d",-1,false,.66 if powered else 0)
	if powered:
		label(crt,Vector3(0,.305,.254),"23:57",.00126,"aaffb7",true)
		label(crt,Vector3(0,.217,.254),"NO SIGNAL",.00045,"aaffb7")
	for j in 8:
		box(crt,Vector3(0,.432,-.21+j*.024),Vector3(.357,.04,.011),"514839")
	box(crt,Vector3(.17,.097,.23),Vector3(.033,.013,.01),MINT if powered else "645b49",-1,false,.76 if powered else 0)
	var kb = root3(a,Vector3(-.23,.785,.29),.04)
	box(kb,Vector3.ZERO,Vector3(.462,.028,.146),"968966")
	for k in 5: box(kb,Vector3(0,.019,-.054+.027*k),Vector3(.427,.016,.021),IVORY)
	oval(a,Vector3(.14,.8,.27),Vector3(.077,.053,.118),IVORY)
	beam(a,Vector3(.14,.79,.264),Vector3(.178,.79,-.157),.006,INK)
	for i in 6:
		box(a,Vector3(.559,.78+i*.028,-.112),Vector3(.338,.027,.414),["918552","c9ac77","e5d9ad"][i%3]).rotation.y=rng.randf_range(-.16,.16)
	var chair = root3(a,Vector3(-.24,0,.956),rng.randf_range(-.55,.65))
	hit(chair,Vector3(0,.5,.05),Vector3(.48,.94,.48))
	beam(chair,Vector3(0,.068,0),Vector3(0,.47,0),.045,INK)
	for i in 5:
		var spoke = root3(chair,Vector3.ZERO,i*TAU/5)
		beam(spoke,Vector3(0,.144,0),Vector3(.29,.087,0),.021,INK)
		oval(spoke,Vector3(.284,.043,0),Vector3(.07,.09,.089),INK)
	oval(chair,Vector3(0,.476,0),Vector3(.55,.132,.537),"445347")
	box(chair,Vector3(0,.68,.224),Vector3(.079,.385,.05),INK)
	oval(chair,Vector3(0,.892,.203),Vector3(.54,.424,.145),"445347")

func files(pos,yaw,amount):
	var a = root3(stage,pos,yaw)
	hit(a,Vector3(0,.762,0),Vector3(amount*.58,1.52,.66))
	for i in amount:
		var b = root3(a,Vector3((i-(amount-1)*.5)*.58,0,0))
		box(b,Vector3(0,.76,0),Vector3(.566,1.52,.64),"5b6251")
		for j in 4:
			var front = root3(b,Vector3(0,.232+j*.36,.32))
			box(front,Vector3.ZERO,Vector3(.524,.336,.041),"8b9078")
			box(front,Vector3(0,.062,.025),Vector3(.179,.072,.015),"3b4033")
			box(front,Vector3(0,.062,.034),Vector3(.152,.047,.009),IVORY)
			box(front,Vector3(0,-.03,.052),Vector3(.18,.021,.062),INK)
		for j in rng.randi_range(0,5):
			box(b,Vector3(-.18+j*.064,1.67,.07),Vector3(.06,.3,.262),["583a22","947554","384439"][j%3])
			box(b,Vector3(-.18+j*.064,1.72,.204),Vector3(.047,.116,.009),IVORY)

func plant(pos):
	var a = root3(stage,pos)
	uniform(a,Vector3(0,.209,0),.23,.142,.418,"925337")
	uniform(a,Vector3(0,.39,0),.25,.25,.075,"ae7043")
	uniform(a,Vector3(0,.426,0),.214,.218,.016,"2a2017")
	for i in 23:
		var stem = root3(a,Vector3(0,.41,0),i*2.4)
		var h = rng.randf_range(.31,1.09)
		var x = rng.randf_range(.06,.29)
		beam(stem,Vector3.ZERO,Vector3(x,h,0),.008,"47502b")
		var leaf = oval(stem,Vector3(x+.073,h+.061,0),Vector3(.135,.397,.029),["34462a","63713c","838447","6d5623"][i%4])
		leaf.rotation.z = rng.randf_range(-1.93,-.38)
		leaf.rotate_object_local(Vector3.UP,rng.randf_range(-1.3,1.3))

func furniture():
	for s in [-1,1]:
		for z in [3.32,-3.32]:
			desk(Vector3(s*7.22,0,z),0 if z>0 else PI,z*s>0)
		desk(Vector3(s*3.81,0,-7),-s*PI/2,true)
		desk(Vector3(s*6.05,0,11),s*PI/2)
		files(Vector3(s*2.32,0,-14.58),0,3)
		files(Vector3(s*11.48,0,9.14),-s*PI/2,5)
		files(Vector3(s*10.9,0,-14.55),0,4)
		files(Vector3(s*17.57,0,-3.33),-s*PI/2,2)
		files(Vector3(s*17.57,0,2.55),-s*PI/2,2)
		files(Vector3(s*4.21,0,9.44),-s*PI/2,4)
		files(Vector3(s*14.2,0,14.51),PI,5)
		desk(Vector3(s*13.55,0,-5.18),PI)
		plant(Vector3(s*4,0,5.92))
		plant(Vector3(s*13.23,0,2.35))
		plant(Vector3(s*2.25,0,-9.56))
		plant(Vector3(s*1.83,0,14.28))
		for z in [3.93,12.75]:
			files(Vector3(s*16.76,0,z),-s*PI/2,2)
	for z in [-7.25,7.54]:
		files(Vector3(-14.67,0,z-1.3),0,4)
	desk(Vector3(14,0,3.65),PI,true)
	desk(Vector3(-3.4,0,13.97),PI,true)
	desk(Vector3(3.42,0,13.97),PI)
	plant(Vector3(-3.77,0,12.3))
	for i in 88:
		var pos = Vector3(rng.randf_range(-16.9,16.9),.006,rng.randf_range(-14,13))
		if abs(pos.x)<1.45 and pos.z>9: continue
		var sheet = root3(stage,pos,rng.randf_range(-PI,PI))
		box(sheet,Vector3.ZERO,Vector3(.211,.002,.297),"d3bc8e")
		for k in 4: box(sheet,Vector3(0,.002,-.074+.023*k),Vector3(.153,.002,.006),"926e3d")

func duty_station():
	var a = root3(stage,Vector3(0,0,7.5))
	# Physical bounds and the practical light intentionally match the original.
	hit(a,Vector3(0,.465,.404),Vector3(2.78,.93,.84))
	board_text = preload("res://office/night_counter.gd").new().install(self,a)
	light(a,Vector3(0,1.55,.87),"89ffc8",.047,1.4)

func switch_box(i):
	var a = root3(self,PANELS[i],[PI/2,-PI/2,0.][i])
	box(a,Vector3(0,0,-.13),Vector3(1.4,1.36,.24),"535848")
	props.mould(a,Vector3.ZERO,Vector3(1.32,1.27,.05),"b2aa80",.02,15)
	props.console_box(a,i)
	box(a,Vector3(0,.413,.038),Vector3(1.23,.298,.038),PETROL)
	label(a,Vector3(0,.414,.066),LETTERS[i]+"   /   "+SECTORS[i],.00211,IVORY,true)
	var handles = []
	for side in [-1,1]:
		var b = root3(a,Vector3(side*.31,-.12,.061))
		box(b,Vector3.ZERO,Vector3(.44,.665,.085),INK)
		label(b,Vector3(0,.183,.052),"○" if side<0 else "△",.00248,IVORY,true)
		box(b,Vector3(0,-.105,.061),Vector3(.17,.305,.034),"484a38")
		var lever = root3(b,Vector3(0,-.109,.087))
		beam(lever,Vector3.ZERO,Vector3(0,.117,.139),.023,"867858")
		beam(lever,Vector3(-.102,.117,.139),Vector3(.102,.117,.139),.038,"d95827")
		handles.append(lever)
	panels.append(handles)
	indicators.append(label(a,Vector3(0,-.54,.054),"待 命",.00161,TANGERINE,true))
	switch_lights.append(light(a,Vector3(0,.39,.65),"ffbb6c",.56,2.68))
	signpost(a.position+Vector3(0,1.09,0)+a.basis.z*.39,a.rotation.y,LETTERS[i]+"    /    灯 控",1.99)

func elevator():
	var a = root3(self,Vector3(0,0,14.94),PI)
	box(a,Vector3(0,1.31,0),Vector3(2.89,2.62,.095),"151615")
	for s in [-1,1]:
		var door = root3(a,Vector3(s*.585,0,.106))
		elevator_doors.append(door)
		props.mould(door,Vector3(0,1.18,0),Vector3(1.16,2.36,.062),"70664d",.014,15)
		box(door,Vector3(-s*.567,1.18,.038),Vector3(.02,2.36,.014),"41382d")
		box(a,Vector3(s*1.265,1.23,.147),Vector3(.172,2.46,.26),WOOD,13)
		box(a,Vector3(s*1.265,1.23,.285),Vector3(.129,2.46,.025),"af8e47")
		box(a,Vector3(s*1.48,1.31,.093),Vector3(.21,.44,.066),INK)
		label(a,Vector3(s*1.48,1.31,.14),"▼",.0016,TANGERINE)
	box(a,Vector3(0,2.528,.113),Vector3(2.7,.318,.187),INK)
	elevator_text = label(a,Vector3(0,2.53,.217),"↓    电 梯     /     00",.00231,TANGERINE,true)
	var portal = box(a,Vector3(0,1.15,.065),Vector3(2.32,2.3,.009),"fff5cc",-1,false,1.34)
	portal.name = "Portal"
	portal.visible = false
	var glow = light(a,Vector3(0,1.97,.18),"fff6cf",.46,4.15)
	glow.visible = false
	glow.name = "LiftLight"

func show_status(count,code,selected):
	enabled_count = count
	board_text.pixel_size = .00223 if count==3 else .00348
	board_text.text = "↓   电 梯 已 到" if count==3 else LETTERS[count]+"     "+MARKS[code]
	for i in 3:
		indicators[i].text = "已 断 开" if i<count else ("请 选 择" if i==count else "待 命")
		indicators[i].modulate = Color(MINT if i<count else TANGERINE)
		for j in 2:
			panels[i][j].rotation.x = 1.45 if i<count and selected[i]==j else 0.
	for info in lights:
		var active = info[2]<0 or info[2]>=count
		info[1].visible = active
		info[0].visible = active
	lift_open = count==3
	if room_receipt:
		room_receipt.set_checked(lift_open,lighting.reduced or lighting.cotton,not saw_office_progress)
	saw_office_progress=true
	elevator_text.text = "↓   进 入 电 梯" if lift_open else "↓    电 梯     /     00"
	var a = elevator_text.get_parent()
	a.get_node("Portal").visible = lift_open
	a.get_node("LiftLight").visible = lift_open
	for i in 2:
		var dest = (-1 if i==0 else 1)*(1.75 if lift_open else .585)
		create_tween().tween_property(elevator_doors[i],"position:x",dest,.78)

func build_grid():
	grid.region = Rect2i(-36,-30,73,61)
	grid.cell_size = Vector2(.5,.5)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for x in range(-36,37):
		for z in range(-30,31):
			var key = Vector2i(x,z)
			for rect in blocks:
				if rect.grow(.37).has_point(Vector2(key)*.5):
					grid.set_point_solid(key,true)
					break
			if not grid.is_point_solid(key): open_cells.append(key)

func closest(pos):
	var p = Vector2(pos.x,pos.z)*2.
	var cell = Vector2i(p.round())
	if grid.is_in_boundsv(cell) and not grid.is_point_solid(cell): return cell
	var dist = INF
	for key in open_cells:
		var d = Vector2(key).distance_squared_to(p)
		if d<dist:
			dist = d
			cell = key
	return cell

func route(from,to):
	return grid.get_point_path(closest(from),closest(to))



func uniform(p,pos,top,base,length,col,finish=0):
	var obj = super.uniform(p,pos,top,base,length,col)
	if finish>0: obj.material_override = material(col,finish)
	return obj

# Save the deterministic office once at authoring time. Paths bind live objects without
# regenerating its static meshes, materials, collision shapes or title-set props.
func group_fixed_static():
	# Keep tiles local so the renderer doesn't submit props in the far wing for
	# each near shadow. Never instance a transform moved by gameplay.
	for cluster in [stage,props.desktop]:
		var groups := {}
		var local := cluster.global_transform.affine_inverse() as Transform3D
		for item in cluster.find_children("*","MeshInstance3D",true,false):
			if (not item.visible or not item.mesh or not item.material_override
					or item.material_override==lighting.red_glass or item.skin
					or props.rotor.is_ancestor_of(item)):
				continue
			var spot: Vector3 = local*item.global_position
			var cell := Vector2i(floori(spot.x/7.),floori(spot.z/7.))
			var key := [item.mesh,item.material_override,item.cast_shadow,item.layers,cell]
			if not groups.has(key): groups[key] = []
			groups[key].append(item)
		for key in groups:
			var copies: Array = groups[key]
			if copies.size()<5: continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = key[0]
			mm.instance_count = copies.size()
			var batch := MultiMeshInstance3D.new()
			batch.multimesh = mm
			batch.material_override = key[1]
			batch.cast_shadow = key[2]
			batch.layers = key[3]
			cluster.add_child(batch)
			for i in copies.size():
				mm.set_instance_transform(i,local*copies[i].global_transform)
				copies[i].free()

func freeze_fixed():
	group_fixed_static()
	var variants = []
	for row in lights:
		variants.append([get_path_to(row[0]),get_path_to(row[1]),row[2],row[3],row[4]])
	var warning_paths = []
	for row in warning_lights:
		warning_paths.append([get_path_to(row[0]),row[1]])
	var lever_paths = []
	for row in panels: lever_paths.append(fixed_paths(row))
	var lenses = []
	for node in find_children("*","MeshInstance3D",true,false):
		if node.material_override==lighting.red_glass:
			lenses.append(get_path_to(node))
	var walk := PackedVector2Array()
	for p in open_cells: walk.append(Vector2(p))
	var solid := PackedVector2Array()
	for x in range(-36,37):
		for z in range(-30,31):
			var key := Vector2i(x,z)
			if grid.is_point_solid(key): solid.append(Vector2(key))
	find_children("*","WorldEnvironment",false,false)[0].environment.resource_local_to_scene = true
	set_meta(&"fixed_office",{
		"version": 1, "stage":get_path_to(stage),
		"environment":get_path_to(find_children("*","WorldEnvironment",false,false)[0]),
		"grain":grain,"walk":walk,"solid":solid,"blocks":blocks,
		"lamps":variants,"warning":warning_paths,"lenses":lenses,"shadows":fixed_paths(shadow_lamps),
		"switches":fixed_paths(switch_lights),"indicators":fixed_paths(indicators),"panels":lever_paths,
		"lift_doors":fixed_paths(elevator_doors),"report":get_path_to(board_text),
		"lift_text":get_path_to(elevator_text),"desktop":get_path_to(props.desktop),
		"rotor":get_path_to(props.rotor),"time_display":get_path_to(props.screen_time),
		"crt_light":get_path_to(props.glow)
	})

func fixed_paths(nodes: Array) -> Array:
	var paths := []
	for node in nodes: paths.append(get_path_to(node))
	return paths

func fixed_nodes(paths: Array) -> Array:
	var nodes := []
	for path in paths: nodes.append(get_node(path))
	return nodes

func bind_fixed():
	var fixed: Dictionary = get_meta(&"fixed_office")
	assert(fixed.version==1)
	stage = get_node(fixed.stage)
	env = get_node(fixed.environment).environment
	grain = fixed.grain
	font.font_names = ["Microsoft YaHei","Noto Sans CJK SC","SimHei"]
	heavy.font_names = font.font_names
	heavy.font_weight = 700
	props.g = self
	props.desktop = get_node(fixed.desktop)
	props.rotor = get_node(fixed.rotor)
	props.screen_time = get_node(fixed.time_display)
	props.glow = get_node(fixed.crt_light)
	board_text = get_node(fixed.report)
	elevator_text = get_node(fixed.lift_text)
	elevator_doors = fixed_nodes(fixed.lift_doors)
	indicators = fixed_nodes(fixed.indicators)
	switch_lights = fixed_nodes(fixed.switches)
	shadow_lamps = fixed_nodes(fixed.shadows)
	for row in fixed.panels: panels.append(fixed_nodes(row))
	for row in fixed.lamps: lights.append([get_node(row[0]),get_node(row[1]),row[2],row[3],row[4]])
	for row in fixed.warning: warning_lights.append([get_node(row[0]),row[1]])
	for lamp in fixed_nodes(fixed.lenses): lamp.material_override = lighting.red_glass
	lighting.prepare(self)
	grid.region = Rect2i(-36,-30,73,61)
	grid.cell_size = Vector2(.5,.5)
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for pt in fixed.solid: grid.set_point_solid(Vector2i(pt),true)
	for pt in fixed.walk: open_cells.append(Vector2i(pt))
	blocks = fixed.blocks.duplicate()

func sound(key,pos=null,vol=-8.,loop=false):
	if lighting.cotton and not loop:
		var cue=preload("res://office/cotton.gd").CUES.get(key,"")
		if cue!="": return super.sound(cue,pos,minf(-13.,vol-3.),false)
	return super.sound(key,pos,vol,loop)
