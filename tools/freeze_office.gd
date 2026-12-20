extends SceneTree
# Godot --path <source> --script res://tools/freeze_office.gd
const Level = preload("res://office/level.gd")
const Figure = preload("res://office/figure.gd")
const TARGET = "res://assets/office_fixed.scn"

func _initialize():
	call_deferred("run")

func own(boss: Node,node: Node):
	for child in node.get_children():
		child.owner = boss
		own(boss,child)

func batches_ok(node: Node) -> bool:
	var groups = node.find_children("*","MultiMeshInstance3D",true,false)
	if groups.is_empty(): return false
	var total := 0
	for batch in groups:
		var m: MultiMesh = batch.multimesh
		var stride := 12 + (4 if m.use_colors else 0) + (4 if m.use_custom_data else 0)
		if m.buffer.size()!=m.instance_count*stride: return false
		if not m.get_instance_transform(0).basis.is_finite(): return false
		if m.get_instance_transform(0).basis.determinant()==0.: return false
		total += m.instance_count
	print("BAKE BATCHES ",groups.size()," instances=",total)
	return true


func run():
	if DisplayServer.get_name()=="headless":
		push_error("Office bake needs a rendering device to save instance buffers")
		quit(2)
		return
	var office = Level.new()
	office.name = "OfficeFixed"
	root.add_child(office)
	office.build()
	office.freeze_fixed()
	var actor = Figure.new()
	actor.name = "NightKeeper"
	office.add_child(actor)
	actor.construct(office)
	actor.freeze_pose()
	actor.visible=false
	await RenderingServer.frame_post_draw
	if not batches_ok(office):
		push_error("Missing/collapsed office instance transforms")
		office.free()
		quit(3)
		return
	own(office,office)
	var packed := PackedScene.new()
	var rc := packed.pack(office)
	if rc == OK:
		rc = DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets"))
	if rc == OK:
		rc = ResourceSaver.save(packed,TARGET,ResourceSaver.FLAG_COMPRESS)
	if rc != OK:
		push_error("Error freezing office: %s" % error_string(rc))
	else:
		print("FROZEN ",TARGET," nodes=",packed.get_state().get_node_count()," shadow_lamps=",office.shadow_lamps.size()," blocks=",office.blocks.size()," open=",office.open_cells.size())
	office.free()
	quit(0 if rc==OK else 1)

