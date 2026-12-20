extends RefCounted
## Offline stock fixture builder. Uses no editor- or graphics-only readback.
const R:=preload("res://counterbelt/rules.gd")
const PAPER:=Color("#e1d3aa")
const BONE:=Color("#e7d5a1")
const LIME:=Color("#aeaa94")
const TILE:=Color("#425f5d")
const DARK:=Color("#232e32")
const TIN:=Color("#8799a4")
const ANCHOR:=Color("#172026")
const SMOKE:=Color("#555d55")
const KIT:=Color("#314954")
const BRASS:=Color("#ab894f")
const SIENNA:=Color("#8f553d")
const CORAL:=Color("#ad5544")
const YELLOW:=Color("#e8b663")
const AQUA:=Color("#bee1df")
const WARM:=Color("#ffd8a5")
const AX:=Vector3(.0,.0,PI*.5)
const AZ:=Vector3(PI*.5,.0,.0)
const H:=4.443
var root:=StaticBody3D.new()
var bins:Dictionary={}
var joints:Array[String]=[]
var labels:=0
var collision_n:=0
var boxes:=0
var plugs:=0
var panes:=0
var bulbs:=0
var batches:=0
var bodies:=0
var shaft:=0

func part(owner:Node3D,id:String,p:Vector3,kind:=0)->Node3D:
	var n:Node3D
	match kind:
		1:
			var model:=AnimatableBody3D.new()
			model.sync_to_physics=false
			n=model
			bodies+=1
		2:
			var model:=CharacterBody3D.new()
			model.collision_layer=2
			model.collision_mask=1
			model.floor_constant_speed=true
			model.floor_block_on_wall=false
			model.platform_floor_layers=0
			model.floor_snap_length=.183
			n=model
			bodies+=1
		_:n=Node3D.new()
	n.name=id
	owner.add_child(n)
	n.position=p
	joints.append(id)
	return n

func solid(owner:CollisionObject3D,p:Vector3,s:Vector3)->void:
	var b:=BoxShape3D.new()
	b.size=s
	var collision:=CollisionShape3D.new()
	collision.position=p
	collision.shape=b
	owner.add_child(collision)
	collision_n+=1

func cell(owner:Node3D,p:Vector3,s:Vector3,c:Color,tier:float,kind:int,axis:=Vector3.ZERO)->void:
	if not bins.has(owner):bins[owner]=[[],[],[],[],[],[],[]]
	var tint:=Color(c.r,c.g,c.b,tier)
	bins[owner][kind].append([Transform3D(Basis.from_euler(axis).scaled_local(s),p),tint])

func plate(owner:Node3D,p:Vector3,s:Vector3,c:Color,flag:=.333,axis:=Vector3.ZERO)->void:
	boxes+=1
	cell(owner,p,s,c,flag,1 if flag>1. else 0,axis)

func block(owner:CollisionObject3D,p:Vector3,s:Vector3,c:Color,flag:=.333)->void:
	solid(owner,p,s)
	plate(owner,p,s,c,flag)

func tube(owner:Node3D,p:Vector3,d:float,h:float,c:Color,axis:=Vector3.ZERO,flag:=.559)->void:
	plugs+=1
	cell(owner,p,Vector3(d,h,d),c,flag,3 if d>.274 else 2,axis)

func rod(owner:Node3D,p:Vector3,q:Vector3,d:float,c:Color,flag:=.559)->void:
	var v:=q-p
	var quat:=Quaternion(Vector3.UP,v.normalized())
	tube(owner,(p+q)*.5,d,v.length(),c,quat.get_euler(),flag)

func pane(owner:Node3D,p:Vector3,s:Vector2,axis:=Vector3.ZERO)->void:
	panes+=1
	cell(owner,p,Vector3(s.x,s.y,1.),Color.WHITE,.0,4,axis)

func ambient(owner:Node3D,p:Vector3,energy:float,reach:float,c:Color)->void:
	var l:=OmniLight3D.new()
	owner.add_child(l)
	l.position=p
	l.omni_range=reach
	l.light_color=c
	l.light_energy=energy
	l.shadow_enabled=false
	bulbs+=1

