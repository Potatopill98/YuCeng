extends RefCounted
const R:=preload("res://counterbelt/rules.gd")
const STOCK:=preload("res://counterbelt/terminal.scn")
const CEMENT:=preload("res://counterbelt/cement.gdshader")
const BELT:=preload("res://counterbelt/belt.gdshader")
const GLASS:=preload("res://counterbelt/window.gdshader")
const WATER:=preload("res://counterbelt/tide.gdshader")
var site:StaticBody3D
var shutter:AnimatableBody3D
var cart:CharacterBody3D
var props:Dictionary={}
var texts:Array[Array]=[]
var drive:Array[ShaderMaterial]=[]
var pane_count:=0
var upload_count:=0
var stock_rows:=0
var manifest:Array=[]
var last_dip:=-1.
var pan_writes:=0
var moves:=0
var tilt:=Vector3.ZERO
var wet_y:=.0
var basin:ShaderMaterial

func material(shader:Shader,grain:ImageTexture)->ShaderMaterial:
	var skin:=ShaderMaterial.new()
	skin.shader=shader
	if shader!=WATER:skin.set_shader_parameter("grain",grain)
	return skin

func build(parent:Node3D,grain:ImageTexture)->void:
	site=STOCK.instantiate() as StaticBody3D
	parent.add_child(site)
	var skin:=material(CEMENT,grain)
	var glass:=material(GLASS,grain)
	var clear_glass:=material(GLASS,grain)
	clear_glass.set_shader_parameter("outside",true)
	basin=material(WATER,grain)
	var lamps:=StandardMaterial3D.new()
	lamps.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	lamps.vertex_color_use_as_albedo=true
	lamps.vertex_color_is_srgb=true
	for i in 2:
		var foot:=material(BELT,grain)
		foot.set_shader_parameter("belt_x",R.LANE_X*(-1. if i==0 else 1.))
		drive.append(foot)
	for mm:MultiMeshInstance3D in site.find_children("*","MultiMeshInstance3D",true,false):
		var data:PackedFloat32Array=mm.get_meta("rows")
		assert(data.size()==16*mm.multimesh.instance_count)
		mm.multimesh.buffer=data
		stock_rows+=data.size()
		upload_count+=1
		var group:int=mm.get_meta("batch")
		match group:
			1:mm.material_override=lamps
			4:
				mm.material_override=clear_glass if String(mm.get_parent().name).begins_with("Laneway_") else glass
				pane_count+=mm.multimesh.instance_count
			5,6:mm.material_override=basin if mm.get_parent().name=="OutsideWater" else drive[group-5]
			_:mm.material_override=skin
	for lab:Label3D in site.find_children("*","Label3D",true,false):
		var msg:Array=lab.get_meta("sign")
		texts.append([lab,msg[0],msg[1],msg[2]])
	for id:String in site.get_meta("joints"):
		props[id]=site.find_child(id,true,false)
		assert(is_instance_valid(props[id]))
	manifest=site.get_meta("statistics")
	shutter=props.Shutter
	cart=props.Case
	cart.collision_mask=9
	wet_y=props.Yielding.position.y

func set_language(english:bool)->void:
	for item in texts:
		var lab:Label3D=item[0]
		lab.text=item[2] if english else item[1]
		var f:Font=lab.font if lab.font else ThemeDB.fallback_font
		var right:=f.get_string_size(item[1],HORIZONTAL_ALIGNMENT_CENTER,-1,lab.font_size).x
		var actual:=f.get_string_size(lab.text,HORIZONTAL_ALIGNMENT_CENTER,-1,lab.font_size).x
		lab.pixel_size=item[3]*minf(1.,right/maxf(1.,actual))

func tick(state:R)->void:
	# Drive pattern same rate and sign as the carry vectors. No GPU copy
	# of the belts after entry, only two scalar material updates.
	for i in 2:drive[i].set_shader_parameter("travel",R.rate(i)*state.age)
	basin.set_shader_parameter("tide_time",state.age)
	if shutter.position.y!=state.gate:shutter.position.y=state.gate
	var grip:=smoothstep(.0,.543,state.parked_age) if state.mode==R.PARKED else .0
	props.DockLeft.rotation.z=-.957*grip
	props.DockRight.rotation.z=.957*grip
	if state.dark!=last_dip:
		props.Yielding.position.y=wet_y-R.DIP*state.dark
		last_dip=state.dark
		pan_writes+=1
