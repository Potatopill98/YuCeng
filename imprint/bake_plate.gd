extends SceneTree
## Make one original contact print. This script runs only in the development checkout.
## It renders the project's own posed rig in an otherwise unoccupied room.
## No desktop access, OS camera, player image or stored player information is used.
const Room=preload("res://imprint/shop.gd")
const Negative=preload("res://imprint/negative.gd")
const Outfit=preload("res://player/uniform.gd")
const Worker=preload("res://office/worker.gd")
func _initialize()->void:
	call_deferred("bake")

func bake()->void:
	if DisplayServer.get_name()=="headless" or not OS.get_cmdline_user_args().has("--imprint-author"):
		quit(2)
		return
	root.msaa_2d=Viewport.MSAA_DISABLED
	var scene:=Node3D.new()
	root.add_child(scene)
	var setpiece:=Room.new()
	var env:=WorldEnvironment.new()
	var air:=Environment.new()
	air.background_mode=Environment.BG_COLOR
	air.background_color=Color("#141815")
	air.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color=Color("#adcdc7")
	air.ambient_light_energy=.41
	env.environment=air
	scene.add_child(env)
	var owner_model:=Outfit.new()
	scene.add_child(owner_model)
	var raw:=FileAccess.get_file_as_bytes("res://station.bin")
	if raw.size()!=4194304:
		quit(3)
		return
	var field:=Image.create_from_data(1024,1024,false,Image.FORMAT_RGBA8,raw)
	field.generate_mipmaps()
	owner_model.grain=ImageTexture.create_from_image(field)
	setpiece.build(scene,owner_model.grain,null)
	var state:=Negative.new()
	state.plate=1
	state.slide=1.0
	state.moved=1.0
	state.rail=1.0
	state.ready=true
	state.soak=state.WET
	setpiece.sync(state)
	setpiece.set_language(false)
	var worker:=Worker.new()
	scene.add_child(worker)
	worker.construct(owner_model,0)
	worker.number.hide()
	worker.position=Vector3(3.0,0,-19.68)
	worker.rotation.y=PI
	worker.animate(.2,owner_model)
	var view:=Camera3D.new()
	scene.add_child(view)
	view.position=Vector3(3.046,2.55,-17.113)
	view.look_at(Vector3(2.973,1.072,-20.924))
	view.fov=49.
	view.current=true
	for i in 22:await RenderingServer.frame_post_draw
	var card:=root.get_texture().get_image()
	if card==null or card.is_empty() or card.get_width()*9!=card.get_height()*16:
		quit(4)
		return
	card.resize(512,288,Image.INTERPOLATE_LANCZOS)
	card.convert(Image.FORMAT_L8)
	card.generate_mipmaps()
	if ResourceSaver.save(ImageTexture.create_from_image(card),"res://imprint/developed.res",ResourceSaver.FLAG_COMPRESS)!=OK:
		quit(5)
		return
	print("IMPRINT_BAKE_OK 512x288 staged worker")
	quit(0)
