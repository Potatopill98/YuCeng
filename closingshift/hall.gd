extends "res://staticload/fixtures.gd"
const C=preload("res://closingshift/level.gd")
const STOCK=preload("res://closingshift/mall.scn")
const SKIN=preload("res://closingshift/enamel.gdshader")
var site:StaticBody3D
var props:Dictionary={}
var gates:Array[AnimatableBody3D]=[]
var ledger:Array
var rows:=0
var uploads:=0
var states:=PackedFloat32Array()
var last:=PackedFloat32Array()
var last_play:=-2.

func build(parent:Node3D,rig,_eye:Camera3D)->void:
	prepare(rig.grain)
	shader.shader=SKIN
	shader.set_shader_parameter("grain",rig.grain)
	site=STOCK.instantiate() as StaticBody3D
	parent.add_child(site)
	for mesh:MultiMeshInstance3D in site.find_children("*","MultiMeshInstance3D",true,false):
		var data:PackedFloat32Array=mesh.get_meta("stock")
		assert(data.size()==16*mesh.multimesh.instance_count)
		rows+=data.size()
		mesh.multimesh.buffer=data
		mesh.material_override=glow if mesh.get_meta("emissive") else shader
	for sign0:Label3D in site.find_children("*","Label3D",true,false):
		if sign0.has_meta("sign"):
			var t:Array=sign0.get_meta("sign")
			texts.append([sign0,t[0],t[1],t[2]])
	for n:String in site.get_meta("joints"):
		props[n]=site.find_child(n,true,false)
		assert(props[n]!=null)
	for i in C.N:
		gates.append(props["Blind"+str(i)])
		last.append(-1.)
		states.append(-12.)
	ledger=site.get_meta("layout")
	props.Porter.hide()

func state_for(c:C,i:int)->float:
	if (i==0 and c.sample_done) or (i>0 and i%3==0 and not c.secured[i/3-1]):return 4.
	if c.clocks[i]<0.:return -1.
	return float(c.count[i])

func sync(c:C)->void:
	var dirty:=false
	for i in C.N:
		if not is_equal_approx(last[i],c.heights[i]):
			last[i]=c.heights[i]
			gates[i].position.y=c.heights[i]
		var next:=state_for(c,i)
		if states[i]!=next:
			dirty=true
			states[i]=next
	if dirty:
		shader.set_shader_parameter("lamps_a",Vector4(states[0],states[1],states[2],states[3]))
		shader.set_shader_parameter("lamps_b",Vector4(states[4],states[5],states[6],states[7]))
		shader.set_shader_parameter("lamps_c",Vector2(states[8],states[9]))
		uploads+=1
	var moving:bool=c.in_run or c.rest>1.13
	props.Porter.visible=moving
	if moving:
		var gait:=c.stride*PI/1.793
		props.Porter.position=c.hunter+Vector3.UP*(.014+.032*absf(sin(gait)))
		props.Porter.rotation.y=c.angle
		props.Porter.rotation.z=.036*sin(gait)
		props.Step0.rotation.x=.467*sin(gait)
		props.Step1.rotation.x=-.467*sin(gait)
	if last_play!=c.clockwork and last_play<=4.2:
		props.Lucky.rotation.y=PI*(1.-c.twist)
		props.Paw.rotation.x=1.243*c.paw
		props.Trade.rotation.x=PI*c.sign_angle
		last_play=c.clockwork