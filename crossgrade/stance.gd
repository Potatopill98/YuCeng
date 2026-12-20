extends "res://player/uniform.gd"
## Keep the project worker animation in its own Y-up coordinate frame.
## The frame turns with the actual capsule, not with the stair meshes.
func align(dt:float,actor:CharacterBody3D,cam:Camera3D,yaw:float,pitch:float,walking:bool,step:Vector3,duck:=.0)->void:
	basis=actor.basis
	var drop:=preload("res://office/motion.gd").DROP*duck
	var location:=basis.transposed()*actor.position
	var tangent:=basis.transposed()*step
	var airborne:=not actor.is_on_floor()
	var forward:=Vector3(.36,.201,2.25).rotated(Vector3.UP,yaw)
	beam.visible=visible_torch
	if shoulder:
		var head:=actor.position+actor.up_direction*(1.698-drop)
		var destination:=head+basis*forward
		var ray:=PhysicsRayQueryParameters3D.create(head,destination,1,[actor.get_rid()])
		var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
		if not hit.is_empty():destination=(hit.position as Vector3).move_toward(head,.221)
		cam.global_position=destination
		figure.position=location
		figure.last_pos=location-tangent
		figure.rotation.y=yaw+PI
		figure.visible=head.distance_to(destination)>.695
		figure.animate(dt,self,false,false,pitch,duck,airborne)
		boots.hide()
		hands.hide()
	else:
		cam.position=Vector3(.0,1.57-drop,.0)
		figure.hide()
		boots.position=location
		boots.last_pos=location-tangent
		boots.rotation.y=yaw+PI
		boots.visible=pitch<-.55 and duck==.0
		boots.animate(dt,self,false,false,.0,.0,airborne)
		hands.show()
		stride+=dt*(8.51 if walking and not airborne else 1.95)
		var m:=1. if walking and not airborne else .112
		hands.position=Vector3(.251+.014*sin(stride)*m,-.214+.009*cos(stride)*m-(.023 if airborne else .0),-.449)*.39
		hands.rotation=Vector3(.02 if visible_torch else -.13,.32,-.24)
		if lens!=null:lens.set_shader_parameter("powered",1. if visible_torch else .0)
	place_beam()

func sound(cue:String,at:Variant,gain:float)->AudioStreamPlayer3D:
	return super.sound(cue,basis*at if at is Vector3 else at,gain)
