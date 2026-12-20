extends Node3D
## An enclosed service route: longer, but the air cannot push the player off its floor.
const HANDLE := Vector3(13.04,0,-7.92)
const GATE := Vector3(12.19,1.04,-9.30)
const RUST := Color("#71664f")
const DECK := Color("#4f5247")
const SAFETY := Color("#cba560")
const WALL := Color("#3b4240")
var host
var shutter:MeshInstance3D
var meter:Label3D
var tell:StandardMaterial3D
var handle_mesh:MeshInstance3D
var handle_motion:Tween
var unlocked:=false
var t:=0.0
var level:=-1
var occupied:=false
var deck_loops:Array[Vector3]=[]
var planks:Array[MeshInstance3D]=[]
var static_parts:Array[MeshInstance3D]=[]
var batch_parts:=0
var batch_count:=0

func build(room)->void:
	host=room
	section(Vector3(9.08,0,-2.56),Vector3(9.47,.32,2.42))
	section(Vector3(12.19,0,-9.40),Vector3(3.24,.32,11.26))
	section(Vector3(9.08,0,-16.25),Vector3(9.47,.32,2.44))
	for gate_z in [-2.56,-16.25]:
		# Gold sockets frame each real opening back into the main airwell.
		for offset in [-1.15,1.15]:
			b(Vector3(7.86,1.52,gate_z+offset),Vector3(.25,3.04,.116),RUST)
		b(Vector3(7.89,3.01,gate_z),Vector3(.44,.155,2.35),RUST)
		b(Vector3(7.91,.012,gate_z),Vector3(.30,.024,2.32),SAFETY)
		b(Vector3(7.48,3.13,gate_z),Vector3(.46,.45,1.76),WALL)
		var title:=host.label_sign(Vector3(7.235,3.13,gate_z),"检修旁道",Color("#d3ba88"),.0051) as Label3D
		title.rotation.y=-PI*.5
		for edge in [-1.21,1.21]:
			b(Vector3(7.45,1.26,gate_z+edge),Vector3(6.23,2.52,.125),WALL,true)
			b(Vector3(7.45,.59,gate_z+edge*.966),Vector3(6.18,.13,.070),RUST)
		roof(Vector3(9.07,2.78,gate_z),Vector3(9.47,.252,2.51))
	for wall:Vector2 in [Vector2(-17.47,-14.55),Vector2(-12.45,-7.25),Vector2(-5.15,-1.35)]:
		b(Vector3(13.865,1.46,(wall.x+wall.y)*.5),Vector3(.14,2.92,wall.y-wall.x),WALL,true)
	b(Vector3(10.545,1.46,-9.408),Vector3(.17,2.92,11.13),WALL,true)
	for end_z in [-17.51,-1.29]:
		b(Vector3(12.18,1.46,end_z),Vector3(3.40,2.92,.17),WALL,true)
	roof(Vector3(12.18,2.78,-9.40),Vector3(3.36,.252,11.48))
	for z in [-5.1,-9.51,-13.8]:
		b(Vector3(12.24,2.62,z),Vector3(.78,.06,.13),SAFETY,false,true)
		host.light(Vector3(12.24,2.42,z),Color("#e0b681"),.98,4.35)
	for z in [-2.56,-16.25]:
		b(Vector3(9.35,2.58,z),Vector3(.94,.052,.15),SAFETY,false,true)
		host.light(Vector3(9.35,2.36,z),Color("#e4ba86"),.90,4.5)
	for z in [-4.14,-5.6,-7.06,-8.52,-9.98,-11.44,-12.9,-14.36]:
		for x in [10.70,13.69]:
			b(Vector3(x,1.31,z),Vector3(.15,2.62,.16),RUST)
			b(Vector3(x,.21,z),Vector3(.23,.42,.26),Color("#62574c"))
		for x in [10.84,13.54]:
			b(Vector3(x,2.44,z),Vector3(.42,.51,.073),Color("#51564a"))
		b(Vector3(12.18,2.66,z),Vector3(3.12,.15,.16),RUST)
	for x in [11.08,12.49]:
		b(Vector3(x,2.58,-9.39),Vector3(.09,.104,11.32),Color("#916f48"))
	shutter=b(GATE,Vector3(2.94,2.04,.16),Color("#55584d"),true)
	for y in [.30,.70,1.1,1.5,1.91]:
		b(Vector3(12.19,y,-9.199),Vector3(2.91,.049,.067),RUST).reparent(shutter,true)
	for x in [10.68,13.70]:
		b(Vector3(x,1.25,-9.30),Vector3(.23,2.50,.27),RUST,true)
	b(Vector3(12.19,2.42,-9.30),Vector3(3.15,.77,.34),WALL,true)
	b(Vector3(12.19,2.353,-9.108),Vector3(1.28,.24,.039),Color("#1f2923"))
	meter=host.label_sign(Vector3(12.19,2.353,-9.079),"压力锁定",Color("#e0c494"),.0054)
	b(HANDLE+Vector3(0,.55,0),Vector3(.63,1.10,.45),WALL,true)
	b(HANDLE+Vector3(0,1.15,.205),Vector3(.46,.29,.12),RUST)
	handle_mesh=b(HANDLE+Vector3(0,1.30,.294),Vector3(.084,.35,.11),Color("#d08b69"))
	tell=b(HANDLE+Vector3(-.199,1.21,.30),Vector3(.087,.068,.068),SAFETY,false,true).material_override
	host.label_sign(HANDLE+Vector3(0,1.699,.297),"泄压开关",Color("#e0ca9e"),.0055)
	b(Vector3(9.74,1.71,-3.701),Vector3(2.66,.29,.023),Color("#3b3529"))
	host.label_sign(Vector3(9.74,1.71,-3.682),"检修侧道 · 只在低压时开门",Color("#d1bb92"),.0048)
	freeze_decor()

