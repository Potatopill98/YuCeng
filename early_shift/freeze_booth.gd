extends SceneTree
const Booth=preload("res://early_shift/booth.gd")

func _initialize():
	run.call_deferred()

func own(n,base):
	for child in n.get_children():
		child.owner=base
		own(child,base)

func check_scene(stage):
	var count=0
	for n in stage.find_children("*","Node",true,false):
		if n.get_script()!=null or n is AudioStreamPlayer or n is WorldEnvironment or n is CharacterBody3D:
			return -1
		if n is GeometryInstance3D and n.material_override is ShaderMaterial:
			var mat=n.material_override
			if mat.shader==Booth.SURFACE:
				var pigment=mat.get_shader_parameter("pigment")
				if not pigment is Color or pigment==Color.BLACK or not pigment.is_equal_approx(mat.get_meta(&"swatch")): return -1
		if n is MultiMeshInstance3D:
			var mm=n.multimesh
			if mm.buffer.size()!=mm.instance_count*12: return -1
			for i in mm.instance_count:
				var tr=mm.get_instance_transform(i)
				if not tr.is_finite() or absf(tr.basis.determinant())<.00000001: return -1
			count+=mm.instance_count
	return count

func run():
	if DisplayServer.get_name()=="headless":
		quit(2)
		return
	var b=Booth.new()
	root.add_child(b)
	b.font.font_names=["Microsoft YaHei","Noto Sans CJK SC","SimHei"]
	b.heavy.font_names=b.font.font_names
	b.heavy.font_weight=700
	b.stage=b.root3(b,Vector3.ZERO)
	b.stage.name="EarlyShiftBooth"
	b.architecture()
	b.fixed_batch()
	b.freeze_static()
	await RenderingServer.frame_post_draw
	var count=check_scene(b.stage)
	print("STATIC PRE ",count)
	if count<=0:
		quit(3)
		return
	own(b.stage,b.stage)
	var packed=PackedScene.new()
	var rc=packed.pack(b.stage)
	if rc==OK: rc=ResourceSaver.save(packed,Booth.FIXED_PATH,ResourceSaver.FLAG_COMPRESS)
	print("SAVE ",rc," nodes=",packed.get_state().get_node_count())
	b.free()
	if rc!=OK:
		quit(4)
		return
	var restored=Booth.new()
	root.add_child(restored)
	var ok=restored.load_static()
	await RenderingServer.frame_post_draw
	if ok:
		var c=check_scene(restored.stage)
		ok=c==count and restored.signs.size()==4 and restored.site_names.size()==2 and restored.lane_lamps.size()==3 and restored.final_clock.text=="23:57"
		print("STATIC POST ",c," references=",ok," blocks=",restored.blocks.size())
	restored.free()
	quit(0 if ok else 5)

