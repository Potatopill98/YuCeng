extends Node3D
## Chapter 08 offline only. Raised inspection steel loses support onto the
## original floor. It adds no death, player impulse or chase clock.
const CENTRE:=218.
const APPROACH:=212.62
const SHEAR_IN:=215.18
const SHEAR_OUT:=221.65
const EXIT:=224.28
const HEIGHT:=.82
const LEFT:=-1.64
const RIGHT:=.71
const RAIL:=2.36
const RELEASE:=.561
const REST:=.98
const THICK:=.16
var stage
var leaves:Array[Node3D]=[]
var tell:Array[Node3D]=[]
var shear_pins:Array[Node3D]=[]
var support:StaticBody3D
var released:=false
var bins:Dictionary={}

func install(owner_level) -> void:
	stage=owner_level
	name="InspectionDeckSoloS218"
	var at:Vector3=stage.track.at(CENTRE)
	var ahead:Vector3=stage.track.at(CENTRE+.33)
	var forward:=at.direction_to(ahead)
	transform=Transform3D(Basis(Vector3.UP,atan2(-forward.x,-forward.z)),at)
	_ramp("ApproachRamp",APPROACH,0.,SHEAR_IN,HEIGHT)
	_ramp("DischargeRamp",SHEAR_OUT,HEIGHT,EXIT,0.)
	# The original y=0 floor remains the catch floor. The right pathway
	# does not share any of the falling section or its collision state.
	var mid:=Vector3((LEFT+RIGHT)*.5,HEIGHT-THICK*.5,CENTRE-(SHEAR_IN+SHEAR_OUT)*.5)
	support=_body("ShearingSupport",mid,Vector3(RIGHT-LEFT,THICK,SHEAR_OUT-SHEAR_IN+.018),Basis.IDENTITY)
	var step:float=(SHEAR_OUT-SHEAR_IN)*.50
	for i in 2:
		var leaf:=Node3D.new()
		leaf.name="InspectionPanel%d"%(i+1)
		leaf.position=Vector3(mid.x,mid.y,CENTRE-SHEAR_IN-(float(i)+.5)*step)
		add_child(leaf)
		_mesh(leaf,Vector3.ZERO,Vector3(RIGHT-LEFT-.010,THICK-.004,step-.018),"564e3b")
		for s:float in [-1.,1.]:
			_mesh(leaf,Vector3(s*1.05,THICK*.5,.0),Vector3(.09,.026,step-.06),"898470")
		for z:float in [-step*.5+.11,step*.5-.094]:
			var rib:=_mesh(leaf,Vector3(0,THICK*.5+.013,z),Vector3(2.13,.020,.060),"383c38")
			if z>0.:
				# The near sheared edge travels entirely with each plate.
				rib.material_override=stage.mat("inspection/b7a37e:0.47","b7a37e",.47)
		leaves.append(leaf)
	# Tether housings above the view of the held torch. Before the bridge
	# drops, the hinged covers move outwards and expose their bright cores.
	# The frame and cores share the existing two fixed-material batches.
	for i in 2:
		var side:=float(2*i-1)
		var side_x:=-1.89 if i==0 else 2.05
		var front:=CENTRE-SHEAR_IN+.44
		var hinge:=Node3D.new()
		hinge.name="KeeperCover%d"%(i+1)
		hinge.position=Vector3(side_x,1.75,front+.082)
		add_child(hinge)
		_mesh(hinge,Vector3(-side*.105,-.27,0),Vector3(.246,.574,.061),"46504b")
		_trim(Vector3(side_x-side*.105,1.48,front+.022),Vector3(.089,.459,.030),"b7a37e",.47)
		_trim(Vector3(side_x-side*.105,1.49,front-.015),Vector3(.308,.61,.050),"67706b")
		_trim(Vector3(side_x,1.07,front),Vector3(.054,.788,.079),"67706b")
		tell.append(hinge)
	# Glowing shear pins under the dropping edge that visibly snap outward before collapse,
	# plus exposed steel pit cross-girders on the catch floor underneath.
	for i in 2:
		var sx:float=LEFT-.04 if i==0 else RIGHT+.04
		var pin:=Node3D.new()
		pin.name="ShearPin%d"%(i+1)
		pin.position=Vector3(sx,HEIGHT-.12,CENTRE-SHEAR_IN-.35)
		add_child(pin)
		stage.pbr.box(pin,Vector3.ZERO,Vector3(.34,.12,.18),"ff6430",6,1.85)
		shear_pins.append(pin)
	for k in 5:
		var gz:float=lerpf(CENTRE-SHEAR_IN-.45,CENTRE-SHEAR_OUT+.45,float(k)/4.)
		_trim(Vector3((LEFT+RIGHT)*.5,.038,gz),Vector3(RIGHT-LEFT-.18,.072,.14),"2d3436")
		_trim(Vector3((LEFT+RIGHT)*.5,.078,gz),Vector3(RIGHT-LEFT-.32,.018,.045),"c97b3e",.42)
	# Geometry, not an arrow or colouring alone: the surviving side has a
	# fixed, continuous rail and two parallel, low, static floor marks.
	for i in 8:
		var z:=CENTRE-APPROACH-float(i)*1.63
		_trim(Vector3(RAIL,.36,z),Vector3(.079,.72,.084),"67706b")
		_trim(Vector3(1.04,.018,z),Vector3(.085,.020,.56),"b7a37e",.47)
		_trim(Vector3(1.23,.018,z),Vector3(.085,.020,.56),"b7a37e",.47)
	for y:float in [.43,.72]:
		_trim(Vector3(RAIL,y,CENTRE-(APPROACH+EXIT)*.5),Vector3(.073,.067,EXIT-APPROACH+.32),"67706b")
	_trim(Vector3(RAIL,.736,CENTRE-(APPROACH+EXIT)*.5),Vector3(.077,.025,EXIT-APPROACH+.35),"b7a37e",.47)
	for x:float in [-1.45,-.73,-.03,.62]:
		_trim(Vector3(x,.43,CENTRE-SHEAR_OUT+.043),Vector3(.07,.71,.069),"777162")
	_trim(Vector3((LEFT+RIGHT)*.5,.80,CENTRE-SHEAR_OUT+.042),Vector3(RIGHT-LEFT,.087,.084),"b7a37e",.47)
	_flush()
	drive(-1.,0.,true)