func freeze_decor()->void:
	# Static opaque boxes only. Collision, hand lever, door, status lamps & text stay native.
	var groups:Dictionary={}
	var sample:Dictionary={}
	for p in static_parts:
		if p.get_parent()!=host or p==handle_mesh or p.material_override==tell or p.get_child_count()!=0:
			continue
		var mat:=p.material_override
		var material_key:=str(mat.get_instance_id())
		if mat is StandardMaterial3D:
			material_key=mat.albedo_color.to_html()+"-"+str(mat.shading_mode)
		var cell:=clampi(floori((-p.position.z-1.33)/5.4),0,2)
		var key:=str(cell)+"-"+material_key
		if not groups.has(key):
			groups[key]=[]
			sample[key]=mat
		groups[key].append(p)
	static_parts.clear()
	var mesh:=BoxMesh.new()
	mesh.size=Vector3.ONE
	for key in groups:
		var members:Array=groups[key]
		if members.size()<2:
			continue
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=mesh
		mm.instance_count=members.size()
		for i in members.size():
			var p:MeshInstance3D=members[i]
			var size:Vector3=(p.mesh as BoxMesh).size
			mm.set_instance_transform(i,Transform3D(p.basis.scaled_local(size),p.position))
			p.hide()
			p.queue_free()
		var drawn:=MultiMeshInstance3D.new()
		drawn.multimesh=mm
		drawn.material_override=sample[key]
		drawn.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(drawn)
		batch_parts+=members.size()
		batch_count+=1

func section(c:Vector3,size:Vector3)->void:
	var p:=b(c-Vector3(0,.16,0),size,DECK,true)
	planks.push_back(p)
	for side in [-1.,1.]:
		if size.x>size.z:
			b(c+Vector3(0,.012,side*(size.z*.5-.15)),Vector3(size.x,.022,.071),SAFETY)
		else:
			b(c+Vector3(side*(size.x*.5-.15),.012,0),Vector3(.071,.022,size.z),SAFETY)

func roof(c:Vector3,size:Vector3)->void:
	b(c,size,WALL)

func b(c:Vector3, size:Vector3, color:Color, solid:=false, unlit:=false)->MeshInstance3D:
	var part:MeshInstance3D=host.box(c,size,color,solid,unlit)
	if not unlit:
		if color==DECK: part.material_override=host.dressing.finish(1)
		elif color==WALL and size.length_squared()>6.0: part.material_override=host.dressing.finish(2)
		elif color==RUST and size.length_squared()>3.0: part.material_override=host.dressing.finish(4)
	if not solid: static_parts.push_back(part)
	return part

func interact(player:Vector3, flow)->bool:
	if not nearby(player) or unlocked:
		return false
	if not flow.valve_state[0] or flow.pulse(1)>.18:
		return false
	unlocked=true
	handle_motion=create_tween()
	handle_motion.tween_property(handle_mesh,"rotation:z",PI*.61,.37)
	return true

func set_handle_running(on:bool)->void:
	if handle_motion == null or not handle_motion.is_valid():return
	if on:handle_motion.play()
	else:handle_motion.pause()

func nearby(player:Vector3)->bool:
	return player.distance_to(HANDLE)<1.56

func hint(flow)->String:
	if unlocked:return ""
	if not flow.valve_state[0]:return "先完成 01 风机换向"
	if flow.pulse(1)>.18:return "风压过高 · 等待泄压"
	return "E 扳下泄压开关"

func update(delta:float,flow,player:Vector3)->void:
	occupied=player.x>7.8
	var word:=(3 if t>=1.0 else 2) if unlocked else (0 if not flow.valve_state[0] or flow.pulse(1)>.18 else 1)
	if word!=level:
		level=word
		tell.albedo_color=Color("#85b8a1") if level>0 else SAFETY
		host.local_words.put(meter,["压力锁定","低压 · 可打开","正在开门","旁道已开"][level])
	if unlocked and t<1.0:
		t=move_toward(t,1.0,delta/.82)
		shutter.position.y=lerpf(GATE.y,3.28,smoothstep(0.0,1.0,t))