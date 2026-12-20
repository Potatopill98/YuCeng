extends RefCounted

static func faces(eye:Vector3,forward:Vector3,target:Vector3,threshold:=.36)->bool:
	return forward.dot(eye.direction_to(target))>threshold

static func reachable(body:CharacterBody3D,yaw:float,pitch:float,target:Vector3,reach:float)->bool:
	var eye:=body.global_position+Vector3.UP*(1.55-.47*float(body.get("gait").crouch))
	var forward:=Vector3.FORWARD.rotated(Vector3.RIGHT,pitch).rotated(Vector3.UP,yaw)
	if eye.distance_to(target)>reach or not faces(eye,forward,target):return false
	var query:=PhysicsRayQueryParameters3D.create(eye,target,1,[body.get_rid()])
	var hit:=body.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.position.distance_to(target)<.32
