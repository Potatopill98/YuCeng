extends Node3D
## Isolated Chapter-8 B cut. Station remains the authored longitudinal axis.
## A new walkable side deck, a moving high throat and a real divider.
const HOT_START=303.
const HOT_END=329.
const SLOT=3
const STATION=323.35
const SPLIT_START=317.55
const SPLIT_END=324.65
const MID=2.18
const TURN_BACK=328.57
const LEAF=Vector3(.54,2.86,2.28)
const IMPACT=.69
const AUDIO_LAYER=512 # Guests query the present wall for sound; no guest body authority.
const SAMPLES=[-.86,.86]
var stage
var slabs:Array[AnimatableBody3D]=[]
var top_clamp:Node3D
var acoustic:StaticBody3D
var clearance_body:StaticBody3D
var secondary:StaticBody3D
var warning_lens:MeshInstance3D
var warning_material:StandardMaterial3D
var visual_bins:Dictionary={}
var check_state=-1

static func add_deck(track) -> void:
	# Existing main stations, branch IDs and victory mileage never change.
	for x in range(-1,4):
		var main=Vector2i(x,-36)
		var side=main+Vector2i(0,1)
		if track.stations.has(main) and not track.cells.has(side):
			track.cells[side]=float(track.stations[main])

static func is_local(d:float) -> bool:
	return d>=HOT_START and d<=HOT_END

static func hunter_point(track,d:float,outer:bool) -> Vector3:
	var axis:Vector3=track.at(d)
	if not outer or not is_local(d): return axis
	# The path bends before the divider and merges after its physical end.
	# The other approach can fit 047 as well, so waiting on one side isn't
	# an indefinite blind spot if it needs to come back around the lip.
	var lateral:=4.77*smoothstep(305.,316.7,d)*(1.-smoothstep(323.80,328.42,d))
	return axis+Vector3.BACK*lateral

static func hunter_heading(track,d:float,outer:bool,sign0:float) -> Vector3:
	return hunter_point(track,d+.9*sign0,outer)-hunter_point(track,d,outer)

static func outer_side(track,d:float,p:Vector3) -> bool:
	return p.z-float(track.at(d).z)>MID

static func occludes_contact(space:PhysicsDirectSpaceState3D,a:Vector3,b:Vector3) -> bool:
	if space==null: return false
	var ray:=PhysicsRayQueryParameters3D.create(a+Vector3.UP*1.25,b+Vector3.UP*1.42,1)
	return not space.intersect_ray(ray).is_empty()

static func routed_gap(track,s:float,p:Vector3,chase_s:float,h:Vector3) -> float:
	var direct:=p.distance_to(h)
	if not is_local(s) or not is_local(chase_s): return direct
	if s<SPLIT_START or s>SPLIT_END or chase_s<SPLIT_START or chase_s>SPLIT_END: return direct
	# Distance around the nearer open end, never across the solid divider.
	var side=(p.z-float(track.at(s).z)-MID)*(h.z-float(track.at(chase_s).z)-MID)
	if side>=0.: return direct
	var front:Vector3=track.at(SPLIT_START-.26)+Vector3.BACK*MID
	var rear:Vector3=track.at(SPLIT_END+.26)+Vector3.BACK*MID
	return maxf(direct,minf(p.distance_to(front)+h.distance_to(front),p.distance_to(rear)+h.distance_to(rear)))

