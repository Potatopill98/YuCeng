extends SceneTree
# Requires a graphics device: MultiMesh cannot be serialized using the dummy renderer.
const Office=preload("res://office/level.gd")
const Garage=preload("res://garage/level.gd")
const TARGET="res://assets/garage_fixed.scn"

func _initialize(): call_deferred("run")

func assign_owner(staging: Node,subtree: Node):
	for child in subtree.get_children():
		child.owner=staging
		assign_owner(staging,child)

func run():
	if DisplayServer.get_name()=="headless":
		push_error("A real rendering device is needed to bake the garage instance buffers")
		quit(2)
		return
	var office_scene: PackedScene=load("res://assets/office_fixed.scn")
	var office=office_scene.instantiate() if office_scene else Office.new()
	root.add_child(office)
	office.build()
	root.remove_child(office)
	var garage=Garage.new()
	garage.name="GarageFixed"
	root.add_child(garage)
	garage.build(office,false)
	office.free()
	garage.freeze_garage()
	await RenderingServer.frame_post_draw
	var groups=garage.find_children("*","MultiMeshInstance3D",true,false)
	var total=0
	for group in groups:
		var m: MultiMesh=group.multimesh
		var stride:=12+(4 if m.use_colors else 0)+(4 if m.use_custom_data else 0)
		if m.buffer.size()!=m.instance_count*stride or m.get_instance_transform(0).basis.determinant()==0.:
			push_error("Garage transforms didn't bake")
			garage.free()
			quit(3)
			return
		total+=m.instance_count
	if groups.is_empty():
		push_error("Garage has no fixed instance batches")
		garage.free()
		quit(3)
		return
	assign_owner(garage,garage)
	var scn:=PackedScene.new()
	var rc=scn.pack(garage)
	if rc==OK: rc=ResourceSaver.save(scn,TARGET,ResourceSaver.FLAG_COMPRESS)
	if rc==OK:
		print("GARAGE FROZEN nodes=",scn.get_state().get_node_count()," batches=",groups.size()," instances=",total," blocks=",garage.blocks.size())
	else:
		push_error(error_string(rc))
	garage.free()
	quit(0 if rc==OK else 1)

