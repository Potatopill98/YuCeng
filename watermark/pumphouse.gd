extends "res://staticload/fixtures.gd"
const L:=preload("res://watermark/level.gd")
const STOCK:=preload("res://watermark/plant.scn")
const WET:=preload("res://watermark/porous.gdshader")
var site:StaticBody3D
var props:Dictionary={}
var pontoon:AnimatableBody3D
var gates:Array[AnimatableBody3D]=[]
var ledger:Array
var rows:=0
var last_level:=-1.
var last_stain:=-1.
var last_gap:=-1.
var lamp_state:=Vector2(-1.,-1.)
var motor_level:=-1.
var lock_checks:=0
var level_checks:=0
var lock_faults:=0
var level_faults:=0
var dial_updates:=0
var clock_bucket:=-1
func build(parent:Node3D,rig)->void:
	prepare(rig.grain)
	shader.shader=WET
	shader.set_shader_parameter("grain",rig.grain)
	site=STOCK.instantiate() as StaticBody3D
	parent.add_child(site)
	for visual:MultiMeshInstance3D in site.find_children("*","MultiMeshInstance3D",true,false):
		var data:PackedFloat32Array=visual.get_meta("stock")
		assert(data.size()==16*visual.multimesh.instance_count)
		rows+=data.size()
		visual.multimesh.buffer=data
		visual.material_override=glow if visual.get_meta("emissive") else shader
	for l:Label3D in site.find_children("*","Label3D",true,false):
		if l.has_meta("sign"):
			var plaque0:Array=l.get_meta("sign")
			texts.append([l,plaque0[0],plaque0[1],plaque0[2]])
	for label:String in site.get_meta("joints"):
		props[label]=site.find_child(label,true,false)
		assert(props[label]!=null)
	pontoon=props.Pontoon
	for i in 4:gates.append(props["Gate"+str(i)])
	ledger=site.get_meta("layout")

func sync(c:L,t:float)->void:
	if c.level!=last_level:
		props.Pool1.position.y=c.west()
		props.Pool2.position.y=c.east()
		props.Needle.rotation.z=-deg_to_rad(-118.+232.*c.level/L.CAP)
		pontoon.position.y=c.height()
		last_level=c.level
		dial_updates+=1
	if c.clearance!=last_gap:
		for gate in gates:gate.position.y=c.clearance
		last_gap=c.clearance
	if c.moisture!=last_stain:
		shader.set_shader_parameter("stain",c.moisture)
		last_stain=c.moisture
	if motor_level!=c.output:
		motor_level=c.output
		props.Pointer.rotation.x=-.698+1.47*motor_level
		shader.set_shader_parameter("pump",Vector2(motor_level,c.direction))
	var lit:=Vector2(float(c.phase==L.Phase.OPEN),float(c.phase==L.Phase.FLOW and c.band()))
	if lit!=lamp_state:
		lamp_state=lit
		shader.set_shader_parameter("interlock",lit)
	var n:=floori(t*20.)
	if n!=clock_bucket:
		clock_bucket=n
		shader.set_shader_parameter("flow_clock",n*.05)

func bars_set()->bool:
	var space:=site.get_world_3d().direct_space_state
	for gate in gates:
		if absf(gate.position.y)>.00001:return false
		var p:=gate.position+Vector3.UP*.457
		var q:=PhysicsRayQueryParameters3D.create(p+Vector3.BACK*.131,p+Vector3.FORWARD*.131)
		lock_checks+=1
		if space.intersect_ray(q).get("collider")!=gate:
			lock_faults+=1
			return false
	return true

func aligned()->bool:
	if absf(pontoon.position.y)>.00001 or props.Pool1.position.y>L.LOW-.6:return false
	var space:=site.get_world_3d().direct_space_state
	for sign0:float in [-1.,1.]:
		var end:=Vector3(L.WIDTH,.0,sign0*(L.EDGE-.117))
		for off:float in [-.881,.881]:
			var p:=end+Vector3.RIGHT*off
			var hit:=space.intersect_ray(PhysicsRayQueryParameters3D.create(p+Vector3.UP*.273,p-Vector3.UP*.227))
			level_checks+=1
			if hit.get("collider")!=pontoon or absf((hit.position as Vector3).y)>.001:
				level_faults+=1
				return false
	return true
