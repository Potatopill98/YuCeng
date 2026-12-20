extends "res://staticload/fixtures.gd"
## No live construction of stands or court. Only physical plates, hinges and
## signage bind here. Body and grille share the same pre-baked transforms.
const STOCK:=preload("res://secondshift/fitted.scn")
const SURFACE:=preload("res://secondshift/varnish.gdshader")
const R:=preload("res://secondshift/relay.gd")
var site:StaticBody3D
var props:Dictionary={}
var gates:Array[AnimatableBody3D]=[]
var plates:Array[Node3D]=[]
var levers:Array[Node3D]=[]
var needles:Array[Node3D]=[]
var shoes:Array[Node3D]=[]
var samples:Array[Node3D]=[]
var seconds:Array[Label3D]=[]
var ropes:Array[Node3D]=[]
var reels:Array[Node3D]=[]
var fit:=0
var statistics:Array
var release_lamp:=false
var last_lift:=Vector2(-1.,-1.)
var last_sole:=Vector2(-1.,-1.)
var ready_tint:=Vector2(-1.,-1.)
var last_depth:=Vector2(-1.,-1.)
var last_arm:=Vector2(-1.,-1.)
var last_time:=Vector2(-1.,-1.)
var last_preview:=Vector2(-1.,-1.)
var printed:=-1.
var last_ram:=-1.
var last_tail:=-1.

func build(top:Node3D,rig)->void:
	prepare(rig.grain)
	shader.shader=SURFACE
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
	for name0:String in site.get_meta("joints"):
		props[name0]=site.find_child(name0,true,false)
		assert(props[name0]!=null)
	for i in 2:
		var key:=str(i)
		gates.append(props["Gate"+key])
		plates.append(props["Plate"+key])
		levers.append(props["Lever"+key])
		needles.append(props["Needle"+key])
		shoes.append(props["Glove"+key])
		seconds.append(props["Seconds"+key])
		samples.append(props["Sample"+key])
		ropes.append(props["Rope"+key])
		for k in 2:reels.append(props["Reel"+key+str(k)])

func sync(r:R)->void:
	# The two contact lights can both be green while B is still waiting
	# for the release spring. Only the door frame reports permission.
	var new_release:=r.caught or r.stage>=2
	if new_release!=release_lamp:
		release_lamp=new_release
		shader.set_shader_parameter("released_b",1. if release_lamp else 0.)
	var high:=Vector2(r.lift[0],r.lift[1])
	var pressed:=Vector2(r.sole[0],r.sole[1])
	var force:=Vector2(r.depth[0],r.depth[1])
	# The tape lamp describes RECORDABILITY, not lever contact. An
	# early green light used to invite release at only 0.23 seconds.
	var ready0:=Vector2(float(r.tape[0]>.0),float(r.tape[1]>.0))
	if r.recording:ready0[r.stage]=float(r.press_time+R.MARGIN>=R.MIN_TIME)
	if ready_tint!=ready0:
		ready_tint=ready0
		shader.set_shader_parameter("accepted",ready0)
	if high!=last_lift:shader.set_shader_parameter("grilles",high/R.HIGH)
	if pressed!=last_sole:shader.set_shader_parameter("pressure",pressed)
	if force!=last_depth:shader.set_shader_parameter("traction",force)
	for i in 2:
		if high[i]!=last_lift[i]:gates[i].position.y=high[i]
		if pressed[i]!=last_sole[i]:plates[i].position.y=-.051*pressed[i]
		if force[i]!=last_depth[i]:
			levers[i].rotation.x=.052+1.153*force[i]
			ropes[i].position.y=1.267-.432*force[i]
		var copy:bool=i==r.stage and r.playing or i<r.stage and r.spent[i]<r.tape[i]+R.RETURN
		shoes[i].visible=copy and force[i]>.002
		var sample:float=r.preview if i==r.stage else .0
		if last_preview[i]!=sample:
			samples[i].position.y=1.42+.218*sample
			last_preview[i]=sample
		var secs:float=r.press_time if i==r.stage and r.recording else r.tape[i]
		var dial:float=r.pointer if i==r.stage else secs
		if copy:dial=maxf(.0,secs-(r.elapsed if i==r.stage else r.spent[i]))
		if not is_equal_approx(last_arm[i],dial):
			needles[i].rotation.z=1.832-3.664*dial/R.MAX_TIME
			reels[2*i].rotation.z=-dial*3.52
			reels[2*i+1].rotation.z=-dial*2.803
			last_arm[i]=dial
		if not is_equal_approx(last_time[i],secs):
			seconds[i].text=R.duration(secs)
			last_time[i]=secs
	last_lift=high
	last_sole=pressed
	last_depth=force
	if printed!=r.stamped:
		printed=r.stamped
		props.Counter.text=R.duration(printed) if printed>.0 else "— . — —"
		props.Emboss.text=(R.duration(printed)+" s") if printed>.0 else ""
	if last_ram!=r.piston:
		props.Ram.position.y=-.596-.183*r.piston
		last_ram=r.piston
	if last_tail!=r.tail:
		props.Slip.visible=r.tail>.0
		props.Slip.position.y=-.791-.407*r.tail
		props.Slip.scale.y=maxf(.01,r.tail)
		last_tail=r.tail