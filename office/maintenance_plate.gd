extends RefCounted
## Facility enamel with a serial, a raised edge and a replaceable legend.
## The room owns the text, language and placement.
static func install(parent:Node3D,at:Vector3,yaw:float,serial:String,legend:String,span:=2.8)->Label3D:
	var board:=Node3D.new()
	board.name="Plate_"+serial.replace("-","_")
	parent.add_child(board)
	board.position=at
	board.rotation.y=yaw
	var parts:=[]
	var edge:=Color("#8a7960")
	var base:=Color("#192c2a")
	var ink:=Color("#e9d9ac")
	var trim:=Color("#86c9b9")
	parts.append([Vector3.ZERO,Vector3(span,.55,.075),edge])
	parts.append([Vector3(0,0,.041),Vector3(span-.037,.51,.019),base])
	parts.append([Vector3(-span*.353,0,.054),Vector3(span*.226,.39,.012),ink])
	for s in [-1.,1.]:
		parts.append([Vector3(span*.112,.21*s,.053),Vector3(span*.68,.009,.009),trim])
		parts.append([Vector3(span*.478*s,0,.061),Vector3(.031,.031,.017),edge])
		parts.append([Vector3(span*.441*s,.42,-.027),Vector3(.042,.29,.049),edge])
	var material:=StandardMaterial3D.new()
	material.vertex_color_use_as_albedo=true
	material.roughness=.46
	material.metallic=.21
	material.emission_enabled=true
	material.emission=Color(.14,.14,.13)
	material.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
	material.emission_energy_multiplier=1.5
	var instances:=MultiMesh.new()
	instances.transform_format=MultiMesh.TRANSFORM_3D
	instances.use_colors=true
	instances.mesh=BoxMesh.new()
	instances.instance_count=parts.size()
	for i in parts.size():
		instances.set_instance_transform(i,Transform3D(Basis.from_scale(parts[i][1]),parts[i][0]))
		instances.set_instance_color(i,parts[i][2])
	var face:=MultiMeshInstance3D.new()
	face.multimesh=instances
	face.material_override=material
	face.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face.visibility_range_end=36.
	board.add_child(face)
	var line:Label3D
	for small in [true,false]:
		line=Label3D.new()
		line.position=Vector3(span*(-.353 if small else .112),0,.068)
		line.modulate=base if small else ink
		line.font_size=56
		line.pixel_size=span*(.00147 if small else .00121)
		line.outline_size=0
		line.double_sided=false
		line.visibility_range_end=32.
		line.text=serial if small else legend
		board.add_child(line)
	return line
