extends Node3D
# Public hook: after make_player(), call preload("res://art/breach_pass.gd").mount(self).
# Off-line assets only. Never writes the player, chase, input, camera, gameplay
# visibility flags, audio or collision. The original grey volume remains authoritative.
const Paint=preload("res://art/industrial.gdshader")
const Frost=preload("res://art/glass.gdshader")
const Gentle=preload("res://art/soft_glass.gdshader")
const Suit=preload("res://art/coat.gdshader")
const Press=preload("res://art/fixed/print.res")
const Grain=preload("res://art/fixed/grime.res")
const Pools=preload("res://art/fixed/pools.res")
const Tank=preload("res://art/fixed/tank.res")
const Shell=preload("res://art/fixed/shell.res")
const Gallery=preload("res://art/fixed/gallery.res")
const Conduit=preload("res://art/fixed/conduit.res")
const CaseGlass=preload("res://art/fixed/glass.res")
const BridgeGlass=preload("res://art/fixed/observation.res")
const Shape=preload("res://art/fixed/figure.res")
const Leaf=preload("res://art/fixed/leaf.res")
const Echo=preload("res://art/fixed/skin.res")
const FACE=.678
const REVEAL_SEC=1.45
const EXIT_IDLE="样 本 复 核    /    外 送"
const PORT_IDLE="留  置   ·   复  核"
var dial_lamp: OmniLight3D
var armed=false
var soft_break=false
var standard_pane
var gentle_pane
var exit_plate
var port_plate
var prior_clock=-1.
var game
var specimen
var subject_window
var runner
var reflection
var plush_echo
var bridge
var trim
var body
var route
var gallery
var room
var lights=[]
var palette={}
var replaced=0
var break_value=-1.
var settled=false
var echo_visible=false
var clock=0.
var lit_timer=0.
var finish_on=true
var finish_plates=[]

static func mount(level):
	if level.has_node("BreachArt"): return level.get_node("BreachArt")
	var rig=load("res://art/breach_pass.gd").new()
	rig.name="BreachArt"
	level.add_child(rig)
	rig.install(level)
	return rig

func make_paint(kind=-1,dye=Color.WHITE,finish_sector=-1):
	var mat=ShaderMaterial.new()
	mat.shader=Paint
	mat.set_shader_parameter("press",Press)
	mat.set_shader_parameter("grime",Grain)
	mat.set_shader_parameter("pools",Pools)
	mat.set_shader_parameter("skin",kind)
	mat.set_shader_parameter("stock",dye)
	mat.set_shader_parameter("finish_sector",finish_sector if finish_on else -1)
	lights.append(mat)
	return mat

func glass(upper=false):
	var mat=ShaderMaterial.new()
	mat.shader=Frost
	mat.set_shader_parameter("grime",Grain)
	mat.set_shader_parameter("bridge",upper)
	mat.set_shader_parameter("elapsed",-1.)
	return mat

func coat(conceal):
	var mat=ShaderMaterial.new()
	mat.shader=Suit
	mat.set_shader_parameter("press",Press)
	mat.set_shader_parameter("veiled",conceal)
	return mat

func fixed(parent,title,mesh,material,pos=Vector3.ZERO,yaw=0.):
	var item=MeshInstance3D.new()
	item.name=title
	item.mesh=mesh
	item.material_override=material
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	item.position=pos
	item.rotation.y=yaw
	parent.add_child(item)
	return item

func label(title,txt,where,yaw,hue,height):
	var line=Label3D.new()
	line.name=title
	line.text=txt
	line.font_size=64
	line.pixel_size=height/64.
	line.outline_size=2
	line.modulate=Color(hue)
	line.outline_modulate=Color("182627")
	line.double_sided=false
	line.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line.position=where
	line.rotation.y=yaw
	line.visibility_range_end=27.
	add_child(line)
	return line

