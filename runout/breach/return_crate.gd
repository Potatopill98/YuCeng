extends Node3D
## A single returned packing case. It never moves players by belt force.
## Units: host seconds since the event, old longitudinal distance, cross-track offset.
const SLOT:=4
const TRIGGER_STATION:=378.30 # The normal station-minus-7.3 event fires at s371.
const CENTRE:=388.
const TURN_AT:=3.24
const HALF_WIDTH:=.39
const HALF_DEPTH:=.48
const WALL_LIMIT:=2.39
const ACOUSTIC_LAYER:=512
const ROUTE := [
	Vector3(0.,376.20,-.84), Vector3(.58,377.45,-.84),
	Vector3(1.30,381.12,-.84), Vector3(1.88,385.47,-.32),
	Vector3(2.47,390.30,.12), Vector3(2.95,393.79,.12),
	Vector3(3.24,394.12,.08), Vector3(3.51,393.85,-.39),
	Vector3(3.89,392.12,-.82), Vector3(4.66,387.75,-.99),
	Vector3(5.49,382.96,-1.02), Vector3(6.50,376.20,-1.02)]
const ENTRY_BAY_FROM:=374.
const EXIT_BAY_TO:=401.
var stage
var crate:AnimatableBody3D
var crate_beacon:MeshInstance3D
var pointer:Node3D
var source:AudioStreamPlayer3D
var materials:Dictionary={}
var kit:Dictionary={}
var last_side:=-1
var event_id:=-1.
var sound_bits:=0

static func sample(seconds:float) -> Vector2:
	# Read the same piecewise physical track on host and client. Time can
	# skip ahead on a received packet; there is never a second case.
	var sec:=clampf(seconds,0.,ROUTE[-1].x)
	for i in range(ROUTE.size()-1):
		var a:Vector3=ROUTE[i]
		var b:Vector3=ROUTE[i+1]
		if sec>b.x: continue
		var k:=(sec-a.x)/(b.x-a.x)
		return Vector2(lerpf(a.y,b.y,k),lerpf(a.z,b.z,k))
	return Vector2(ROUTE[-1].y,ROUTE[-1].z)

static func local_position(at:float) -> Vector3:
	var pos:=sample(at)
	return Vector3(pos.y,.473,CENTRE-pos.x)

static func heading(at:float) -> float:
	var first:=local_position(maxf(0.,at-.08))
	var tail:=local_position(minf(ROUTE[-1].x,at+.08))
	var dir:=tail-first
	if dir.length_squared()<.00001: return 0. if at<TURN_AT else PI
	return atan2(-dir.x,-dir.z)

static func section_shell(d:float) -> bool:
	return d>=370. and d<=405.

func attach_to(level) -> void:
	stage=level
	name="ReturnedPackingCaseB"
	var track=stage.track
	var where:Vector3=track.at(CENTRE)
	var axis:Vector3=where.direction_to(track.at(CENTRE+.2))
	transform=Transform3D(Basis(Vector3.UP,atan2(-axis.x,-axis.z)),where)
	crate=AnimatableBody3D.new()
	crate.name="SameCaseKinematic"
	crate.sync_to_physics=false
	crate.collision_mask=0
	add_child(crate)
	var hit:=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(HALF_WIDTH*2.,.90,HALF_DEPTH*2.)
	hit.shape=shape
	crate.add_child(hit)
	_panel(crate,Vector3.ZERO,Vector3(.773,.83,.948),"405357")
	_panel(crate,Vector3(0,.414,0),Vector3(.779,.055,.953),"758479")
	for z in [-.31,.31]:
		_panel(crate,Vector3(0,.454,z),Vector3(.78,.030,.062),"adab94")
		_panel(crate,Vector3(-.382,0.,z),Vector3(.026,.86,.066),"849387")
		_panel(crate,Vector3(.382,0.,z),Vector3(.026,.86,.066),"849387")
	_panel(crate,Vector3(0,.17,.482),Vector3(.59,.30,.016),"c9b991")
	_panel(crate,Vector3(0,.46,.47),Vector3(.76,.07,.06),"ffa636",1.35)
	crate_beacon=stage.pbr.box(crate,Vector3(0,.58,0),Vector3(.18,.18,.18),"ff6a2e",6,2.2)
	var tag:Label3D=stage.label(crate,Vector3(0,.184,.494),"回 送 · 空 箱",.0025,"263436",true)
	tag.visibility_range_end=16.
	# Overhead steel monorail guide spanning the return shuttle bay.
	for i in 5:
		var z_beam:float=lerpf(-10.,10.,float(i)/4.)
		_trim(Vector3(-.45,3.26,z_beam),Vector3(2.8,.16,.18),"263336")
	_trim(Vector3(-.62,3.14,0.),Vector3(.18,.16,22.),"3c4d52")
	_trim(Vector3(-.62,3.04,0.),Vector3(.08,.05,21.5),"ffa636",.72)
	# Two independent fixed rail sections; their painted rollers are inert.
	# No need to mount the case or pause at a desk. The service shoulder
	# remains a full-height corridor outside every swept case pose.
	for i in range(ROUTE.size()-1):
		var a:Vector3=local_position(float(ROUTE[i].x))-Vector3.UP*.415
		var b:Vector3=local_position(float(ROUTE[i+1].x))-Vector3.UP*.415
		var run:=a.direction_to(b)
		var cross:=run.cross(Vector3.UP)
		for side in [-1.,1.]:
			var offset:Vector3=cross*float(side)*.327
			_trim((a+b)*.5+offset,Vector3(.057,.06,a.distance_to(b)),"647978",0.,atan2(-run.x,-run.z))
	for i in 25:
		_trim(Vector3(1.09,.021,12.4-float(i)*1.06),Vector3(.12,.021,.64),"e7d2a7",.48)
		_trim(Vector3(2.26,.025,12.4-float(i)*1.06),Vector3(.054,.022,.65),"899e97",.37)
	_trim(Vector3(1.46,2.53,11.12),Vector3(1.52,.49,.074),"273436")
	var notice:Label3D=stage.label(self,Vector3(1.46,2.54,11.169),"穿 行 护 边",.00314,"e6dcc6",true)
	notice.visibility_range_end=23.
	pointer=Node3D.new()
	pointer.position=Vector3(-.19,1.46,CENTRE-393.85)
	add_child(pointer)
	_panel(pointer,Vector3(0,0,0),Vector3(.13,.65,.16),"304144")
	_panel(pointer,Vector3(.41,0,0),Vector3(.82,.095,.105),"ffa836",1.35)
	_panel(pointer,Vector3(.78,0,0),Vector3(.16,.24,.16),"ff492e",1.85)
	_flush()
	if not stage.audio_pass.disabled:
		source=stage.audio_pass.point("ReturnedPackingCase",5.4,22.,-11.)
	drive(-1.,0.,true)

