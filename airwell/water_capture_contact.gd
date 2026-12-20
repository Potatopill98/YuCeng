extends RefCounted
## Local cosmetic presentation only. The caller supplies the actual catch age and bearing.
const Appearance := preload("res://airwell/water_entity.gd")
var hinges:Array[Node3D]=[]
var cotton:=false
var active:=false
var reduced:=false
var paused:=false
var approach:=Vector3.BACK
var screen_side:=0.0
var from_rear:=true
var arm:Node3D
var fingers:Array[Node3D]=[]
var soft:StandardMaterial3D
var ridge:StandardMaterial3D
var oval:SphereMesh

func begin(camera:Camera3D, victim:Vector3, attacker:Vector3, yaw:float, comfort:bool) -> void:
	active=true
	reduced=comfort
	approach=Vector3(attacker.x-victim.x,0,attacker.z-victim.z).normalized()
	if approach.is_zero_approx():approach=Vector3.BACK.rotated(Vector3.UP,yaw)
	var lateral:=approach.dot(Vector3.RIGHT.rotated(Vector3.UP,yaw))
	screen_side=signf(lateral) if absf(lateral)>.17 else 0.0
	from_rear=approach.dot(Vector3.FORWARD.rotated(Vector3.UP,yaw))<0.0
	if (DisplayServer.get_name()!="headless" or "--sound-probe" in OS.get_cmdline_user_args()) and not is_instance_valid(arm):
		cotton=Appearance.uses_cotton()
		_build(camera)

func clear() -> void:
	active=false
	if is_instance_valid(arm):arm.hide()

func pause(on:bool) -> void:
	paused=on
	if on and is_instance_valid(arm):arm.hide()

func pose(age:float, camera:Camera3D, victim:Vector3, hand:Node3D, shoulder:bool) -> void:
	if not is_instance_valid(arm):return
	arm.visible=active and not paused and age<.89 and (shoulder or is_instance_valid(hand))
	if not arm.visible:return
	var reach:=1.0 if reduced else smoothstep(.0,.115,age)
	var leave:=0.0 if reduced else smoothstep(.58,.88,age)
	var strain:=.0 if reduced else smoothstep(.19,.38,age)*(1.0-smoothstep(.45,.71,age))
	var wrist_roll:=screen_side*.89 if screen_side!=0.0 else -.37
	if shoulder:
		# Grip the actual character's upper back/shoulder, even though the
		# mesh is parented to the same camera for lifetime management.
		var right:=camera.global_basis.x
		right.y=0.0
		right=right.normalized()
		var actual:=approach.dot(right)
		# Exact rear contact goes to the camera-facing shoulder seam, not to
		# a fabricated opposite attack side. Other contacts keep their bearing.
		var near:=signf((camera.global_position-victim).dot(right))
		var flank:=signf(actual) if absf(actual)>.17 else near
		var grip:=victim+Vector3.UP*1.55+approach*.275+right*(.145*flank)
		var ingress:=grip+approach*.53-Vector3.UP*.25
		arm.position=camera.to_local(ingress.lerp(grip,reach)-Vector3.UP*.29*leave)
		arm.scale=Vector3.ONE*2.33
		arm.rotation=Vector3(-.19,.15*flank,.64*flank)
	else:
		# Existing flashlight local handle, not an arbitrary screen-center sprite.
		# The same carrier remains in the player's hand when the torch is off.
		var grip:=camera.to_local(hand.to_global(Vector3(-.004,.028,-.114)))+Vector3(.014,.012,.010)
		var edge:=Vector3(.289*screen_side,-.094,-.292)
		if screen_side==0.0:
			edge=Vector3(-.020,-.184 if from_rear else .079,-.294)
		arm.position=edge.lerp(grip,reach)+Vector3(-.032,-.119,.016)*leave
		arm.scale=Vector3.ONE*.95
		arm.position+=Vector3(.049,-.056,-.034)*strain
		arm.rotation=Vector3(-.20,.08*screen_side,lerpf(wrist_roll,-.35+screen_side*.80,reach))
	for i in fingers.size():
		var finger:=fingers[i]
		var offset:=.019*float(i)
		var close:=1.0 if reduced else smoothstep(.062+offset,.213+offset,age)
		finger.rotation.x=lerpf(-.12,-.87 if i<4 else -.59,close)-strain*.11
		hinges[i].rotation.x=lerpf(-.16,-.92 if i<4 else -.71,close)-strain*.19
		if i==4:finger.rotation.z=lerpf(1.01,.61,close)

