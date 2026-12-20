extends "res://staticload/fixtures.gd"
## No prop generation while playing. Bind authored draw rows to the packed
## scene once; move the real bodies and joints, never a duplicate screen prop.
const STOCK:=preload("res://coldaisle/stock.scn")
const ENAMEL:=preload("res://coldaisle/enamel.gdshader")
const R:=preload("res://coldaisle/caster.gd")
var site:StaticBody3D
var props:Dictionary={}
var gates:Array[AnimatableBody3D]=[]
var detectors:Array[Node3D]=[]
var wheels:Array[Node3D]=[]
var leaves:Array[Node3D]=[]
var cart:AnimatableBody3D
var grip:Node3D
var staff:AnimatableBody3D
var shelf:Node3D
var fit:=0
var statistics:Array
var prev_s:=Vector2(-80.,-80.)
var prev_doors:=Vector2(-8.,-8.)
var prev_signal:=Vector2(-4.,-4.)
var prev_reveal:=-1.
var prev_tilt:=Vector2(-5.,-5.)
var prev_clamp:=-1.
var prev_spare:=-1.
var last_push:=0.

func build(top:Node3D,rig)->void:
	prepare(rig.grain)
	shader.shader=ENAMEL
	shader.set_shader_parameter("grain",rig.grain)
	site=STOCK.instantiate() as StaticBody3D
	top.add_child(site)
	for visual:MultiMeshInstance3D in site.find_children("*","MultiMeshInstance3D",true,false):
		var data:PackedFloat32Array=visual.get_meta("stock")
		if data.size()!=16*visual.multimesh.instance_count:push_error("Mismatched row count")
		fit+=data.size()
		visual.multimesh.buffer=data
		visual.material_override=glow if visual.get_meta("emissive") else shader
	for label:Label3D in site.find_children("*","Label3D",true,false):
		if not label.has_meta("sign"):continue
		var signpost:Array=label.get_meta("sign")
		texts.append([label,signpost[0],signpost[1],signpost[2]])
	statistics=site.get_meta("layout")
	for name:String in site.get_meta("joints"):
		props[name]=site.find_child(name,true,false)
		assert(props[name]!=null)
	cart=props.EmptyCart
	grip=props.Grip
	staff=props.Staff
	shelf=props.Recess
	for k in 2:
		gates.append(props["Gate"+str(k)])
		detectors.append(props["Detector"+str(k)])
		leaves.append(props["Lid"+str(k)])
	for k in 5:wheels.append(props["Wheel"+str(k)])

func sync(r:R,first:=true)->void:
	var loc:=Vector2(r.x,-r.s)
	if prev_s!=loc:
		prev_s=loc
		cart.position=r.centre()
		shader.set_shader_parameter("cart",loc)
		for k in 4:wheels[k].rotation.x=-r.spin
	var wobble:=Vector2(r.bend,sin(r.spin+.39)*r.bend)
	if prev_tilt!=wobble:
		prev_tilt=wobble
		props.BentFork.rotation.y=.28*wobble.y+.173*wobble.x
		props.Cage.rotation.z=-.031*wobble.x+.019*wobble.y
		props.Flag.position.y=.986+.134*r.bend
		props.Flag.rotation.z=-.376*r.bend
	if prev_clamp!=r.squeeze:
		prev_clamp=r.squeeze
		props.Brake.position.y=.948+r.squeeze*.045
		props.Brake.position.z=.546+r.squeeze*.024
	grip.visible=r.grip and not r.settling and first
	var lifts:=Vector2(r.doors[0],r.doors[1])
	if prev_doors!=lifts:
		prev_doors=lifts
		shader.set_shader_parameter("gate",lifts)
		for i in 2:gates[i].position.y=r.extent(i)
	var signal_level:=Vector2.ZERO
	if r.bad:signal_level[r.last_gate]=.631+.369*r.strike
	if prev_signal!=signal_level:
		prev_signal=signal_level
		shader.set_shader_parameter("ring",signal_level)
		for i in 2:detectors[i].position.y=2.747-.434*signal_level[i]
	if r.cabinet!=prev_reveal:
		prev_reveal=r.cabinet
		var opening:=smoothstep(.0,.831,r.cabinet)
		for k in 2:leaves[k].position.x=(2.*k-1.)*(.311+.648*opening)
		staff.position.y=2.829*smoothstep(.0,1.148,r.cabinet)
	if prev_spare!=r.spare:
		prev_spare=r.spare
		wheels[4].rotation.x=-r.spare