func plaque(owner:Node3D,p:Vector3,s:Vector2,zh:String,en:String,px:float,yaw:=.0,tint:=PAPER)->void:
	var axis:=Vector3(.0,yaw,.0)
	var f:=Vector3.BACK.rotated(Vector3.UP,yaw)
	var right:=Vector3.RIGHT.rotated(Vector3.UP,yaw)
	plate(owner,p,Vector3(s.x,s.y,.071),KIT,.562,axis)
	plate(owner,p+f*.039,Vector3(s.x-.083,s.y-.072,.017),ANCHOR,.422,axis)
	for i:float in [-1.,1.]:
		tube(owner,p+f*.05+right*i*(s.x*.5-.093),.034,.018,TIN,axis+AZ,.542)
	var label:=Label3D.new()
	owner.add_child(label)
	label.position=p+f*.058
	label.rotation=axis
	label.pixel_size=px
	label.font_size=45
	label.modulate=tint
	label.outline_size=4
	label.double_sided=false
	label.set_meta("sign",[zh,en,px])
	labels+=1

func lamps(owner:Node3D,p:Vector3,w:float,warm:bool,reach:float,power:float)->void:
	plate(owner,p,Vector3(w,.161,.518),DARK,.341)
	plate(owner,p+Vector3.DOWN*.083,Vector3(w-.041,.027,.477),TIN,.527)
	var color0:=WARM if warm else AQUA
	for i:float in [-1.,1.]:
		tube(owner,p+Vector3(.0,-.113,i*.121),.09,w-.21,color0,AX,.997 if power>.0 else .512)
		tube(owner,p+Vector3(.0,-.184,i*.174),.026,w-.019,SMOKE,AX,.54)
		plate(owner,p+Vector3(i*(w*.5-.096),-.105,.0),Vector3(.125,.18,.468),KIT,.324)
		rod(owner,p+Vector3(i*(w*.5-.09),.061,.117),Vector3(p.x+i*(w*.5-.09),H,p.z+.117),.028,ANCHOR,.468)
	for n in 8:
		tube(owner,p+Vector3(w*(n-3.5)/8.,-.196,.0),.021,.432,SMOKE,AZ,.557)
	if power>.0:ambient(owner,p+Vector3.DOWN*.32,power,reach,color0)

func stock(owner:Node3D,p:Vector3,s:Vector3,c:Color,kind:int)->void:
	cell(owner,p,s,c,1.,kind)

func read_assets()->void:
	var box:=BoxMesh.new()
	box.size=Vector3.ONE
	var range08:=CylinderMesh.new()
	range08.height=1.
	range08.top_radius=.5
	range08.bottom_radius=.5
	range08.rings=0
	range08.radial_segments=10
	var range28:=range08.duplicate() as CylinderMesh
	range28.radial_segments=28
	var glass:=QuadMesh.new()
	glass.size=Vector2.ONE
	var meshes:Array[Mesh]=[box,box,range08,range28,glass,box,box]
	for group:Node3D in bins:
		for i in meshes.size():
			var queue:Array=bins[group][i]
			if queue.is_empty():continue
			var block0:=PackedFloat32Array()
			block0.resize(queue.size()*16)
			var row:=0
			for entry in queue:
				var tr:Transform3D=entry[0]
				var c:Color=entry[1]
				for axis in 3:
					block0[row]=tr.basis.x[axis]
					block0[row+1]=tr.basis.y[axis]
					block0[row+2]=tr.basis.z[axis]
					block0[row+3]=tr.origin[axis]
					row+=4
				for j in 4:
					block0[row]=c[j]
					row+=1
			var stock0:=MultiMesh.new()
			stock0.transform_format=MultiMesh.TRANSFORM_3D
			stock0.use_colors=true
			stock0.mesh=meshes[i]
			stock0.instance_count=queue.size()
			var v:=MultiMeshInstance3D.new()
			v.set_meta("batch",i)
			v.set_meta("rows",block0)
			v.multimesh=stock0
			v.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			group.add_child(v)
			batches+=1
	bins.clear()
	root.name="DockTerminalStock"
	root.set_meta("statistics",[boxes,plugs,panes,batches,collision_n,labels,bulbs,bodies,shaft])
	root.set_meta("joints",joints)