func _build(camera:Camera3D) -> void:
	arm=Node3D.new()
	arm.name="WaterContactGrip"
	arm.hide()
	camera.add_child(arm)
	# Shared small ellipsoid mesh; no lights, particles, flashing, shadows or physics.
	# Restrained olive rim keeps a separated hand outline inside the dark reservoir.
	oval=SphereMesh.new()
	oval.radial_segments=14
	oval.rings=8
	if cotton:
		soft=_wet_material(Color("#8ECEC9"),Color("#9ED7CF"),.42)
		ridge=_wet_material(Color("#FFBE97"),Color("#FFF2D3"),.33)
	else:
		soft=_wet_material(Color("#34493E"),Color("#506958"),.24)
		ridge=_wet_material(Color("#657664"),Color("#819477"),.22)
	_ellipsoid(arm,Vector3(.0,.001,.0),Vector3(.045,.050,.022),soft)
	_ellipsoid(arm,Vector3(-.003,-.034,-.007),Vector3(.029,.037,.023),soft)
	_ellipsoid(arm,Vector3(-.008,-.078,-.009),Vector3(.041,.089,.032),soft)
	# Three tendons fan over the back of the wrist; their colour echoes
	# the exposed gill comb on the body. Keep the centre of the view clear.
	for i in range(-1,2):
		var tendon:=_ellipsoid(arm,Vector3(.009*i,-.024,.008),Vector3(.004,.084,.005),ridge)
		tendon.rotation.z=-.136*i
		tendon.rotation.x=.037
	for i in range(3):
		var fin:=_ellipsoid(arm,Vector3(.014,-.057-.014*i,-.003),Vector3(.016,.006,.028),ridge)
		fin.rotation.z=-.41
	for i in range(4):
		var pivot:=Node3D.new()
		var x:float=[-.017,-.0055,.006,.017][i]
		var length:float=[.034,.048,.044,.032][i]
		pivot.position=Vector3(x,.016+.004*sin(PI*float(i)/3.0),-.002)
		pivot.rotation.z=[.19,.064,-.064,-.20][i]
		arm.add_child(pivot)
		fingers.push_back(pivot)
		_add_digit(pivot,length,.011 if i<3 else .009)
	var thumb:=Node3D.new()
	thumb.position=Vector3(-.018,-.010,-.002)
	thumb.rotation.z=.84
	arm.add_child(thumb)
	fingers.push_back(thumb)
	_add_digit(thumb,.032,.013)

func _add_digit(pivot:Node3D, length:float, width:float) -> void:
	_ellipsoid(pivot,Vector3(0,length*.22,0),Vector3(width,length*.56,width*.84),soft)
	_ellipsoid(pivot,Vector3(0,length*.49,-.002),Vector3(width*.98,width*.96,width*.9),ridge)
	var hinge:=Node3D.new()
	hinge.position=Vector3(0,length*.48,-.001)
	hinge.rotation.x=-.48
	pivot.add_child(hinge)
	hinges.append(hinge)
	_ellipsoid(hinge,Vector3(0,length*.23,0),Vector3(width*.82,length*.59,width*.68),soft)
	_ellipsoid(hinge,Vector3(0,length*.40,width*.22),Vector3(width*.69,width*.86,width*.30),ridge)

func _wet_material(colour:Color, glint:Color, output:float) -> StandardMaterial3D:
	var material:=StandardMaterial3D.new()
	material.albedo_color=colour
	material.roughness=.63 if cotton else .26
	material.emission_enabled=true
	material.emission=glint
	material.emission_energy_multiplier=output
	return material

func _ellipsoid(parent:Node3D, at:Vector3, size:Vector3, surface:Material) -> MeshInstance3D:
	var piece:=MeshInstance3D.new()
	piece.mesh=oval
	piece.material_override=surface
	piece.position=at
	# SphereMesh default radius .5 and height 1m.
	piece.scale=size
	piece.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(piece)
	return piece
