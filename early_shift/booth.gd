extends "res://interior.gd"

# All decorations live under stage. Rigid repeated details (including cables,
# desk equipment and luminous fixtures) share meshes and materials on load.
const S=preload("res://early_shift/service.gd")
const FORMICA="775336"
const LACQUER="244442"
const TAPE="c39b58"
const NIGHT="171e20"
const PAPER="e6d6a9"
const RUBBER="302923"
const STEEL_BLUE="416568"
const OLD="968065"
const GAS="a5dbcb"
const YELLOW="ffd8a0"
const MONITOR_STAND:=Vector3(-5.23,.933,.253)
const MONITOR_PROFILE:=Vector3(.76,.72,.89)
var kit=preload("res://office/props.gd").new()
var display
var screen_face
var ledger
var watch_stamp
var stamped_rows=[]
var signs=[]
var signal_bulbs=[]
var lane_lamps=[]
var zone_strips=[]
var site_names=[]
var lift_leaf=[]
var final_clock
var final_census
var strip
var apparatus
var canopies
var receipt_head
var receipt_count
var receipt_note
var register
var register_note
var backlight
var marker_light
var ring_light
var last_circuit=-1
var glass_tint

func material(hex,k=0,glow=0.0):
	var result=super.material(hex,k,glow)
	# source_color must be serialized as a Color: a Vector3 uniform silently
	# reverts to black on binary scene reload in 4.7. Keep a lossless check.
	if result is ShaderMaterial and not result.has_meta(&"swatch"):
		var color=Color(hex)
		result.set_meta(&"swatch",color)
		result.set_shader_parameter("pigment",color)
	return result

func fixed_batch():
	var groups={}
	var shadow_flags={}
	for item in stage.find_children("*","MeshInstance3D",true,false):
		if item.mesh==null or item.get_child_count()!=0 or item.material_override==null: continue
		var key=Vector3i(item.mesh.get_instance_id()&0x7fffffff,item.material_override.get_instance_id()&0x7fffffff,int(item.cast_shadow))
		if not groups.has(key):
			groups[key]=[]
			shadow_flags[key]=item.cast_shadow
		groups[key].append(item)
	for key in groups:
		var items=groups[key]
		if items.size()<3: continue
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=items[0].mesh
		mm.instance_count=items.size()
		var unit=MultiMeshInstance3D.new()
		unit.multimesh=mm
		unit.material_override=items[0].material_override
		unit.cast_shadow=shadow_flags[key]
		stage.add_child(unit)
		for i in items.size():
			mm.set_instance_transform(i,items[i].global_transform)
			items[i].free()
	kit.g=null # the scene owns the props, not the reverse
	kit.cache.clear()

func fixture(x,z,tint,energy,reach):
	var pl=root3(stage,Vector3(x,3.38,z))
	box(pl,Vector3.ZERO,Vector3(2.22,.089,.31),RUBBER,4)
	for s in [-1,1]:
		box(pl,Vector3(s*.86,.116,0),Vector3(.025,.232,.03),STEEL,4)
		box(pl,Vector3(0,-.061,.082*s),Vector3(2.07,.026,.04),tint,-1,false,1.24)
	return light(pl,Vector3(0,-.32,0),tint,energy,reach)

func placard(pos,txt,hue,w=1.67,yaw=0.):
	var p=root3(stage,pos,yaw)
	box(p,Vector3.ZERO,Vector3(w,.41,.062),NIGHT,4)
	box(p,Vector3(0,.164,.034),Vector3(w-.055,.011,.004),TAPE)
	return label(p,Vector3(0,-.027,.039),txt,.00216,hue,true)

