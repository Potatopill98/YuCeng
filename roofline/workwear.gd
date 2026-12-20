extends "res://player/uniform.gd"
## Keep the service worker identity and controls. The eye and real capsule
## both lower in the duct. No FOV changes, camera roll or forced yaw.
const D=preload("res://roofline/trail.gd")
var hold_z:=.0
var height:=1.57
var hanging:=false
var compressed:=false
var duck_amount:=.0

func sound(_cue:String,_at:Variant,_gain:float)->AudioStreamPlayer3D:
	# Shared worker walk cycles normally emit their own shoe ticks. The
	# route owns footsteps here, so a suspended body never steps on air.
	return boot_sound

func place_wrist(side:String,x:float)->void:
	# Analytic two-link pose in the existing skeleton's space. Point a
	# weighted elbow down and out, preserving bone lengths without stretching.
	var body:Skeleton3D=figure.rig
	var a:int=figure.bones["Arm"+side]
	var b:int=figure.bones["Elbow"+side]
	var c:int=figure.bones["Wrist"+side]
	var s:=1. if side=="L" else -1.
	var swing:=x*TAU/.896+(.0 if s>0. else PI)
	var hand:=Vector3(x-s*.237+.083*sin(swing),D.GRAB_Y-.042+.044*maxf(.0,cos(swing)),hold_z+.055)
	var goal:=body.global_transform.affine_inverse()*hand
	var upper:=body.get_bone_rest(b).origin
	var lower:=body.get_bone_rest(c).origin
	var anchor:=body.get_bone_global_pose(a).origin
	var aim:=(goal-anchor).normalized()
	var n:=clampf(anchor.distance_to(goal),absf(upper.length()-lower.length())+.001,upper.length()+lower.length()-.001)
	var length1:=(upper.length_squared()-lower.length_squared()+n*n)*.5/n
	var pole:=Vector3(s*.342,-1.,-.133)
	var hinge:=(pole-aim*pole.dot(aim)).normalized()
	var top:=aim*length1+hinge*sqrt(maxf(.0,upper.length_squared()-length1*length1))
	var bottom:=aim*n-top
	var parent:=body.get_bone_global_pose(body.get_bone_parent(a)).basis.orthonormalized()
	var shoulder_turn:=Quaternion(upper.normalized(),(parent.inverse()*top).normalized())
	var forearm:=parent*Basis(shoulder_turn)
	var elbow_turn:=Quaternion(lower.normalized(),(forearm.inverse()*bottom).normalized())
	body.set_bone_pose_rotation(a,shoulder_turn)
	body.set_bone_pose_rotation(b,elbow_turn)

func update(dt:float,actor:CharacterBody3D,camera:Camera3D,yaw:float,pitch:float,moving:bool,_crouch:=0.0,_fast:=false,_owns_first_person_pose:=true)->void:
	height=1.57-preload("res://office/motion.gd").DROP*duck_amount
	var pos:=actor.global_position
	var air:=not actor.is_on_floor() and not hanging
	beam.visible=visible_torch
	if shoulder:
		var head:=pos+Vector3.UP*(height+.064)
		var dst:=head+Vector3(.385,lerpf(.154,-.071,duck_amount),2.317).rotated(Vector3.UP,yaw)
		var ray:=PhysicsRayQueryParameters3D.create(head,dst,1,[actor.get_rid()])
		var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty():dst=(hit.position as Vector3).move_toward(head,.204)
		camera.global_position=dst
		figure.position=pos
		figure.rotation.y=PI if hanging else yaw+PI
		figure.visible=head.distance_to(dst)>.733
		figure.animate(dt,self,false,false,pitch,duck_amount,air)
		if hanging:
			for side in ["L","R"]:
				place_wrist(side,pos.x)
				figure.turn("Leg"+side,-.449)
				figure.turn("Knee"+side,.692)
		boots.hide()
		hands.hide()
	else:
		camera.position=Vector3(.0,height,.0)
		figure.hide()
		boots.position=pos
		boots.rotation.y=PI if hanging else yaw+PI
		boots.visible=pitch<-.55 and not compressed
		boots.animate(dt,self,false,false,.0,.0,air)
		hands.visible=not hanging
		stride+=dt*(8.1 if moving and not air else 2.2)
		var strength:=1. if moving and not air else .089
		hands.position=Vector3(.253+.012*sin(stride)*strength,-.216+.009*cos(stride)*strength-(.019 if air else .0),-.449)*.39
		hands.rotation=Vector3(.021 if visible_torch else -.13,.32,-.24)
		if lens!=null:lens.set_shader_parameter("powered",1. if visible_torch else .0)
	place_beam()