func adapt_existing():
	# Original batch order is the same as in build_map(). Repaint all six zones.
	var names=game.groups.keys()
	var index=0
	for node in game.get_children():
		if node is MultiMeshInstance3D:
			if index>=names.size(): continue
			var key=names[index]
			index+=1
			var family=game.groups[key]
			if family[0]!=node.material_override or family[1].size()!=node.multimesh.instance_count: continue
			var cols=key.split(":")
			if cols.size()!=4 or cols[3]=="floor-water": continue
			var kind=3
			match cols[3]:
				"f": kind=0
				"wall": kind=1
				"h": kind=2
				"lamp": kind=4
				"siding": kind=5 if finish_on else 3
			var old=node.material_override
			var sector=int(cols[0]) if kind<3 or kind==5 else -1
			var signature=str(kind,"_",old.get_instance_id(),"_",sector)
			if not palette.has(signature):
				palette[signature]=make_paint(kind,old.albedo_color,sector)
			node.material_override=palette[signature]
			replaced+=1
		elif node is MeshInstance3D and node.mesh is BoxMesh:
			# Only remove the two prototype cabinets and upper placeholder
			# beams in the first two bays. Do not replace route shutters.
			var a=node.position
			if a.is_equal_approx(Vector3(-3.75,1.29,-5.)) or a.is_equal_approx(Vector3(3.75,1.29,-5.)): node.hide()
			if absf(a.z+50.)<.001 and ((absf(absf(a.x-20.)-4.2)<.001 and absf(a.y-3.6)<.001) or (absf(absf(a.x-20.)-3.05)<.001 and absf(a.y-4.11)<.001)): node.hide()
		elif node is Label3D and node.text=="夜间出货  •  23:58":
			node.text="夜间出货  •  待登记"
		elif node is Label3D and node.text.contains("双层观测厅"):
			node.position=Vector3(24.679,3.476,-50.)
			node.rotation.y=-PI*.5
			node.pixel_size=.0032
			node.modulate=Color("f6e3ac")
		elif finish_on and node is Label3D and node.text.length()>4 and node.text.substr(2,3)=="   " and node.text.substr(0,2).is_valid_int():
			# Back an existing sign, not a new navigation marker. No change to its text or facing.
			var no=int(node.text.substr(0,2))
			if no>=1 and no<=5 and no!=3:
				finish_plates.append(node)
	# All obsolete cube chips remain under this one hidden art parent. No
	# authority is taken over the original trigger or any individual chip.
	game.subject.hide()
	for node in game.hunter.get_children():
		if node is MeshInstance3D and node.mesh is BoxMesh: node.hide()

func build_maintenance_plates():
	if finish_plates.is_empty(): return
	var finish=StandardMaterial3D.new()
	finish.vertex_color_use_as_albedo=true
	finish.albedo_color=Color.WHITE
	finish.roughness=.74
	var batch=MultiMesh.new()
	batch.transform_format=MultiMesh.TRANSFORM_3D
	batch.use_colors=true
	batch.mesh=BoxMesh.new()
	batch.instance_count=finish_plates.size()*4
	var k=0
	for sign in finish_plates:
		var frame=Basis(Vector3.UP,sign.rotation.y)
		# Mill-finish face, recessed bottom edge, two vertical folded lips.
		# Every bracket fits inside the existing label's envelope.
		var width=2.68
		for part in [
			[Vector3(0.,0.,-.060),Vector3(width,.345,.055),Color("303638")],
			[Vector3(0.,-.144,-.021),Vector3(width-.036,.020,.027),Color("70675a")],
			[Vector3(-width*.492,0.,-.037),Vector3(.036,.340,.057),Color("625c51")],
			[Vector3(width*.492,0.,-.037),Vector3(.036,.340,.057),Color("625c51")],
		]:
			batch.set_instance_transform(k,Transform3D(frame.scaled_local(part[1]),sign.position+frame*part[0]))
			batch.set_instance_color(k,part[2])
			k+=1
	var shelf=MultiMeshInstance3D.new()
	shelf.name="ExistingSignBackplates"
	shelf.multimesh=batch
	shelf.material_override=finish
	shelf.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shelf)

