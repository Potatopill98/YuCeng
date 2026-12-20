extends RefCounted
## Only two sleeve material values, the two grips and the carriage move.
const ASSEMBLY=preload("res://roofline/ward.scn")
const R=preload("res://roofline/trail.gd")
var roof:StaticBody3D
var near_coat:=ShaderMaterial.new()
var far_coats:=ShaderMaterial.new()
var skin:=ShaderMaterial.new()
var shine:=StandardMaterial3D.new()
var names:Array[Label3D]=[]
var grips:Array[Node3D]=[]
var cart:Node3D
var language:=false
var last_drop:=-1.
var swing:=.0
var last_z:=.0
var parts:Array=[]

func build(parent:Node3D,grain:ImageTexture)->void:
	var air:=Environment.new()
	var sky:=Sky.new()
	var night:=ShaderMaterial.new()
	night.shader=preload("res://roofline/dusk.gdshader")
	night.set_shader_parameter("grain",grain)
	sky.sky_material=night
	sky.radiance_size=Sky.RADIANCE_SIZE_64
	sky.process_mode=Sky.PROCESS_MODE_QUALITY
	air.sky=sky
	air.background_mode=Environment.BG_SKY
	air.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color=Color("#b9d2ee")
	air.ambient_light_energy=.493
	air.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
	if RenderingServer.get_current_rendering_method()!="gl_compatibility":
		air.fog_enabled=true
		air.fog_light_color=Color("#8fa6ba")
		air.fog_light_energy=.596
		air.fog_density=.00953
		air.fog_height=-1.61
		air.fog_height_density=.021
		air.fog_sky_affect=.048
	var world:=WorldEnvironment.new()
	world.environment=air
	parent.add_child(world)
	var sun:=DirectionalLight3D.new()
	sun.rotation=Vector3(-.333,-.719,.0)
	sun.light_color=Color("#ffbe84")
	sun.light_energy=.765
	sun.shadow_enabled=false
	parent.add_child(sun)
	roof=ASSEMBLY.instantiate()
	parent.add_child(roof)
	parts=roof.get_meta("layout")
	skin.shader=preload("res://roofline/storeys.gdshader")
	skin.set_shader_parameter("grain",grain)
	shine.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	shine.vertex_color_use_as_albedo=true
	shine.vertex_color_is_srgb=true
	for mat in [near_coat,far_coats]:
		mat.shader=preload("res://roofline/sleeve.gdshader")
		mat.set_shader_parameter("grain",grain)
	far_coats.set_shader_parameter("far_line",1.)
	for vis:MultiMeshInstance3D in roof.find_children("*","MultiMeshInstance3D",true,false):
		if vis.has_meta("stock"):
			vis.multimesh.buffer=vis.get_meta("stock")
			vis.material_override=shine if vis.get_meta("emissive") else skin
		else:
			var points:Array=vis.get_meta("coats")
			for j in points.size():vis.multimesh.set_instance_transform(j,points[j])
			vis.material_override=near_coat if vis.name=="Near" else far_coats
	for plate:Label3D in roof.find_children("*","Label3D",true,false):
		if plate.has_meta("sign"):names.append(plate)
	cart=roof.get_node("Shuttle")
	grips.append(roof.get_node("Left"))
	grips.append(roof.get_node("Right"))

func translate(en:bool)->void:
	language=en
	for plate in names:
		var words:Array=plate.get_meta("sign")
		plate.text=words[int(en)]
		var font:Font=plate.font if plate.font!=null else ThemeDB.fallback_font
		var base:=font.get_multiline_string_size(words[0],HORIZONTAL_ALIGNMENT_CENTER,-1,plate.font_size).x
		var next:=font.get_multiline_string_size(plate.text,HORIZONTAL_ALIGNMENT_CENTER,-1,plate.font_size).x
		plate.pixel_size=words[2]*minf(1.,base/maxf(1.,next))

func sync(r:R,p:Vector3,moved:Vector3,third:bool)->void:
	if last_z!=r.trolley:
		cart.position.z=r.trolley-R.OFFSET
		last_z=r.trolley
	if last_drop!=r.reveal:
		last_drop=r.reveal
		near_coat.set_shader_parameter("drop",R.cuff(last_drop-.026))
		far_coats.set_shader_parameter("drop",R.cuff(last_drop-1.442))
	if r.mode!=R.WALK:
		swing+=moved.x
	else:swing=.0
	for i in 2:
		var palm:=grips[i]
		palm.visible=r.mode!=R.WALK and not third
		if palm.visible:
			var s:=1. if i else -1.
			var reach:=s*.243
			var lift:=.0
			if r.mode!=R.CART:
				var phase:=swing*TAU/.896+i*PI
				reach+=.113*sin(phase)
				lift=.063*maxf(.0,cos(phase))
			palm.position=Vector3(p.x+reach,R.GRAB_Y+lift,r.rail_z()-R.OFFSET)