func architecture():
	kit.g=self
	box(stage,Vector3(0,-.1,-2.75),Vector3(20.8,.2,22.5),"797768",1,true)
	box(stage,Vector3(0,H+.1,-2.75),Vector3(20.8,.2,22.5),"8c8b78",3)
	for j in 10:
		box(stage,Vector3(0,3.6,-13.+2.33*j),Vector3(20.7,.142,.086),STEEL,4)
	for side in [-1,1]:
		for span in [Vector2(.39,1.14),Vector2(5.94,4.8)]:
			box(stage,Vector3(side*7.36,H*.5,span.x),Vector3(.24,H,span.y),LACQUER,0,true)
			box(stage,Vector3(side*7.20,.81,span.x),Vector3(.108,1.62,span.y),STEEL_BLUE)
			for h in [.133,1.62,3.39]:
				box(stage,Vector3(side*7.1,h,span.x),Vector3(.087,.077,span.y),TAPE,4)
		placard(Vector3(side*7.15,2.86,2.24),"机房    /    "+("西  A" if side<0 else "东  B"),MINT,2.52,-side*PI*.5)
		box(stage,Vector3(side*10.1,H*.5,-6.97),Vector3(.24,H,13.9),OLD,0)
		for z in [-2.25,-6.62,-10.98]:
			var stack=root3(stage,Vector3(9.4*side,0,z),-.5*PI*side)
			rack(stack)
		var files=root3(stage,Vector3(side*6.76,0,5.28),-side*.5*PI)
		rack(files)
		hit(files,Vector3(0,1.26,0),Vector3(3.24,2.52,.78))
		box(stage,Vector3(5.01*side,1.72,7.92),Vector3(4.5,3.44,.22),LACQUER,0)
		# White inspection tape on the floor terminates where the team checks out.
		for j in 9:
			box(stage,Vector3(side*2.06,.006,3.8+.221*j),Vector3(.106,.009,.108),TAPE)
		box(stage,Vector3(side*2.06,.005,1.79),Vector3(.054,.007,1.29),TAPE)
		for j in 6:
			box(stage,Vector3(side*(2.48+j*.557),.005,1.2),Vector3(.39,.009,.048),TAPE)
	box(stage,Vector3(0,1.825,8.19),Vector3(15,.22+3.45,.27),"6e6550",0,true)
	# Rear wall, with a pair of deep window reveals behind the rows of desks.
	for span in [Vector2(.66,1.32),Vector2(3.395,.51)]:
		box(stage,Vector3(0,span.x,-13.76),Vector3(20.6,span.y,.27),LACQUER)
	box(stage,Vector3(0,2.23,-13.76),Vector3(5.,1.82,.27),LACQUER)
	for s in [-1,1]:
		box(stage,Vector3(s*9.2,2.23,-13.76),Vector3(2.2,1.82,.27),LACQUER)
		var frame=root3(stage,Vector3(s*5.3,2.23,-13.76))
		box(frame,Vector3(0,-.902,.059),Vector3(5.83,.092,.531),OLD)
		for k in 7:
			box(frame,Vector3((k-3)*.918,0,.035),Vector3(.079,1.82,.159),STEEL_BLUE,4)
		for y in [-.847,.438,.862]:
			box(frame,Vector3(0,y,.032),Vector3(5.6,.081,.148),STEEL_BLUE,4)
		for i in 7:
			box(frame,Vector3(0,.859-.063*i,.171),Vector3(5.59,.041,.131),OLD,4).rotation.x=-.31
		for k in [-1,1]:
			box(frame,Vector3(2.48*k,.666,.22),Vector3(.022,.46,.022),RUBBER)
		var pane=MeshInstance3D.new()
		frame.add_child(pane)
		pane.mesh=QuadMesh.new()
		pane.mesh.size=Vector2(5.6,1.82)
		pane.material_override=StandardMaterial3D.new()
		pane.material_override.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		pane.material_override.albedo_color=Color(.146,.198,.206,.17)
		pane.material_override.roughness=.36
		pane.material_override.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		pane.cast_shadow=0
	hit(stage,Vector3(0,1.82,-.04),Vector3(15,3.64,.21))
	# The enclosure is real collision; the previous crew is on the far side.
	box(stage,Vector3(0,.394,.06),Vector3(14.65,.788,1.164),LACQUER,0,true)
	box(stage,Vector3(0,.858,.06),Vector3(14.65,.129,1.24),FORMICA)
	box(stage,Vector3(0,.913,.068),Vector3(14.66,.025,1.257),OLD)
	box(stage,Vector3(0,.796,.667),Vector3(14.65,.036,.022),TAPE,4)
	for i in 8:
		box(stage,Vector3((i-3.5)*1.81,.391,.642),Vector3(.045,.761,.018),RUBBER)
	box(stage,Vector3(0,3.14,0),Vector3(14.7,1.02,.299),NIGHT,4)
	for x in [-6.88,-3.6,0.,3.6,6.88]:
		box(stage,Vector3(x,1.75,-.014),Vector3(.072,1.87,.117),STEEL_BLUE,4)
	for h in [1.014,2.57]:
		box(stage,Vector3(0,h,-.011),Vector3(14.55,.061,.14),STEEL_BLUE,4)
	glass_tint=StandardMaterial3D.new()
	glass_tint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_tint.albedo_color=Color(.23,.39,.32,.063)
	glass_tint.roughness=.29
	glass_tint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	var glass=MeshInstance3D.new()
	stage.add_child(glass)
	glass.mesh=QuadMesh.new()
	glass.mesh.size=Vector2(14.26,1.61)
	glass.position=Vector3(0,1.79,.01)
	glass.material_override=glass_tint
	glass.cast_shadow=0
	for x in [-3.36,3.39]:
		for j in 6:
			box(stage,Vector3(x+.134*j,1.81,.038),Vector3(.038,1.551,.012),STEEL_BLUE,4).rotation.z=.014
	for i in 4:
		var x=S.POINTS[i].x
		var cap=placard(Vector3(x,2.965,.214),["①   监  控","西    ○","东    △","②   空  台"][i],MINT if i==0 else YELLOW,2.34)
		signs.append(cap)
		if i>0: handset(i)
	monitor()
	shift_desk()
	hall()
	fixture(-4.5,1.77,GAS,.93,5.1)
	fixture(4.5,1.77,YELLOW,.92,5.3)
	fixture(0,1.18,"bbddc9",1.15,5.72)
	fixture(-5.24,6.2,YELLOW,.42,4.9)
	fixture(5.24,6.2,GAS,.4,4.9)
	backlight=fixture(0,5.27,YELLOW,.59,5.1)