func install(level):
	game=level
	finish_on=not "--breach-finish-baseline" in OS.get_cmdline_user_args()
	adapt_existing()
	build_maintenance_plates()
	if finish_on and game.flaps.size()==5 and is_equal_approx(float(game.flaps[4].d),426.):
		var last=game.flaps[4].pivot
		var edge=StandardMaterial3D.new()
		edge.albedo_color=Color("b8afa1")
		edge.roughness=.73
		edge.emission_enabled=true
		edge.emission=Color("d2b484")
		edge.emission_energy_multiplier=.18
		for part in last.get_children():
			if part is MeshInstance3D and part.mesh is BoxMesh and part.mesh.size.is_equal_approx(Vector3(.20,.15,2.10)):
				# Existing top ridge only: same collider, timing, sound and surface count.
				part.material_override=edge
	var paint=make_paint()
	var p=game.subject.position
	body=fixed(self,"Vessel047",Tank,paint,p,FACE)
	# Recessed service light for the gauge. Latches dark after the rupture.
	dial_lamp=OmniLight3D.new()
	dial_lamp.name="GaugeLamp"
	body.add_child(dial_lamp)
	dial_lamp.position=Vector3(1.15,1.918,1.43)
	dial_lamp.light_color=Color("ffcc87")
	dial_lamp.omni_range=1.64
	dial_lamp.shadow_enabled=false
	dial_lamp.distance_fade_enabled=true
	dial_lamp.distance_fade_begin=8.
	dial_lamp.distance_fade_length=4.
	room=fixed(self,"AuditRoom",Shell,paint)
	route=fixed(self,"PressureRun",Conduit,paint)
	gallery=fixed(self,"WitnessBridge",Gallery,paint)
	if not game.flaps.is_empty() and is_equal_approx(float(game.flaps[0].d),70.):
		trim=fixed(game.flaps[0].pivot,"LeafHardware",Leaf,paint)
		trim.visibility_range_end=38.
	body.visibility_range_end=34.
	room.visibility_range_end=46.
	route.visibility_range_end=71.
	gallery.visibility_range_end=88.
	subject_window=fixed(self,"Tempered",CaseGlass,glass(),p,FACE)
	standard_pane=subject_window.material_override
	gentle_pane=ShaderMaterial.new()
	gentle_pane.shader=Gentle
	gentle_pane.set_shader_parameter("grime",Grain)
	gentle_pane.set_shader_parameter("elapsed",-1.)
	subject_window.extra_cull_margin=2.34
	subject_window.visibility_range_end=34.
	bridge=fixed(self,"WiredGlass",BridgeGlass,glass(true))
	bridge.visibility_range_end=36.
	specimen=fixed(self,"ReceiptInGlass",Shape,coat(.93),p+Vector3(0.,.831,0.),FACE-.72)
	specimen.scale=Vector3.ONE*.929
	runner=fixed(game.hunter,"Unfiled",Shape,coat(.058))
	runner.extra_cull_margin=.517
	runner.material_override.set_shader_parameter("amount",.855)
	reflection=fixed(self,"AheadOfUs",Echo,coat(.98))
	reflection.scale=Vector3.ONE*1.082
	reflection.extra_cull_margin=.59
	reflection.material_override.set_shader_parameter("amount",.968)
	exit_plate=label("OuterFrame",EXIT_IDLE,Vector3(.07,3.652,-12.047),0.,"ebd7a6",.203)
	port_plate=label("PortStamp",PORT_IDLE,p+Vector3(0.,3.451,1.294).rotated(Vector3.UP,FACE),FACE,"fbe5b6",.092)
	tick(0.)
	print("ART 047 mounted: native batches=",replaced," shared finishes=",lights.size()," one short-range dial light, no additional collision")

func _process(dt):
	if game: tick(dt)

