extends Node3D
## Grounded hands pull a waterlogged heel-less shroud. Gait uses the same
## metre clock as the patrol so rejoining players see the same stride.
const Sculpt=preload("res://courtyard/widow.gd")
const Route=preload("res://courtyard/crawl_path.gd")
var skin=Sculpt.new(.18)
var neck:=Node3D.new()
var spine:=Node3D.new()
var arms:Array[Node3D]=[]
var fingers:Array[Node3D]=[]
var cat
var drag:=AudioStreamPlayer3D.new()
var catch_voice:=AudioStreamPlayer3D.new()
var step_id:=-1
var last_hit:=-30.
var sink:=0.

func mount(stage:Node3D,clips):
	name="UnderTheRacks"
	stage.add_child(self)
	hide()
	add_child(spine)
	add_child(neck)
	var shroud=skin.piece(spine,"shroud",Vector3(0,0,-.892))
	shroud.rotation.x=PI*.5
	shroud.scale=Vector3(.89,.78,.83)
	var skull=skin.piece(neck,"skull")
	skull.scale=Vector3.ONE*1.1
	for i in 2:
		for key in ["sleeve","cuff"]:
			var joint:=Node3D.new()
			add_child(joint)
			arms.append(joint)
			skin.piece(joint,key)
		var wrist:=Node3D.new()
		add_child(wrist)
		fingers.append(wrist)
		var palm=skin.piece(wrist,"fingers")
		palm.scale=Vector3(1.24 if i==1 else -1.24,1.06,1.23)
	var shadow:=MeshInstance3D.new()
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://courtyard/contact.gdshader")
	shadow.mesh=PlaneMesh.new()
	shadow.mesh.size=Vector2(1.46,2.46)
	shadow.material_override=mat
	shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shadow.position=Vector3(0,.015,-.129)
	add_child(shadow)
	shadow.name="ContactShade"
	for sound in [drag,catch_voice]:
		add_child(sound)
		sound.max_distance=9.5
		sound.unit_size=2.6
		sound.max_db=-5.
		sound.position.y=.25
	drag.stream=clips[2]
	catch_voice.stream=clips[3]

func dress(on:bool):
	if on and not cat:
		cat=preload("res://office/cotton.gd").new()
		cat.kind=2
		cat.cover(self)
		cat.original.erase($ContactShade)
		cat.face(neck).scale=Vector3.ONE*.76
		var coat=cat.suit(spine,Vector3(0,.022,-.162))
		coat.rotation.x=PI*.5
		coat.scale=Vector3(.85,1.16,.75)
		for wrist in fingers:cat.paw(wrist,Vector3(0,0,.103),.83)
		for joint in arms:cat.puff(cat.pivot(joint),Vector3.ZERO,Vector3(.17,1.16,.17),"d6a06f")
	if cat and cat.active!=on:cat.wear(on)

func segment(node:Node3D,a:Vector3,b:Vector3):
	var line=b-a
	node.position=(a+b)*.5
	node.basis=Basis(Quaternion(Vector3.DOWN,line.normalized())).scaled_local(Vector3(.88,maxf(.03,line.length()),.88))

func silence():
	drag.stop()
	catch_voice.stop()
	step_id=-1
	last_hit=-30.
	sink=0.
	hide()

func drive(r,b,dt:float,cotton:bool,soft:bool)->float:
	if not b.rear or b.round_idx!=0:
		if visible or step_id!=-1:silence()
		return 0.
	var t:float=r.time_passed
	var age:float=maxf(0.,t-b.stamp)
	if b.delivered and b.victim<0:
		sink=minf(1.,sink+dt*1.6)
		if sink>=1.:
			hide()
			drag.stop()
			catch_voice.stop()
			return 0.
	else:sink=0.
	dress(cotton)
	show()
	var forward:Vector3=b.crawl.direction(age)
	var at:Vector3=b.crawl.at(age)
	var nearest:=INF
	var interest:=Vector3.ZERO
	for a in r.peers.values():
		var d:float=a.p.distance_squared_to(at)
		if a.slot==b.victim:
			interest=a.p-at
			nearest=d
			break
		if not a.down and d<nearest:
			interest=a.p-at
			nearest=d
	var focus:=1.-smoothstep(.89,3.8,sqrt(nearest))
	var hold:=clampf((t-b.caught_at)/Route.GRIP,0.,1.)
	var grab:=sin(PI*hold)
	var phase:float=age*TAU*.84
	var lurch:=.034*sin(phase*2.)
	var height:=.203+lurch+focus*.103+grab*.148
	position=at-Vector3.UP*smoothstep(0.,1.,sink)*.82
	rotation.y=atan2(forward.x,forward.z)
	var aim:=basis.inverse()*interest
	var turn:=clampf(atan2(aim.x,aim.z),-1.14,1.14)*focus*smoothstep(-.81,-.18,aim.normalized().z)
	spine.position=Vector3(.049*sin(phase),height,0)
	spine.rotation=Vector3(-.11-.18*focus-.18*grab,.086*sin(phase),-.106*cos(phase))
	neck.position=Vector3(.06*sin(phase)+.062*turn,height+.142+.071*focus,.385+.112*grab)
	neck.rotation=Vector3(-.28-.58*focus-.23*grab,turn,.29+.18*sin(phase*.53) if not soft else .11)
	skin.textile.set_shader_parameter("motion",age)
	if cotton:cat.update(t,.33+.44*focus)
	for i in 2:
		var side:=float(i*2-1)
		var cycle:=fposmod(age*.84+.5*i,1.)
		var lift:=sin(PI*minf(1.,cycle/.42))
		var stride:=smoothstep(0.,.42,cycle)-cycle
		var shoulder:=spine.transform*Vector3(side*.185,.02,.168)
		var elbow:=Vector3(side*(.44+.06*lift),height+.079+.067*lift,.06+.49*stride)
		var palm:=Vector3(side*.309,.079+.172*lift,.225+.902*stride)
		palm=palm.lerp(Vector3(.16*side,.307,.6)+.38*aim.limit_length(.62),grab)
		segment(arms[2*i],shoulder,elbow)
		segment(arms[2*i+1],elbow,palm)
		fingers[i].position=palm
		fingers[i].rotation=Vector3(-.251-.34*lift-.49*grab,.25*side,side*.035)
	var stride_id:=floori(age*1.68)
	var local:float=at.distance_to(r.peers[r.me].p)
	var audible:bool=DisplayServer.get_name()!="headless" and not cotton and not b.delivered
	if not audible:
		if drag.playing:drag.stop()
		if catch_voice.playing:catch_voice.stop()
	elif stride_id!=step_id and stride_id%2==0 and local<9.4 and not drag.playing:
		drag.volume_db=-21. if soft else -13.
		drag.pitch_scale=.67+.042*sin(float(stride_id))
		drag.play()
	if b.caught_at>last_hit and t-b.caught_at<.46 and audible:
		catch_voice.pitch_scale=.74
		catch_voice.volume_db=-16. if soft else -6.
		catch_voice.play()
	last_hit=b.caught_at
	step_id=stride_id
	var risk:=1.-smoothstep(.71,3.5,local)
	return (1.-sink)*risk*(.18 if soft else .36+.25*grab)