func install(level) -> void:
	stage=level
	name="FoldWallRunoutB"
	var track=level.track
	var axis:Vector3=track.at(STATION)
	var forward:Vector3=axis.direction_to(track.at(STATION+.6))
	transform=Transform3D(Basis(Vector3.UP,atan2(-forward.x,-forward.z)),axis)
	# Retaining slab between the narrow lip and the always-open outer bay.
	var divider:=Vector3(MID,1.08,STATION-(SPLIT_START+SPLIT_END)*.5)
	acoustic=_solid(divider,Vector3(.20,2.16,SPLIT_END-SPLIT_START))
	_form(divider,Vector3(.20,2.16,SPLIT_END-SPLIT_START),"343f41")
	for z in [STATION-SPLIT_END+.12,STATION-SPLIT_START-.12]:
		_form(Vector3(MID,1.10,z),Vector3(.28,2.2,.16),"6b8581")
		_form(Vector3(MID,2.24,z),Vector3(.31,.058,.23),"eac991",.44)
	# One permanent lip on each side of the centre; no left/right roulette
	# and no side squeeze when this is traversed by a lagging participant.
	clearance_body=_solid(Vector3(-1.72,.635,.04),Vector3(.20,1.27,1.78))
	secondary=_solid(Vector3(1.72,.635,.04),Vector3(.14,1.27,1.78))
	for x in [-1.72,1.72]:
		_form(Vector3(x,.635,.04),Vector3(.19,1.27,1.78),"4b5451")
		_form(Vector3(x,1.31,.05),Vector3(.23,.065,1.78),"94816c")
	# A broad handrail shape can be seen before the leading latch engages.
	for x in [3.12,6.58]:
		_form(Vector3(x,.063,4.04),Vector3(.08,.023,12.5),"e1d4b0",.40)
		for z in [9.5,6.3,3.1,.1,-1.50]:
			_form(Vector3(x,.107,z),Vector3(.19,.07,.106),"89928a")
	_form(Vector3(4.65,2.86,8.20),Vector3(3.20,.34,.15),"273439")
	_form(Vector3(4.65,2.69,8.30),Vector3(3.21,.047,.071),"b1c9bc",.45)
	var plate:Label3D=stage.label(self,Vector3(4.65,2.88,8.29),"检 修 栈 台",.00425,"ded5b8",true)
	plate.visibility_range_end=24.
	# No light actors or transparent effect. A single amber bar settles
	# instead of flashing; the frame and open route remain clear without it.
	warning_lens=stage.piece(self,Vector3(0,2.88,5.35),Vector3(1.58,.057,.127),stage.mat("fold-marker","ad9259"))
	warning_lens.visibility_range_end=29.
	warning_material=StandardMaterial3D.new()
	warning_material.emission_enabled=true
	warning_material.albedo_color=Color("b68f5c")
	warning_material.emission=Color("ffd49a")
	warning_material.emission_energy_multiplier=.24
	warning_lens.material_override=warning_material
	# Glowing floor & ceiling steel guide tracks signalling the incoming eye-level wall squeeze.
	for z_rail in [-.88,.88]:
		_form(Vector3(0.,.022,z_rail),Vector3(3.96,.032,.14),"232d30")
		_form(Vector3(0.,.044,z_rail),Vector3(3.72,.016,.055),"ff9836",.95)
		_form(Vector3(0.,3.04,z_rail),Vector3(3.96,.12,.16),"232d30")
	# Eye-level sliding steel bulkhead walls that sweep inward to a dramatic yet clean 2.16 m throat
	# (never intruding past MID=2.18 into the outer bypass catwalk, never crushing runners).
	for i in SAMPLES.size():
		var s:=float(2*i-1)
		var leaf:=AnimatableBody3D.new()
		leaf.sync_to_physics=false
		add_child(leaf)
		_add_shape(leaf,LEAF)
		stage.pbr.box(leaf,Vector3.ZERO,LEAF,"344245",2)
		stage.pbr.box(leaf,Vector3(-s*.275,0.,0.),Vector3(.06,2.80,2.22),"ffa230",1,.52)
		stage.pbr.box(leaf,Vector3(-s*.29,.0,1.08),Vector3(.07,2.72,.12),"ff582c",6,1.65)
		for hy in [-.95,0.,.95]:
			stage.pbr.cyl(leaf,Vector3(s*.26,hy,0.),Vector3(s*.68,hy,0.),.18,"bcc8c9",3)
		slabs.append(leaf)
	# Synchronized high overhead clamp beam (stays y >= 2.95 m, cleanly above jump peak).
	top_clamp=Node3D.new()
	top_clamp.name="FoldOverheadClamp"
	add_child(top_clamp)
	stage.pbr.box(top_clamp,Vector3.ZERO,Vector3(3.55,.42,1.65),"2a3538",0)
	stage.pbr.box(top_clamp,Vector3(0.,-.22,.84),Vector3(3.38,.10,.06),"ffa838",1,.75)
	_flush()
	drive(-1.,0.,true)

func warning_at() -> Vector3:
	return global_transform*Vector3(.65,3.08,5.2)

func impact_at() -> Vector3:
	return global_transform*Vector3(1.78,3.13,.31)

func drive(start:float,clock:float,authority:bool) -> void:
	var age:=maxf(0.,clock-start) if start>=0. else 0.
	# Geometry changes in a continuous host-time sweep. Regardless of phase
	# the lowest moving point stays higher than a jumping player's capsule.
	# Hence no network-delay hazard or shutting behind a lead runner.
	var u:=smoothstep(.23,IMPACT,age)
	if check_state!=(1 if authority else 0):
		check_state=1 if authority else 0
		for body in [acoustic,clearance_body,secondary]+slabs:
			body.collision_layer=1 if authority else AUDIO_LAYER
	for i in slabs.size():
		var s:=float(2*i-1)
		var body:=slabs[i]
		# Left slab sweeps -2.02 -> -1.35; right slab sweeps +1.84 -> +1.35 (stays clear of MID=2.18 divider).
		var open_x:float=-2.02 if i==0 else 1.84
		body.position=Vector3(lerpf(open_x,1.35*s,u),1.48,.04*s)
		body.rotation.z=lerpf(.04*s,0.,u)
	if top_clamp:
		top_clamp.position=Vector3(0.,lerpf(4.45,3.02,u),0.)
	warning_material.emission_energy_multiplier=lerpf(.24,1.35,smoothstep(.0,.285,age))*(1.-.32*smoothstep(IMPACT,1.95,age))

func _solid(at:Vector3,size:Vector3) -> StaticBody3D:
	var body:=StaticBody3D.new()
	add_child(body)
	body.position=at
	_add_shape(body,size)
	return body

func _add_shape(body:PhysicsBody3D,size:Vector3) -> void:
	body.collision_mask=0
	var hit:=CollisionShape3D.new()
	hit.shape=BoxShape3D.new()
	(hit.shape as BoxShape3D).size=size
	body.add_child(hit)

func _form(at:Vector3,size:Vector3,swatch:String,power:float=0.) -> void:
	var key:=swatch+":"+str(power)
	var kind:int=6 if power>.2 else (3 if swatch in ["6b8581","89928a"] else 0)
	if not visual_bins.has(key): visual_bins[key]=[stage.pbr.mat(swatch,kind,power),[]]
	visual_bins[key][1].append(Transform3D(Basis.IDENTITY.scaled_local(size),at))

func _flush() -> void:
	for key in visual_bins:
		var row:Array=visual_bins[key]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=BoxMesh.new()
		mm.instance_count=row[1].size()
		for i in mm.instance_count: mm.set_instance_transform(i,row[1][i])
		var view:=MultiMeshInstance3D.new()
		view.multimesh=mm
		view.material_override=row[0]
		view.visibility_range_end=31.
		view.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(view)
	visual_bins.clear()