func event_plate(on):
	# These are existing diegetic plates, not a second HUD. One switch
	# per event; the original controller still owns the spoken warning.
	armed=on
	# Latch once per rupture. A settings/snapshot update halfway through
	# the 0.83 s animation must not teleport fragments back onto the pane.
	soft_break=on and "lighting" in game and game.lighting!=null and (game.lighting.reduced or game.lighting.cotton)
	var pane_material=gentle_pane if soft_break else standard_pane
	if subject_window.material_override!=pane_material:
		subject_window.material_override=pane_material
	port_plate.text="失 压  ·  请 撤 离" if on else PORT_IDLE
	exit_plate.text="立  即  撤  离" if on else EXIT_IDLE
	port_plate.modulate=Color("ffc276") if on else Color("fbe5b6")
	exit_plate.modulate=Color("ffc276") if on else Color("ebd7a6")

func rearm():
	settled=false
	echo_visible=false
	lit_timer=0.
	break_value=-1.
	clock=0.
	subject_window.material_override.set_shader_parameter("elapsed",-1.)
	specimen.visible=not game.lighting.cotton
	specimen.rotation.y=FACE-.72
	specimen.position.y=.831
	runner.visible=false
	reflection.visible=false
	if plush_echo:plush_echo.hide()
	event_plate(false)

func tick(dt):
	var active=game.state!=0
	var tm=game.timer if active else -1.
	var dist=game.best
	# Reuse the same packed resources after round reset or a fresh
	# authoritative clock. Minor multiplayer timestamp jitter is not a restart.
	if armed and (not active or (tm<.40 and prior_clock-tm>.50)):
		rearm()
	if active and not armed: event_plate(true)
	prior_clock=tm
	clock+=dt
	if not settled:
		var pulse=smoothstep(.012,.658 if soft_break else .329,tm)
		if pulse!=break_value:
			for mat in lights: mat.set_shader_parameter("rupture",pulse)
			dial_lamp.light_energy=.38*(1.-pulse)
			break_value=pulse
		if active:
			subject_window.material_override.set_shader_parameter("elapsed",tm)
			specimen.visible=tm<.307
			specimen.rotation.y=FACE-.72+.685*smoothstep(.06,.298,tm)
			specimen.position.y=.831-.172*smoothstep(.174,.307,tm)
			if tm>=.83:
				settled=true
				subject_window.material_override.set_shader_parameter("elapsed",.86)
		else:
			specimen.rotation.y=FACE-.72+.036*sin(clock*1.02)
	# Clamping a negative distance to the centreline used to leave
	# stationary openers with an invisible attacker. The authoritative
	# breach clock, not the local player's travelled distance, gates it.
	var cotton=game.lighting.cotton
	specimen.visible=not cotton and tm<.307
	runner.visible=active and tm>=REVEAL_SEC and not cotton
	if runner.visible:
		runner.material_override.set_shader_parameter("stride",tm*12.412)
	# One pass behind the second-storey glass, independent of host physics.
	# A decoy never gets a second pass, as best distance is monotonic.
	if active and not echo_visible and dist>=58.1 and dist<72.:
		echo_visible=true
		lit_timer=tm
	var age=tm-lit_timer
	var crossing=echo_visible and age>=0. and age<1.438 and dist<76.
	if cotton and not plush_echo:
		plush_echo=preload("res://office/cotton.gd").new().sample(self,0)
		plush_echo.scale=Vector3.ONE*1.65
	if plush_echo:plush_echo.visible=cotton and crossing
	reflection.visible=not cotton and crossing
	if crossing:
		var u=age/1.438
		reflection.position=Vector3(26.05,3.656+.048*absf(sin(age*12.1)),lerpf(-55.71,-44.5,u))
		reflection.rotation.y=-.182-.361*smoothstep(.53,.86,u)
		if cotton:
			plush_echo.position=reflection.position+Vector3.UP*.98
			plush_echo.rotation=Vector3(0,reflection.rotation.y,.085*sin(age*11.))
		else:
			reflection.material_override.set_shader_parameter("stride",age*15.37)