func _ramp(label:String,a:float,y0:float,b:float,y1:float) -> void:
	var slope:=Basis(Vector3.RIGHT,atan2(y1-y0,b-a))
	var at:=Vector3((LEFT+RIGHT)*.5,(y0+y1)*.5,CENTRE-(a+b)*.5)
	var size:=Vector3(RIGHT-LEFT,THICK,Vector2(b-a,y1-y0).length()+.012)
	var ramp:=_body(label,at-slope.y*(THICK*.5),size,slope)
	_mesh(ramp,Vector3.ZERO,size,"4e4c3f")
	for x:float in [-1.11,1.11]:
		_mesh(ramp,Vector3(x,THICK*.5+.012,0),Vector3(.091,.024,size.z-.04),"898470")
	if label=="DischargeRamp":
		# The old center no longer connects straight after the fall.
		# The fixed open shore lets either side of the depression escape.
		var y:=HEIGHT*.5
		var z:=CENTRE-a-.027
		_body("DischargeRiser",Vector3((LEFT+RIGHT)*.5,y,z),Vector3(RIGHT-LEFT,HEIGHT,.059),Basis.IDENTITY)
		_trim(Vector3((LEFT+RIGHT)*.5,y,z),Vector3(RIGHT-LEFT,HEIGHT,.062),"363b38")

func _body(label:String,at:Vector3,size:Vector3,axes:Basis) -> StaticBody3D:
	var n:=StaticBody3D.new()
	n.name=label
	n.transform=Transform3D(axes,at)
	n.collision_mask=0
	add_child(n)
	var sh:=CollisionShape3D.new()
	var block:=BoxShape3D.new()
	block.size=size
	sh.shape=block
	n.add_child(sh)
	return n

func _mesh(parent:Node3D,at:Vector3,size:Vector3,swatch:String) -> MeshInstance3D:
	var kind:int=5 if swatch in ["564e3b","4e4c3f"] else 0
	return stage.pbr.box(parent,at,size,swatch,kind,0.,Vector3.ZERO,"ffa630",37.)

func _trim(at:Vector3,size:Vector3,swatch:String,glow:float=0.) -> void:
	var key:="%s:%.2f"%[swatch,glow]
	var kind:int=6 if glow>.1 else (3 if swatch in ["67706b","777162"] else 0)
	if not bins.has(key): bins[key]=[stage.pbr.mat(swatch,kind,glow),[]]
	bins[key][1].append(Transform3D(Basis.IDENTITY.scaled_local(size),at))

func _flush() -> void:
	for key:String in bins:
		var row:Array=bins[key]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=BoxMesh.new()
		mm.instance_count=row[1].size()
		for i in mm.instance_count: mm.set_instance_transform(i,row[1][i])
		var mesh:=MultiMeshInstance3D.new()
		mesh.multimesh=mm
		mesh.material_override=row[0]
		mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh.visibility_range_end=37.
		add_child(mesh)
	bins.clear()

func drive(opened:float,clock:float,authority:bool) -> void:
	var age:=0. if opened<0. else maxf(0.,clock-opened)
	released=age>=RELEASE
	var layer:=1 if authority and not released else 0
	if support.collision_layer!=layer: support.collision_layer=layer
	var mid_x:=(LEFT+RIGHT)*.5
	for i in leaves.size():
		var u:=smoothstep(RELEASE+float(i)*.032,REST+float(i)*.052,age)
		var panel:=leaves[i]
		panel.position.x=mid_x-.26*u
		panel.position.y=HEIGHT-THICK*.5-.81*u*u
		panel.rotation.z=-.254*u
		panel.rotation.x=(.087 if i==0 else -.115)*u
	for i in tell.size():
		var side:=float(2*i-1)
		var u:=smoothstep(.025+float(i)*.042,.315+float(i)*.053,age)
		var latch:=tell[i]
		# Deliberate one-time silhouette change, no flashing or dynamic light.
		latch.rotation.z=side*1.36*u
		latch.position.y=1.75-.112*smoothstep(RELEASE,.84,age)
	for i in shear_pins.size():
		var side:=float(2*i-1)
		var base_x:float=LEFT-.04 if i==0 else RIGHT+.04
		var snap:=smoothstep(.18,RELEASE,age)
		shear_pins[i].position.x=base_x+side*.34*snap
		shear_pins[i].rotation.z=-side*.48*snap