func rack(parent):
	box(parent,Vector3(0,1.25,0),Vector3(3.2,2.5,.73),NIGHT,4)
	for column in 4:
		var x=-1.17+.78*column
		for row in 5:
			var y=.285+row*.479
			var jut=.071 if (row+column)%4==1 else 0.
			box(parent,Vector3(x,y,.356+jut),Vector3(.753,.45,.117),STEEL_BLUE,4)
			box(parent,Vector3(x,y+.057,.419+jut),Vector3(.23,.083,.014),TAPE)
			box(parent,Vector3(x,y+.057,.429+jut),Vector3(.207,.056,.011),PAPER)
			box(parent,Vector3(x,y-.062,.452+jut),Vector3(.195,.041,.052),RUBBER,4)

func handset(i):
	var x=S.POINTS[i].x
	var p=root3(stage,Vector3(x,.934,.332))
	p.scale=Vector3.ONE*1.32
	var shell=STEEL_BLUE if i==S.RING else "952f1f"
	kit.mould(p,Vector3(0,.055,0),Vector3(.371,.107,.294),shell,.015)
	kit.mould(p,Vector3(0,.154,-.105),Vector3(.394,.058,.071),shell,.018)
	for s in [-1,1]:
		kit.mould(p,Vector3(.155*s,.128,-.1),Vector3(.102,.088,.114),shell,.023)
		kit.mould(p,Vector3(.155*s,.091,-.1),Vector3(.091,.027,.103),NIGHT,.008)
	for k in 12:
		var pt=Vector3((k%3-1)*.049,.111,-.011+floorf(k/3.)*.037)
		kit.mould(p,pt,Vector3(.041,.016,.029),PAPER if k!=10 else TAPE,.004)
	var prev=Vector3(-.204,.145,-.121)
	for j in 27:
		var point=Vector3(-.222-.027*sin(j*.127)+.011*cos(j*1.79),.017+.011*sin(j*1.79),-.126+.0118*j)
		beam(p,prev,point,.0046,RUBBER)
		prev=point
	beam(p,prev,Vector3(-.152,.028,.144),.0046,RUBBER)
	var pl=root3(stage,Vector3(x,.68,.684))
	box(pl,Vector3.ZERO,Vector3(1.066,.196,.031),NIGHT)
	var nm=label(pl,Vector3(0,0,.024),"空台    000" if i==S.RING else "分机",.00156,YELLOW,true)
	if i!=S.RING: site_names.append(nm)

func _seat_monitor(p:Node3D)->void:
	# A compact left-side CRT leaves sight through the existing pane. The
	# interaction stays at S.POINTS[CHECK]; no blocker or camera is moved.
	p.position=MONITOR_STAND
	p.scale=MONITOR_PROFILE

