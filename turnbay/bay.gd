extends "res://staticload/fixtures.gd"
const C:=preload("res://turnbay/clutch.gd")
const STOCK:=preload("res://turnbay/shelves.scn")
const FINISH:=preload("res://turnbay/linoleum.gdshader")
const GLASS:=preload("res://turnbay/wire.gdshader")
var site:StaticBody3D
var slot:=ShaderMaterial.new()
var props:Dictionary={}
var rotor:AnimatableBody3D
var screens:Array[AnimatableBody3D]=[]
var wheels:Array[Node3D]=[]
var pins:Array[Node3D]=[]
var ledger:Array
var rows:=0
var last_angle:=-1.
var last_bolt:=-1.
var last_door:=-1.
var last_damp:=-1.
var lit:=-1
var lock_checks:=0
var index_checks:=0
var lock_faults:=0
var index_faults:=0

func build(parent:Node3D,rig)->void:
	prepare(rig.grain)
	shader.shader=FINISH
	shader.set_shader_parameter("grain",rig.grain)
	slot.shader=GLASS
	slot.set_shader_parameter("grain",rig.grain)
	site=STOCK.instantiate() as StaticBody3D
	parent.add_child(site)
	for visual:MultiMeshInstance3D in site.find_children("*","MultiMeshInstance3D",true,false):
		var data:PackedFloat32Array=visual.get_meta("stock")
		if data.size()!=16*visual.multimesh.instance_count:push_error("Archive row count mismatch")
		rows+=data.size()
		visual.multimesh.buffer=data
		visual.material_override=glow if visual.get_meta("emissive") else shader
	for label:Label3D in site.find_children("*","Label3D",true,false):
		if label.has_meta("sign"):
			var signpost:Array=label.get_meta("sign")
			texts.append([label,signpost[0],signpost[1],signpost[2]])
	for title:String in site.get_meta("joints"):
		props[title]=site.find_child(title,true,false)
		assert(props[title]!=null)
	ledger=site.get_meta("layout")
	rotor=props.Shelf
	props.WiredGlass.material_override=slot
	for j in 2:
		screens.append(props["Lock"+str(j)])
		pins.append(props["Bolt"+str(j)])
		wheels.append(props["Wheel"+str(j)])

func sync(r:C)->void:
	if last_door!=r.clearance:
		for mesh in screens:mesh.position.y=r.clearance
		shader.set_shader_parameter("lowered",1.-r.clearance/C.TOP)
		last_door=r.clearance
	if last_angle!=r.angle:
		rotor.rotation.y=r.angle
		for mesh in wheels:mesh.rotation.z=-r.angle*3.
		shader.set_shader_parameter("angle",r.angle)
		last_angle=r.angle
	if last_bolt!=r.bolt:
		for pin in pins:pin.position.y=3.071-r.bolt*.312
		last_bolt=r.bolt
	if last_damp!=r.damp:
		slot.set_shader_parameter("imprint",r.damp)
		last_damp=r.damp
	var permission:=r.notch if r.phase==C.Phase.OPEN else 2
	if permission!=lit:
		lit=permission
		shader.set_shader_parameter("ready_bays",Vector2(float(lit==1),float(lit==0)))

func shutters_down()->bool:
	for i in 2:
		var screen:=screens[i]
		if absf(screen.position.y)>.0001:return false
		var mid:=Vector3(.0,.159,screen.position.z)
		for side:float in [-1.,1.]:
			var p:=mid+Vector3.RIGHT*side*C.BAY
			var q:=PhysicsRayQueryParameters3D.create(p+Vector3.FORWARD*.261,p+Vector3.BACK*.261)
			lock_checks+=1
			if screen.get_world_3d().direct_space_state.intersect_ray(q).get("collider")!=screen:
				lock_faults+=1
				return false
	return true

func lined_up(n:int)->bool:
	if not rotor.basis.is_equal_approx(Basis(Vector3.UP,PI*n)):return false
	# The open centre line must be clear through the rotor itself. The
	# opposite centre line must hit the moving shoulder, not an invisible
	# fence or the door. Avoid querying unneeded frames while walking.
	var sign0:=1. if n==0 else -1.
	var space:=site.get_world_3d().direct_space_state
	for dir:float in [-1.,1.]:
		var p:=Vector3(C.BAY*sign0,.951,dir*4.652)
		var q:=PhysicsRayQueryParameters3D.create(p,Vector3(p.x,.951,0.))
		index_checks+=2
		if not space.intersect_ray(q).is_empty():
			index_faults+=1
			return false
		p.x=-p.x
		q.from=p
		q.to=Vector3(p.x,.951,.0)
		if space.intersect_ray(q).get("collider")!=rotor:
			index_faults+=1
			return false
	return true