func drive(at:float,clock:float,authority:bool) -> void:
	var t:=maxf(0.,clock-at) if at>=0. else 0.
	var role:=int(authority)
	if last_side!=role:
		last_side=role
		crate.collision_layer=1 if authority else ACOUSTIC_LAYER
	crate.position=local_position(t)
	crate.rotation.y=heading(t)
	if crate_beacon:
		crate_beacon.rotation.y=clock*4.8
	pointer.rotation.y=lerpf(0.,-1.11,smoothstep(TURN_AT-.16,TURN_AT+.31,t))

func reset_round() -> void:
	event_id=-1.
	sound_bits=0

func rise_for_hunter(station:float) -> float:
	if not is_instance_valid(crate): return 0.
	var delta:float=absf(station-(CENTRE-crate.position.z))
	var same_lane:=1.-smoothstep(.4,1.20,absf(crate.position.x))
	# The confirmed pursuer steps over a low load rather than ghosting
	# the entire sealed case. Its notched height is packed as usual.
	return 1.08*same_lane*(1.-smoothstep(.71,2.55,delta))

func cues(at:float,clock:float) -> void:
	if at<0. or not is_instance_valid(source): return
	if event_id!=at:
		event_id=at
		sound_bits=0
	var age:=clock-at
	var bus=stage.audio_pass
	for i in 2:
		var cue_time:=.63 if i==0 else TURN_AT
		var bit:=1<<i
		if (sound_bits&bit) or age<cue_time: continue
		sound_bits|=bit
		if age-cue_time<.55:
			var origin:Vector3=crate.global_position if i==0 else pointer.global_position
			var clip="screed" if i==0 else "ram"
			bus.one(source,bus.get_clip(clip),origin,-20. if stage.lighting.reduced else -14.,.94 if i==0 else 1.15)
			if bus.trace: stage.event_trace.append(["return-case" if i==0 else "return-diverter",at,cue_time,origin])

func _panel(parent:Node3D,at:Vector3,size:Vector3,pigment:String,power:float=0.) -> void:
	var kind:int=6 if power>.2 else (3 if pigment in ["758479","adab94","849387"] else 0)
	stage.pbr.box(parent,at,size,pigment,kind,power,Vector3.ZERO,"ffa630",30.)

func _trim(at:Vector3,size:Vector3,pigment:String,power:float=0.,yaw:float=0.) -> void:
	var name0:=pigment+str(power)
	var kind:int=6 if power>.2 else (3 if pigment=="647978" else 0)
	if not kit.has(name0): kit[name0]=[stage.pbr.mat(pigment,kind,power),[]]
	kit[name0][1].append(Transform3D(Basis(Vector3.UP,yaw).scaled_local(size),at))

func _flush() -> void:
	for key in kit:
		var row:Array=kit[key]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=BoxMesh.new()
		mm.instance_count=row[1].size()
		for i in mm.instance_count: mm.set_instance_transform(i,row[1][i])
		var model:=MultiMeshInstance3D.new()
		model.multimesh=mm
		model.material_override=row[0]
		model.visibility_range_end=30.
		model.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(model)
	kit.clear()