func monitor():
	var p=root3(stage,Vector3.ZERO)
	_seat_monitor(p)
	kit.mould(p,Vector3(0,.062,0),Vector3(.784,.12,.484),RUBBER,.021)
	kit.mould(p,Vector3(0,.425,0),Vector3(1.198,.726,.526),OLD,.051)
	kit.mould(p,Vector3(0,.437,.255),Vector3(1.058,.602,.04),RUBBER,.014)
	screen_face=MeshInstance3D.new()
	p.add_child(screen_face)
	screen_face.mesh=QuadMesh.new()
	screen_face.mesh.size=Vector2(.982,.538)
	screen_face.position=Vector3(0,.44,.278)
	screen_face.cast_shadow=0
	display=ShaderMaterial.new()
	display.shader=preload("res://early_shift/monitor.gdshader")
	screen_face.material_override=display
	ledger=label(p,Vector3(0,.639,.286),"A    |    23:57",.00094,MINT,true)
	watch_stamp=label(p,Vector3(0,.239,.286),"待签收",.00104,WHITE,true)
	# Separate paper, placed next to the electronic feed: these are two sources.
	var sheet=root3(stage,Vector3(-3.85,1.253,.276),-.09)
	sheet.rotation.x=-.22
	box(sheet,Vector3.ZERO,Vector3(.55,.649,.017),TAPE)
	box(sheet,Vector3(0,-.01,.012),Vector3(.506,.58,.009),PAPER)
	box(sheet,Vector3(0,.275,.024),Vector3(.157,.058,.02),STEEL,4)
	label(sheet,Vector3(0,.172,.026),"夜 班 登 记",.0009,"5b3622",true,false)
	for j in 4:
		box(sheet,Vector3(0,.062-j*.102,.021),Vector3(.421,.004,.005),OLD)
	placard(Vector3(-4.79,.586,.675),"翻 页    /    断 路",YELLOW,2.12)
	for i in 8:
		var x=-6.36+.084*i
		box(stage,Vector3(x,1.133,.29),Vector3(.075,.407,.381),LACQUER)
		box(stage,Vector3(x,1.19,.484),Vector3(.059,.193,.013),PAPER)
		box(stage,Vector3(x,1.111,.492),Vector3(.06,.009,.006),NIGHT)

func shift_desk():
	var p=root3(stage,Vector3(0,0,6.72),PI)
	box(p,Vector3(0,.428,0),Vector3(4.45,.856,1.272),FORMICA,0,true)
	box(p,Vector3(0,.894,0),Vector3(4.54,.093,1.37),OLD)
	box(p,Vector3(0,.794,.668),Vector3(4.48,.043,.041),TAPE,4)
	# Nothing behind this desk is traversable.
	hit(p,Vector3(0,1.33,-.946),Vector3(4.47,2.66,.74))
	var crt=root3(p,Vector3(-.527,.948,.233))
	kit.mould(crt,Vector3(0,.061,0),Vector3(.58,.12,.447),RUBBER,.023)
	kit.mould(crt,Vector3(0,.381,0),Vector3(.846,.61,.542),PAPER,.044)
	kit.mould(crt,Vector3(0,.4,.271),Vector3(.735,.478,.038),RUBBER,.015)
	box(crt,Vector3(0,.397,.296),Vector3(.66,.411,.012),"112d25",-1,false,.49)
	final_clock=label(crt,Vector3(0,.423,.309),"23:57",.00154,MINT,true)
	final_census=label(crt,Vector3(0,.267,.31),"夜班    登记 01    实到 02",.000464,MINT,true)
	for i in 12: box(crt,Vector3(-.332+i*.017,.123,.271),Vector3(.007,.037,.009),NIGHT)
	box(crt,Vector3(.32,.126,.274),Vector3(.027,.009,.009),MINT,-1,false,.9)
	var printer=root3(p,Vector3(.411,.948,.429))
	kit.mould(printer,Vector3(0,.152,0),Vector3(.794,.324,.521),PAPER,.035)
	kit.mould(printer,Vector3(0,.221,.257),Vector3(.691,.141,.041),OLD,.019)
	box(printer,Vector3(0,.216,.282),Vector3(.597,.055,.013),RUBBER)
	for k in 5: box(printer,Vector3(-.25+.114*k,.328,.075),Vector3(.079,.021,.055),LACQUER)
	placard(Vector3(0,2.41,7.971),"早 班    /    打 印 交 班",MINT,3.31,PI)
	placard(Vector3(0,.609,6.025),"全 员 在 此 交 班",YELLOW,2.58,PI)
	for t in [-1,1]:
		for j in 7:
			var folder=root3(p,Vector3(t*1.61,.973+.051*j,.133),.02*j*t)
			box(folder,Vector3.ZERO,Vector3(.574,.047,.4),TAPE)
			box(folder,Vector3(0,0,.2),Vector3(.524,.028,.001),PAPER)

