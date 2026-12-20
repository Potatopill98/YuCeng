extends RefCounted
## Keep the action ray and the torch on the real eye. Only move the observer.
var enabled:=false
var observer:Camera3D
var body
var reach:=1.
var last:=Vector3.INF

func follow(actor:Node3D,cam:Camera3D,head:Vector3,yaw:float,pitch:float,dt:float,swimming:=false)->bool:
	var right:=Vector3.RIGHT.rotated(Vector3.UP,yaw)
	var back:=Vector3.BACK.rotated(Vector3.UP,yaw)
	var distance:=2.56 if swimming else 2.40
	var arm:=right*.40+back*distance+Vector3.UP*(.22-clampf(pitch,-1.1,1.1)*.76)
	var excluded:Array[RID]=[]
	if actor is CollisionObject3D:excluded.append(actor.get_rid())
	var query:=PhysicsRayQueryParameters3D.create(head,head+arm,1,excluded)
	var space:=cam.get_world_3d().direct_space_state
	var allowed:=1.
	for offset:Vector3 in [Vector3.ZERO,right*.105,-right*.105,Vector3.UP*.09]:
		query.to=head+arm+offset
		var hit:=space.intersect_ray(query)
		if not hit.is_empty():
			allowed=minf(allowed,maxf(0.,(head.distance_to(hit.position)-.18)/arm.length()))
	if not last.is_finite() or last.distance_squared_to(head)>1.44:reach=allowed
	last=head
	reach=minf(allowed,lerpf(reach,allowed,1.-exp(-10.5*dt)))
	var show_body:=reach*arm.length()>.66
	cam.global_position=head+arm*reach if show_body else head
	cam.global_rotation=Vector3(clampf(pitch-(.127 if swimming and show_body else .0),-1.45,1.45),yaw,0)
	return show_body

func restore(g)->void:
	if is_instance_valid(observer) and observer.current:g.cam.current=true
	if is_instance_valid(body):body.hide()
	last=Vector3.INF

func leave(g)->void:
	restore(g)
	if is_instance_valid(observer):observer.queue_free()
	if is_instance_valid(body):body.queue_free()
	observer=null
	body=null
	enabled=false

func present(g,st:Dictionary,dt:float)->void:
	if not enabled or st.down or g.note or g.panel>=0 or g.reading>=0:
		restore(g)
		return
	if not is_instance_valid(observer):
		observer=Camera3D.new()
		g.add_child(observer)
		body=g.make_figure(st.slot)
		body.number.hide()
		body.self_view=true
	observer.current=true
	observer.fov=g.cam.fov
	observer.far=g.cam.far
	observer.environment=g.cam.environment
	var pos:Vector3=g.current+Vector3.UP*g.foot_height
	var actor:Node3D=g.game.bodies.get(g.game.me)
	if not is_instance_valid(actor):actor=g
	var visible:=follow(actor,observer,pos+Vector3.UP*(1.72-.47*st.crouch),g.game.local_yaw,g.pitch,dt)
	body.visible=visible
	body.position=pos
	body.rotation.y=g.game.local_yaw+PI
	if visible:
		g.kit.hide_kit()
		body.held_lit=g.game.local_lit
		body.animate(dt,g.level,false,st.fast,g.pitch,st.crouch,st.air)
	else:
		observer.global_transform=g.cam.global_transform
