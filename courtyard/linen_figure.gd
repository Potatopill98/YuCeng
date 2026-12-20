extends Node3D
## A single shadowless rig; its sleeves and hood are seen in the scene.
## Only the contacted local player gets the small view-locked relief.
const P=preload("res://courtyard/linen_pounce.gd")
var actor:Node3D
var face_view:Node3D
var relief:Node3D
var sides:Array[Node3D]=[]
var sleeves:Array[Node3D]=[]
var forearms:Array[Node3D]=[]
var hands:Array[MeshInstance3D]=[]
var covering:Array[MeshInstance3D]=[]
const Sculpt=preload("res://courtyard/widow.gd")
var weave=Sculpt.new()
var closeup=Sculpt.new(.52)
var skull:MeshInstance3D
var hood:Node3D
var cotton
var wrists:Array[Node3D]=[]
var own_seen:float=-30.
var own_event:float=-30.
var seed_id:int=0
var initial_sample:bool=true
var own_elapsed:float=0.
var witness_frames:int=0
var near_frames:int=0
var near_events:int=0
var anchor_contact:Vector3=Vector3.ZERO

func mount()->void:
	name="LaundryPounceActor"
	actor=_joint(self,"HoodAndGrippingSleeves",Vector3.ZERO)
	actor.visible=false
	weave.piece(actor,"shroud")
	hood=_joint(actor,"Neck",Vector3(0,1.61,.084))
	skull=weave.piece(hood,"skull")
	for i in 2:
		var joint:=_joint(actor,"Shoulder"+str(i),Vector3.ZERO)
		sides.append(joint)
		sleeves.append(_joint(joint,"UpperArm",Vector3.ZERO))
		forearms.append(_joint(joint,"Forearm",Vector3.ZERO))
		weave.piece(sleeves[i],"sleeve")
		weave.piece(forearms[i],"cuff")
		var wrist=_joint(joint,"Wrist",Vector3.ZERO)
		wrists.append(wrist)
		hands.append(weave.piece(wrist,"fingers"))
		if i==0:hands[i].scale.x=-1.
	face_view=_joint(self,"LocalVictimViewOnly",Vector3.ZERO)
	face_view.visible=false
	relief=_joint(face_view,"FoldPlasterRelief",Vector3.ZERO)
	closeup.piece(relief,"skull")
	closeup.piece(relief,"shroud",Vector3(0,-1.61,-.089))
	for i in 2:
		covering.append(closeup.piece(face_view,"winding"))

func _costume(on:bool,t:float):
	if on and cotton==null:
		cotton=preload("res://office/cotton.gd").new()
		cotton.kind=1
		cotton.cover(actor)
		cotton.cover(face_view)
		cotton.face(hood).scale=Vector3.ONE*.83
		cotton.face(relief).scale=Vector3.ONE*.51
		cotton.suit(actor,Vector3(0,1.05,0))
		for i in 2:
			cotton.paw(wrists[i],Vector3.ZERO,.82)
			for limb in [sleeves[i],forearms[i]]:
				cotton.puff(cotton.pivot(limb),Vector3.ZERO,Vector3(.19,1.19,.19),"ffdb95")
	if cotton:
		if cotton.active!=on:cotton.wear(on)
		if on:cotton.update(t,.66)

func _joint(parent:Node3D,tag:String,at:Vector3)->Node3D:
	var n:=Node3D.new()
	n.name=tag
	parent.add_child(n)
	n.position=at
	return n

func _segment(arm:Node3D,from:Vector3,to:Vector3)->void:
	var edge:Vector3=to-from
	arm.position=(from+to)*.5
	arm.basis=Basis(Quaternion(Vector3.DOWN,edge.normalized())).scaled_local(Vector3(1.,maxf(.035,edge.length()),1.))