func hall():
	# Doors in the three pools of light line up with the three stamps. A dark
	# corridor through the desks is left open for the on-screen maintenance team.
	for j in 3:
		var x=[-5.4,5.4,0.][j]
		var z=[-5.25,-5.25,-10.05][j]
		var y=2.63 if j==2 else 2.36
		var p=root3(stage,Vector3(x,0,z-.931))
		if j<2:
			box(p,Vector3(0,.62,0),Vector3(2.77,1.24,.171),LACQUER)
			box(p,Vector3(0,1.25,0),Vector3(2.81,.068,.189),TAPE,4)
			for k in [-1,1]: box(p,Vector3(k*1.22,1.75,0),Vector3(.041,3.5,.049),RUBBER,4)
		placard(Vector3(x,y,z-.865),S.NAMES[j],MINT,2.35)
		lane_lamps.append(fixture(x,z+1.16,GAS,1.36,5.68))
	for s in [-1,1]:
		for col in 2:
			for j in 3:
				var p=root3(stage,Vector3(s*(2.66+2.65*col),0,-8.78-j*1.82))
				box(p,Vector3(0,.293,0),Vector3(2.19,.586,.744),LACQUER)
				box(p,Vector3(0,.663,0),Vector3(2.26,.112,.841),FORMICA)
				box(p,Vector3(0,.977,-.34),Vector3(2.2,.52,.081),STEEL_BLUE)
				box(p,Vector3(0,1.25,-.34),Vector3(2.24,.035,.108),TAPE,4)
				box(p,Vector3(-.356,.88,-.104),Vector3(.386,.303,.24),OLD)
				box(p,Vector3(-.356,.89,.021),Vector3(.33,.234,.015),NIGHT)
				for k in 5:
					box(p,Vector3(.41,.74+k*.036,.046),Vector3(.327,.031,.296),PAPER if k%2 else TAPE)
		fixture(s*6.9,-10.88,"e7bc82",.7,5.69)
		fixture(s*2.7,-2.36,"b2cfbc",.61,5.47)
	box(stage,Vector3(0,1.41,-13.48),Vector3(3.183,2.81,.14),NIGHT)
	box(stage,Vector3(0,2.61,-13.32),Vector3(2.78,.077,.074),YELLOW,-1,false,1.46)
	for s in [-1,1]:
		box(stage,Vector3(1.485*s,1.31,-12.085),Vector3(.129,2.62,.205),STEEL,4)
	light(stage,Vector3(0,2.3,-12.64),"ffbc78",1.4,3.4)
	placard(Vector3(0,2.998,-12.06),"电 梯  ／  00",YELLOW,2.54)

