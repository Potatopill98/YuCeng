extends Node3D
## Rendering only: the authored collision bodies remain where they were.
var records:Array[Dictionary]=[]
var batched_nodes:=0
var groups_built:=0

func assemble(host)->void:
	var bins:Dictionary={}
	for p in host.get_children():
		if not (p is MeshInstance3D and p.mesh is BoxMesh) or p==host.door:
			continue
		var mat=p.material_override
		if mat==null or (mat is StandardMaterial3D and (mat in host.marks or mat in host.state_lamps)):
			continue
		var key_mat:=str(mat.get_instance_id())
		if mat is StandardMaterial3D:
			key_mat=mat.albedo_color.to_html()+"-"+str(mat.shading_mode)+"-"+str(mat.roughness)
		var cell:=clampi(floori((p.position.z+25.0)/8.1),0,4)
		var key:=str(cell)+"-"+key_mat
		if not bins.has(key):bins[key]=[]
		bins[key].append(p)
	var proto:=BoxMesh.new()
	proto.size=Vector3.ONE
	for key in bins:
		var items:Array=bins[key]
		if items.size()<3:continue
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=proto
		mm.instance_count=items.size()
		for i in items.size():
			var p:MeshInstance3D=items[i]
			var size:Vector3=(p.mesh as BoxMesh).size
			mm.set_instance_transform(i,Transform3D(p.basis.scaled_local(size),p.position))
		var drawing:=MultiMeshInstance3D.new()
		drawing.multimesh=mm
		drawing.material_override=items[0].material_override
		drawing.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(drawing)
		for p:MeshInstance3D in items:p.hide()
		records.push_back({"draw":drawing,"source":items})
		batched_nodes+=items.size()
		groups_built+=1

func show_assembled(enabled:bool)->void:
	for row in records:
		var rendering:MultiMeshInstance3D=row.draw
		rendering.visible=enabled
		for p:MeshInstance3D in row.source:p.visible=not enabled