func drive(game,b,clock:float,age:float,soft:bool,dt:float)->void:
	var r=game.game

	var id0:int=b.get_instance_id()
	if seed_id!=id0:
		seed_id=id0
		initial_sample=true
		own_seen=-30.
		own_event=-30.
	if b.caught_at<own_seen and not b.grab_live():
		own_seen=b.caught_at
		own_event=-30.
	var own:Dictionary=r.peers[r.me]
	var witnessed:Dictionary={}
	if b.grab_live() or b.phase==b.WATCH:
		for a in r.peers.values():
			if a.slot==b.victim:
				witnessed=a
				break
	var grip:bool=not witnessed.is_empty()
	var shutter:bool=b.phase==b.WATCH and grip
	var tracking:bool=shutter or (b.phase==b.RETREAT and not b.rear and age>=P.WARNING-.07)
	if tracking or b.phase==b.WATCH:
		_costume(game.level.lighting.cotton,age)
		weave.textile.set_shader_parameter("motion",age)
	var take:float=0.
	if tracking:
		var aim:Vector3=b.ghost_center(age)
		var south:bool=P.moves_south(age)
		if grip:
			var hold:float=maxf(0.,clock-b.caught_at)
			var start_age:float=maxf(0.,b.caught_at-b.stamp)
			var initial:Vector3=b.ghost_center(start_age)
			south=P.moves_south(start_age)
			var side_z:float=-.49 if south else .49
			take=smoothstep(0.,.235,hold)
			var hug:Vector3=Vector3(witnessed.p.x,0.,clampf(witnessed.p.z+side_z,b.CURTAIN_Z-3.52,b.SAFE_Z+.41))
			if shutter:
				# The other seats see it descend and fold its arms around this body.
				aim=witnessed.p+Vector3(0.,lerpf(2.15,0.,smoothstep(0.,.33,hold)),.36)
				south=false
			else:
				aim=initial.lerp(hug,take)
			anchor_contact=witnessed.p
			witness_frames+=1
		actor.position=aim+Vector3.UP*(.034+(.038 if soft else .069)*sin(age*8.7))
		actor.rotation.y=0. if south else PI
		if not grip:
			actor.rotation.y=PI*(1.-smoothstep(P.TURN_START-.091,P.TURN_START+.092,age))
		var stride:float=age*(5. if soft else 9.)
		var recoil:=smoothstep(.67,.97,age)*(1.-smoothstep(1.29,1.59,age))
		hood.rotation=Vector3(.126+.10*sin(stride)-.15*recoil,.14*cos(3.*age),-.33+.13*sin(4.2*age))
		hood.position.z=.09+.055*take+.038*recoil
		for i in 2:
			var side:float=float(i*2-1)
			var sway:float=side*sin(stride)*(.035 if soft else .109)
			var shoulder:=Vector3(side*.224,1.379,.004)
			var elbow:=Vector3(side*lerpf(.574,.421,take),1.129+.146*side+sway,.063+.247*take-.148*side)
			var palm:=Vector3(side*lerpf(.881,.213,take),1.277+.207*side-sway,.239+.323*take+.12*cos(stride)*side)
			_segment(sleeves[i],shoulder,elbow)
			_segment(forearms[i],elbow,palm)
			wrists[i].position=palm
			wrists[i].rotation=Vector3(-.28+sway,side*lerpf(.79,-.32,take),-.52*side+sway)
	# Only a new confirmation for this seat, near the actual grip. The
	# initial packet for a joining seat can never replay an older close-up.
	if initial_sample:
		initial_sample=false
		own_seen=b.caught_at
	elif b.caught_at>own_seen:
		own_seen=b.caught_at
		if grip and not own.down and own.grace<=0. and b.victim==own.slot and (b.phase==b.WATCH or (absf(own.p.x-b.POINTS[b.wrong].x)<1.56 and own.p.z>=b.CURTAIN_Z-3.98 and own.p.z<=b.SAFE_Z+.45)) and clock-b.caught_at<=.68:
			own_event=b.caught_at
			own_elapsed=0.
			near_events+=1
	var active:bool=grip and own_event==b.caught_at and b.victim==own.slot and not own.down
	if active: own_elapsed=maxf(own_elapsed+dt,maxf(0.,clock-b.caught_at))
	face_view.visible=active and own_elapsed<.78
	actor.visible=tracking and not face_view.visible
	if not face_view.visible: return
	closeup.textile.set_shader_parameter("motion",age)
	near_frames+=1
	game.note=false
	game.panel=-1
	game.reading=-1
	game.kit.hide_kit()
	game.torch.visible=false
	var t:float=own_elapsed
	var lurch:float=smoothstep(.02,.29,t)
	var settle:float=smoothstep(.57,.78,t)
	var reveal:float=smoothstep(.18,.36,t)*(1.-settle)
	var z:float=lerpf(-1.18,-.456,lurch)-.21*settle
	var g:float=.50 if soft else 1.
	face_view.global_transform=game.cam.global_transform
	relief.visible=t>=.22
	relief.position=Vector3(-.081+.090*lurch,.018+.008*lurch,z)
	relief.rotation=Vector3(-.07,.32*(1.-lurch),-.14*g*lurch)
	for i in 2:
		var side:float=float(i*2-1)
		covering[i].position=Vector3(side*lerpf(.076,.272,reveal),.010,z+.102)
		covering[i].rotation.z=side*(.34+.18*reveal)