func movables():
	apparatus=root3(self,Vector3.ZERO)
	apparatus.name="DispatchGear"
	canopies=preload("res://early_shift/awnings.scn").instantiate()
	apparatus.add_child(canopies)
	for shelter in canopies.get_children(): shelter.hide()
	# The archive sheet is a fixed prop; only its ink changes at run time.
	var page=root3(apparatus,Vector3(-3.85,1.253,.276),-.09)
	page.rotation.x=-.22
	# An aged cream sheet catches the CRT spill even when the indicator is off.
	box(page,Vector3(0,-.01,.018),Vector3(.504,.574,.001),"d4c193",-1,false,.275)
	for j in 3:
		var row=label(page,Vector3(0,.011-j*.102,.031),"",.000787,"8d3322",true)
		row.hide()
		stamped_rows.append(row)
	for i in 4:
		var x=S.POINTS[i].x
		var indicator=box(apparatus,Vector3(x,2.664,.19),Vector3(1.66,.041,.036),MINT,-1,false,1.91)
		signal_bulbs.append(indicator)
		indicator.hide()
	for j in 3:
		var x=[-5.4,5.4,0.][j]
		var z=[-5.25,-5.25,-10.05][j]
		var y=2.63 if j==2 else 2.36
		var bulb=box(apparatus,Vector3(x,y-.24,z-.822),Vector3(2.12,.048,.052),YELLOW,-1,false,1.38)
		zone_strips.append(bulb)
	for s in [-1,1]:
		var panel=root3(apparatus,Vector3(1.96*s,0,-12.13))
		box(panel,Vector3(0,1.243,0),Vector3(1.398,2.486,.115),STEEL_BLUE,4)
		box(panel,Vector3(.609*s,1.243,.064),Vector3(.045,2.47,.025),TAPE,4)
		lift_leaf.append(panel)
	marker_light=light(apparatus,Vector3(-4.13,1.82,1.09),"f9db9f",.64,1.81)
	backlight.position=Vector3(-.14,-.9,-.16)
	ring_light=light(apparatus,Vector3(4.85,1.6,.88),"ffd176",.1,1.72)
	strip=root3(apparatus,Vector3(-.411,1.16,6.003),PI)
	box(strip,Vector3.ZERO,Vector3(.51,.451,.005),PAPER,-1,false,.55)
	label(strip,Vector3(0,.136,.008),"岭川市总务处    23:58",.000447,"4b3826",true)
	receipt_head=label(strip,Vector3(0,.049,.009),"早班登记    01",.00064,"423223",true)
	receipt_count=label(strip,Vector3(0,-.033,.009),"实       到    00",.00064,"423223",true)
	receipt_note=label(strip,Vector3(0,-.135,.009),"请夜班人员暂勿离岗。",.000505,"872c22",true)
	strip.hide()
	# The second form pokes out as the attendance ticket reaches the floor.
	register=root3(apparatus,Vector3(-.412,1.158,5.966),PI)
	box(register,Vector3.ZERO,Vector3(.50,.305,.004),"b1c6ac",-1,false,.43)
	label(register,Vector3(0,.088,.006),"岭川市旧教学楼",.000611,"1c322d",true)
	label(register,Vector3(0,.009,.006),"值  日  生  名  册",.000614,"1d322e",true)
	register_note=label(register,Vector3(0,-.088,.006),"未到    01",.00055,"953721",true)
	register.hide()

const FIXED_PATH="res://early_shift/booth_fixed.scn"
const FIXED_EDITION=4

func static_paths(nodes):
	var result=[]
	for n in nodes: result.append(stage.get_path_to(n))
	return result

func bind_paths(paths):
	var result=[]
	for path in paths: result.append(stage.get_node(path))
	return result

# The GPU build tool runs once. This tree is wholly separate from the actors,
# world environment, script, sound sources, switches, paper and elevator leaves.
func freeze_static():
	stage.set_meta(&"switchboard",{
		"edition":FIXED_EDITION,"blocks":blocks.duplicate(),"signs":static_paths(signs),
		"names":static_paths(site_names),"lamps":static_paths(lane_lamps),
		"handles":static_paths([screen_face,ledger,watch_stamp,final_clock,final_census,backlight])
	})
	for item in stage.find_children("*","GeometryInstance3D",true,false):
		var mat=item.material_override
		if mat is ShaderMaterial:
			if mat.shader==SURFACE: mat.set_shader_parameter("grain",null)
			mat.resource_local_to_scene=true

func load_static():
	if not ResourceLoader.exists(FIXED_PATH): return false
	var packed=load(FIXED_PATH)
	if not packed: return false
	var building=packed.instantiate()
	if not building: return false
	var data=building.get_meta(&"switchboard",{})
	if data.get("edition",0)!=FIXED_EDITION:
		building.free()
		return false
	stage=building
	add_child(stage)
	blocks=data.blocks.duplicate()
	signs=bind_paths(data.signs)
	site_names=bind_paths(data.names)
	lane_lamps=bind_paths(data.lamps)
	var v=bind_paths(data.handles)
	screen_face=v[0]
	# The old packed booth contains these same private CRT children. Use the
	# absolute local transform on both paths (including future re-bakes).
	_seat_monitor(screen_face.get_parent() as Node3D)
	display=screen_face.material_override
	ledger=v[1]
	watch_stamp=v[2]
	final_clock=v[3]
	final_census=v[4]
	backlight=v[5]
	var seen={}
	for item in stage.find_children("*","GeometryInstance3D",true,false):
		var mat=item.material_override
		if mat is ShaderMaterial and mat.shader==SURFACE and not seen.has(mat):
			seen[mat]=true
			mat.set_shader_parameter("pigment",mat.get_meta(&"swatch"))
			mat.set_shader_parameter("grain",grain)
	return true
