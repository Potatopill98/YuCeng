extends Node3D
## Visible paperwork, never authoritative. Every caller supplies a value
## already decided by the game, so skipping it cannot alter the route.
const TIME := 0.87
const SLOT_Y := .099
const PAGE_HEIGHT := .206
var paper: MeshInstance3D
var stamp: MeshInstance3D
var legend: Label3D
var timer := 0.0
var checked := false
var soft := false
var layout_id := ""
var telling := false
var reveal_radius := 0.0
var playback_rate := 1.0

static func install(parent:Node3D, at:Vector3, face:float, font:Font, words:String, id:String):
	var printer=load("res://lore/receipt_printer.gd").new()
	printer.name=id
	printer.position=at
	printer.rotation.y=face
	parent.add_child(printer)
	printer.build(font,words,id)
	return printer

func matte(pigment:Color, glow:float=0.) -> StandardMaterial3D:
	var material=StandardMaterial3D.new()
	material.albedo_color=pigment
	material.roughness=.78
	if glow>0.:
		material.emission_enabled=true
		material.emission=pigment
		material.emission_energy_multiplier=glow
	return material

func moving_box(id:String, size:Vector3, color:Color, glow:float=0.) -> MeshInstance3D:
	var visual=MeshInstance3D.new()
	visual.name=id
	var cube=BoxMesh.new()
	cube.size=size
	visual.mesh=cube
	visual.material_override=matte(color,glow)
	visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visual.visibility_range_end=13.
	add_child(visual)
	return visual

func build(font:Font, words:String, id:String):
	layout_id=id
	var bits=[
		[Vector3(0.,.003,-.039),Vector3(.49,.366,.081),Color("343336")],
		[Vector3(0.,.127,.018),Vector3(.467,.081,.050),Color("646057")],
		[Vector3(0.,.103,.046),Vector3(.329,.024,.028),Color("161917")],
		[Vector3(-.209,-.005,.075),Vector3(.024,.213,.039),Color("9d8262")],
		[Vector3(.209,-.005,.075),Vector3(.024,.213,.039),Color("9d8262")],
		[Vector3(0.,-.146,.080),Vector3(.421,.028,.044),Color("56524a")],
	]
	if id=="EvacuationReceipt":
		bits.append([Vector3(0.,-.676,-.058),Vector3(.133,1.074,.148),Color("394248")])
		bits.append([Vector3(0.,-1.164,-.046),Vector3(.258,.066,.296),Color("3e4444")])
	var stock=StandardMaterial3D.new()
	stock.vertex_color_use_as_albedo=true
	stock.roughness=.76
	var cast=MultiMesh.new()
	cast.transform_format=MultiMesh.TRANSFORM_3D
	cast.use_colors=true
	cast.mesh=BoxMesh.new()
	cast.instance_count=bits.size()
	for i in bits.size():
		cast.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled_local(bits[i][1]),bits[i][0]))
		cast.set_instance_color(i,bits[i][2])
	var frame=MultiMeshInstance3D.new()
	frame.name="FixedHousing"
	frame.multimesh=cast
	frame.material_override=stock
	frame.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	frame.visibility_range_end=13.
	add_child(frame)
	paper=moving_box("PaperFoldingOut",Vector3(.311,PAGE_HEIGHT,.008),Color("d8c4a0"),.11)
	stamp=moving_box("StampHead",Vector3(.103,.027,.025),Color("9a6750"),.07)
	legend=Label3D.new()
	legend.name="StampedText"
	legend.font=font
	legend.font_size=54
	legend.pixel_size=.00099
	legend.outline_size=0
	legend.text=words
	legend.modulate=Color("3d3328")
	legend.double_sided=false
	legend.no_depth_test=false
	legend.visibility_range_end=9.
	legend.position=Vector3(0.,SLOT_Y-PAGE_HEIGHT*.52,.090)
	add_child(legend)
	draw_time()
	set_process(false)

func set_checked(on:bool, quiet:bool=false, settle:bool=false):
	soft=quiet
	if on==checked:
		if on and settle and timer<TIME:
			timer=TIME
			telling=false
			draw_time()
			set_process(false)
		return
	checked=on
	timer=TIME if checked and settle else 0.
	telling=checked and timer<TIME
	draw_time()
	set_process(telling)

func _process(dt):
	if timer==0.0 and reveal_radius>0.0:
		var view=get_viewport().get_camera_3d()
		if view!=null and (view.global_position.distance_squared_to(global_position)>reveal_radius*reveal_radius or not view.is_position_in_frustum(global_position)): return
	timer=minf(TIME,timer+dt*playback_rate)
	draw_time()
	if timer>=TIME:
		telling=false
		set_process(false)

func draw_time():
	var feed=smoothstep(.045,.448 if soft else .326,timer) if checked else 0.
	paper.visible=feed>.005
	paper.scale.y=maxf(.008,feed)
	paper.position=Vector3(0.,SLOT_Y-PAGE_HEIGHT*.5*feed,.084)
	var press=smoothstep(.365,.526,timer)*(1.-smoothstep(.570,.748,timer)) if checked else 0.
	stamp.visible=checked and timer>=.335 and timer<.752
	stamp.position=Vector3(0.,.118-.154*press,.110)
	legend.visible=checked and timer>=.53
