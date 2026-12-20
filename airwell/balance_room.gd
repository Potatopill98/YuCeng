extends Node3D
## Pressure-balancing loop alongside (not in place of) the original timed shutter.
const BLEED := Vector3(17.35,0,-5.93)
const LATCH := Vector3(19.72,0,-8.47)
const IRON := Color("#364449")
const DULL := Color("#565a4f")
const BRASS := Color("#ac8b56")
const LETTER := Color("#dbc396")
const SIGNAL := Color("#a2c5ab")
var host: Node3D
var gate: MeshInstance3D
var dial: Node3D
var lever: Node3D
var marker: Label3D
var bleed_open := false
var released := false
var gate_phase := 0.0
var reading := 1.0
var word := ""

func build(room:Node3D)->void:
	host = room
	for segment: Array in [
		[Vector3(18.73,-.16,-10.0),Vector3(9.86,.32,10.16)],
		[Vector3(18.75,3.025,-10.0),Vector3(9.90,.18,10.19)],
		[Vector3(23.66,1.48,-10.0),Vector3(.18,2.96,10.18)],
		[Vector3(18.75,1.48,-4.9),Vector3(9.9,2.96,.18)],
		[Vector3(18.75,1.48,-15.10),Vector3(9.9,2.96,.18)],
		[Vector3(15.50,1.39,-9.84),Vector3(3.42,2.78,.31)],
		[Vector3(18.44,1.39,-9.84),Vector3(2.48,2.78,.31)],
		[Vector3(23.06,1.39,-9.84),Vector3(1.30,2.78,.31)],
		[Vector3(21.05,2.69,-9.84),Vector3(3.04,.53,.38)],
	]:
		_piece(segment[0],segment[1],DULL if segment[0].y<0 else IRON,true)
	# One continuous non-obstructing pipe follows the instruments across the left maintenance wall.
	for z:float in [-5.50,-8.50,-11.22,-14.20]:
		_piece(Vector3(23.22,1.20,z),Vector3(.17,1.97,.16),BRASS)
		_piece(Vector3(23.11,.21,z),Vector3(.38,.42,.31),IRON)
	_piece(Vector3(23.14,2.10,-10),Vector3(.29,.29,9.63),DULL)
	_piece(Vector3(23.10,2.109,-9.83),Vector3(.39,.39,.17),BRASS)
	for x:float in [19.6,22.5]:
		_piece(Vector3(x,1.21,-9.84),Vector3(.107,2.42,.42),BRASS)
	gate = _piece(Vector3(21.05,1.22,-9.84),Vector3(2.80,2.44,.18),DULL,true)
	for y:float in [-.88,-.44,0.,.44,.88]:
		_piece(gate.position+Vector3(0,y,.105),Vector3(2.73,.053,.035),BRASS).reparent(gate,true)
	_piece(Vector3(21.05,2.679,-9.606),Vector3(2.40,.24,.11),IRON)
	marker = host.label_sign(Vector3(21.05,2.684,-9.539),"压差锁定",LETTER,.0052)
	for z:float in [-5.8,-13.5]:
		_piece(Vector3(14.25,.012,z),Vector3(.37,.024,1.66),BRASS)
		_piece(Vector3(14.34,2.63,z),Vector3(.61,.22,1.70),IRON)
		var threshold:Label3D = host.label_sign(Vector3(13.998,2.632,z),"压差平衡室" if z>-9. else "返回旁道",LETTER,.0046)
		threshold.rotation.y = -PI*.5
	for z:float in [-6.0,-11.3,-13.4]:
		_piece(Vector3(19.72,2.82,z),Vector3(.87,.052,.137),LETTER,false,true)
		host.light(Vector3(19.72,2.70,z),Color("#ddbb8e"),.92,5.9)
	_build_console()
	_add_service_dressing()

func _add_service_dressing()->void:
	# Sheet-joint angles, cable box, and etched schematic identify a maintenance room rather than another bay.
	for x:float in [15.20,18.45,21.68]:
		for z:float in [-5.012,-14.988]:
			_piece(Vector3(x,1.43,z),Vector3(.14,2.78,.061),DULL)
			_piece(Vector3(x,.23,z),Vector3(.32,.45,.077),BRASS)
			_piece(Vector3(x,2.68,z),Vector3(.28,.22,.080),Color("#707362"))
	for z:float in [-6.82,-11.42,-13.62]:
		_piece(Vector3(21.30,2.887,z),Vector3(4.52,.078,.18),DULL)
	_piece(Vector3(16.32,1.62,-5.024),Vector3(.88,.97,.082),DULL)
	_piece(Vector3(16.32,1.62,-5.088),Vector3(.80,.87,.050),IRON)
	for i in 5:
		_piece(Vector3(16.32,1.33+float(i)*.126,-5.126),Vector3(.60,.052,.035),DULL)
	_piece(Vector3(20.30,1.78,-5.032),Vector3(3.23,1.10,.12),DULL)
	_piece(Vector3(20.30,1.78,-5.103),Vector3(3.06,.98,.055),IRON)
	for x:float in [19.46,21.10]:
		_piece(Vector3(x,1.70,-5.145),Vector3(.30,.31,.033),BRASS)
		_piece(Vector3(x,1.70,-5.17),Vector3(.19,.20,.025),IRON)
	_piece(Vector3(20.29,1.70,-5.141),Vector3(1.39,.054,.029),BRASS)
	_piece(Vector3(19.46,1.46,-5.141),Vector3(.055,.33,.030),BRASS)
	var instruction:Label3D=host.label_sign(Vector3(20.30,2.02,-5.146),"泄压支路  →  压差闩",LETTER,.0048)
	instruction.rotation.y=PI

