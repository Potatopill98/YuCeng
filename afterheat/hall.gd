extends "res://staticload/fixtures.gd"
const C=preload("res://afterheat/level.gd")
const STOCK=preload("res://afterheat/exchange.scn")
const SKIN=preload("res://afterheat/bakelite.gdshader")
var site:StaticBody3D
var props:Dictionary={}
var gates:Array[AnimatableBody3D]=[]
var bars:Array[Node3D]=[]
var pads:Array[Node3D]=[]
var flags:Array[Node3D]=[]
var finder:Node3D
var rocker:Node3D
var ledger:Array
var rows:=0
var last_height:=[-1.,-1.,-1.,-1.,-1.]
var last_press:=[-1.,-1.,-1.,-1.,-1.]
var last_keys:=Vector3(-1.,-1.,-1.)
var last_focus:=-1.
var last_blade:=-1.
var state:=[.0,.0,.0,.0,.0]
var events:=0

func build(parent:Node3D,rig,eye:Camera3D)->void:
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
	for i in 5:
		gates.append(props["Shutter"+str(i)])
		bars.append(props["Handle"+str(i)])
	for i in 3:
		pads.append(props["Pad"+str(i)])
		flags.append(props["Flag"+str(i)])
	rocker=props.Receiver
	finder=props.Finder
	finder.reparent(eye,false)
	finder.rotation=Vector3(-.182,-.271,-.049)
	ledger=site.get_meta("layout")

func sync(c:C,rig)->void:
	var indicator:=false
	for i in 5:
		if last_height[i]!=c.height[i]:
			gates[i].position.y=c.height[i]
			last_height[i]=c.height[i]
			state[i]=float(c.height[i]==C.TALL)
			indicator=true
		if last_press[i]!=c.clicks[i]:
			bars[i].position.z=.189-c.clicks[i]*.038
			last_press[i]=c.clicks[i]
	if indicator:
		shader.set_shader_parameter("gates",Vector4(state[0],state[1],state[2],state[3]))
		shader.set_shader_parameter("last_gate",state[4])
		events+=1
	var now:=Vector3(c.pads[0],c.pads[1],c.pads[2])
	if last_keys!=now:
		last_keys=now
		for i in 3:
			# Actual caps travel into the plate; each has a mechanical semaphore.
			pads[i].position.z=-19.178-.091*now[i]
			pads[i].position.y=2.515+float([-.036,.038,-.055][i])-.039*now[i]
			flags[i].rotation.x=-PI*.5*(1.-now[i])
		shader.set_shader_parameter("keys",now)
		events+=1
	if last_blade!=c.blade:
		rocker.rotation.z=c.blade
		rocker.position.y=1.415+.081*c.holder
		last_blade=c.blade
	if c.mix_level!=last_focus:
		last_focus=c.mix_level
		shader.set_shader_parameter("focus",smoothstep(.0,1.,last_focus))
		finder.position=Vector3(.148,-.176+.067*smoothstep(.0,1.,last_focus),-.226)
		events+=1
	finder.visible=(not rig.shoulder and c.mix_level>.01)
