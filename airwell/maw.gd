extends Node3D
## One articulated model is used in open water and in the death shot.
const Surface := preload("res://airwell/membrane.gdshader")
var mandible:=Node3D.new()
var glints:Array[Node3D]=[]
var strands:Array[Node3D]=[]
var film:=ShaderMaterial.new()
var key:=OmniLight3D.new()

func _part(parent:Node3D,shape:Mesh,finish:Material,at:Vector3)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=shape
	n.position=at
	n.material_override=finish
	n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

func _sculpt(file:FileAccess,parent:Node3D,offset:Vector3)->void:
	var count:=file.get_32()
	var elements:=file.get_32()
	var data:=[]
	data.resize(Mesh.ARRAY_MAX)
	data[Mesh.ARRAY_VERTEX]=file.get_buffer(count*12).to_vector3_array()
	data[Mesh.ARRAY_NORMAL]=file.get_buffer(count*12).to_vector3_array()
	data[Mesh.ARRAY_INDEX]=file.get_buffer(elements*4).to_int32_array()
	var shape:=ArrayMesh.new()
	shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
	_part(parent,shape,film,offset)

func _enamel(tint:Color,emission:float)->StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=tint
	mat.roughness=.22
	mat.emission_enabled=true
	mat.emission=tint
	mat.emission_energy_multiplier=emission
	return mat

func _ready()->void:
	film.shader=Surface
	var file:=FileAccess.open("res://airwell/ossicle.bin",FileAccess.READ)
	add_child(mandible)
	mandible.position=Vector3(0,-.097,-.074)
	_sculpt(file,self,Vector3.ZERO)
	_sculpt(file,mandible,-mandible.position)
	file.close()
	var enamel:=_enamel(Color("#c5b993"),.26)
	var pit:=_enamel(Color("#0e090b"),.02)
	pit.roughness=.46
	var iris:=_enamel(Color("#edc886"),1.42)
	var nerve:=_enamel(Color("#695444"),.14)
	var pearl:=SphereMesh.new()
	pearl.radial_segments=18
	pearl.rings=9
	_part(self,pearl,pit,Vector3(0,-.212,-.204)).scale=Vector3(.37,.34,.218)
	for side in [-1.,1.]:
		var socket:=Vector3(.135*side,.093,-.26)
		_part(self,pearl,pit,socket).scale=Vector3(.143,.111,.113)
		var light:=_part(self,pearl,iris,socket+Vector3(-.014*side,.018,-.058))
		light.scale=Vector3(.017,.026,.012)
		glints.append(light)
		_part(light,pearl,pit,Vector3(0,0,-.48)).scale=Vector3(.23,.84,.23)
		for i in 6:
			var tether:=_part(self,pearl,nerve,Vector3(side*(.158+.005*i),-.182,-.23+i*.021))
			tether.scale=Vector3(.006,.216,.01)
			strands.append(tether)
	# Broken double rows of converging, unequal teeth, tied to their own jaw.
	for row in 2:
		for lower in 2:
			var tooth:=CylinderMesh.new()
			tooth.radial_segments=7
			tooth.rings=0
			tooth.top_radius=.001 if lower else .009
			tooth.bottom_radius=.009 if lower else .001
			tooth.height=1.
			var batch:=MultiMesh.new()
			batch.transform_format=MultiMesh.TRANSFORM_3D
			batch.mesh=tooth
			batch.instance_count=19
			for j in 19:
				var a:=(float(j)-9.+row*.39)*.108
				var height:=(.092+.026*sin(j*2.47+lower)+.017*cos(j*4.1))*(1.-row*.25)
				var at:=Vector3(.176*sin(a),(-.285+.034*a*a+height*.29) if lower else (-.107+.017*a*a-height*.30),-.356+.083*a*a+row*.038)
				var orientation:=Basis.from_euler(Vector3(.25-.45*lower,.02,.28*sin(j*4.+row)))
				if lower:at-=mandible.position
				batch.set_instance_transform(j,Transform3D(orientation.scaled_local(Vector3(1,height,1)),at))
			var set_teeth:=MultiMeshInstance3D.new()
			set_teeth.multimesh=batch
			set_teeth.material_override=enamel
			set_teeth.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			(mandible if lower else self).add_child(set_teeth)
	key.position=Vector3(-.41,.42,-.76)
	key.omni_range=1.83
	key.light_color=Color("#dfe2ba")
	key.light_energy=.67
	key.omni_attenuation=.75
	add_child(key)

func bite(t:float,reach:float,age:float)->void:
	var impact:=smoothstep(.10,.30,age)*(1.-smoothstep(.48,.62,age))
	var gape:=.10+.32*reach+.46*impact+.054*sin(t*9.1)
	mandible.rotation.x=-gape
	for i in strands.size():
		strands[i].scale.y=.202+.154*gape+.009*sin(t*14+i)
		strands[i].position.y=-.166-.081*gape
	for i in glints.size():
		glints[i].position.y=.101+.007*cos(1.72*t+.3*i)
	key.light_energy=.44+.16*reach+.19*impact