func _build_console()->void:
	_piece(Vector3(17.35,.73,-5.17),Vector3(1.74,1.46,.48),IRON,true)
	_piece(Vector3(17.35,1.45,-5.38),Vector3(1.84,.14,.62),DULL)
	var decal:Label3D = host.label_sign(Vector3(17.35,1.92,-5.426),"泄压支路",LETTER,.0056)
	decal.rotation.y = PI
	lever = Node3D.new()
	lever.position = Vector3(17.12,1.32,-5.49)
	add_child(lever)
	_piece(lever.position-Vector3(0,.19,0),Vector3(.079,.39,.076),BRASS).reparent(lever,true)
	_piece(lever.position-Vector3(0,.37,.019),Vector3(.26,.10,.11),Color("#a26b4f")).reparent(lever,true)
	_piece(Vector3(19.08,1.34,-9.55),Vector3(.97,.70,.27),IRON)
	_piece(Vector3(19.08,.78,-9.47),Vector3(.57,.38,.204),DULL)
	_piece(Vector3(19.08,.789,-9.34),Vector3(.235,.053,.105),BRASS)
	_piece(Vector3(19.08,1.34,-9.384),Vector3(.79,.52,.038),Color("#293632"))
	for i in 9:
		var a:float = lerpf(-1.12,1.12,float(i)/8.0)
		var tick := _piece(Vector3(19.08+sin(a)*.275,1.29+cos(a)*.275,-9.348),Vector3(.017,.064,.019),SIGNAL if i<3 else BRASS,false,true)
		tick.rotation.z = -a
	dial = Node3D.new()
	dial.position=Vector3(19.08,1.29,-9.334)
	add_child(dial)
	_piece(dial.position+Vector3(0,.10,.014),Vector3(.022,.22,.018),LETTER,false,true).reparent(dial,true)
	host.label_sign(Vector3(19.08,1.82,-9.464),"低  ·  压差  ·  高",LETTER,.0043)
	host.label_sign(Vector3(19.08,.91,-9.455),"旁路闩",LETTER,.0047)

func hint(feet:Vector3,flow)->String:
	if feet.distance_to(BLEED)<1.44:
		if not flow.valve_state[0]: return "先完成 01 风机换向"
		if not bleed_open: return "%s 打开泄压支路"
	if feet.distance_to(LATCH)<1.53:
		if released: return "平衡旁路已开"
		if not flow.valve_state[0]: return "先完成 01 风机换向"
		if not bleed_open: return "压差过高 · 先打开泄压支路"
		return "%s 解开旁路闩"
	return ""

func interact(feet:Vector3,flow)->bool:
	if feet.distance_to(BLEED)<1.44:
		if flow.valve_state[0]: bleed_open = true
		return true
	if feet.distance_to(LATCH)<1.53:
		if flow.valve_state[0] and bleed_open: released = true
		return true
	return false

func advance(dt:float,flow)->void:
	var demand:float = .11 if (bleed_open or flow.valve_state[1]) else .76+.24*flow.pulse(1)
	reading = move_toward(reading,demand,dt*3.0)
	dial.rotation.z = lerpf(1.12,-1.12,reading)
	lever.rotation.z = move_toward(lever.rotation.z,1.08 if bleed_open else 0.0,dt*5.0)
	if released and gate_phase<1.0:
		gate_phase = move_toward(gate_phase,1.0,dt/1.05)
		gate.position.y = lerpf(1.22,3.88,smoothstep(0.0,1.0,gate_phase))
	var now:String = "平衡旁路已开" if gate_phase>=1.0 else ("正在开门" if released else ("压差已平衡" if bleed_open else "压差锁定"))
	if now!=word:
		word=now
		host.local_words.put(marker,word)

func _piece(at:Vector3,size:Vector3,tint:Color,solid:=false,unlit:=false)->MeshInstance3D:
	var result:MeshInstance3D = host.box(at,size,tint,solid,unlit)
	if not unlit and (tint==IRON or tint==DULL):
		result.material_override=host.dressing.finish(2 if tint==IRON else 1)
	return result
