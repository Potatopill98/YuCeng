extends RefCounted
## Host-only player-to-player contacts for legacy rounds 1–8.
## The existing Motion capsule remains the only player shape. Clients and
## actors not owned by the Round (rendered figures, ghosts, NPCs) never enter.
## The normal world bit (1) and gameplay rays/triggers are unchanged.

const PEER_LAYER:int = 1 << 19
const SEPARATION_PAD:float = .027
const EXTERNAL_MOVE_EPSILON_SQ:float = .002*.002

# Each tracked object keeps its true instance, not a reused seat number.
var prior_positions:Dictionary={}
var solid_instances:Dictionary={}
var exceptions:Dictionary={}

static func _key(a:int,b:int)->Vector2i:
	return Vector2i(mini(a,b),maxi(a,b))

static func _slot_body(body:Variant)->CharacterBody3D:
	return body as CharacterBody3D if is_instance_valid(body) else null

static func _set_peer_solid(body:CharacterBody3D,on:bool)->void:
	if not body: return
	var layer=body.collision_layer
	var mask=body.collision_mask
	var wanted_layer=(layer|PEER_LAYER) if on else (layer&~PEER_LAYER)
	var wanted_mask=(mask|PEER_LAYER) if on else (mask&~PEER_LAYER)
	if layer!=wanted_layer: body.collision_layer=wanted_layer
	if mask!=wanted_mask: body.collision_mask=wanted_mask
	if on:
		# A teammate is an obstacle, not a lift/conveyor supplying platform
		# velocity. This does not change the collision normals or world floors.
		if body.platform_floor_layers&PEER_LAYER:
			body.platform_floor_layers &= ~PEER_LAYER
		if body.platform_wall_layers&PEER_LAYER:
			body.platform_wall_layers &= ~PEER_LAYER

static func _capsule(body:CharacterBody3D)->CollisionShape3D:
	return body.get("capsule") as CollisionShape3D

static func overlapping(a:CharacterBody3D,b:CharacterBody3D,padding:float=0.)->bool:
	# The legacy Round uses upright capsules with unit scale. Use the live
	# shape and height, not floor-only state.p (which is always y=0).
	var ca=_capsule(a)
	var cb=_capsule(b)
	if not ca or not cb or not ca.shape is CapsuleShape3D or not cb.shape is CapsuleShape3D: return false
	var qa=ca.shape as CapsuleShape3D
	var qb=cb.shape as CapsuleShape3D
	var r=qa.radius+qb.radius+padding
	var delta=ca.global_position-cb.global_position
	var horizontal=delta.x*delta.x+delta.z*delta.z
	if horizontal>r*r: return false
	var half_core=maxf(qa.height*.5-qa.radius,0.)+maxf(qb.height*.5-qb.radius,0.)
	var vertical=maxf(0.,absf(delta.y)-half_core)
	return horizontal+vertical*vertical<r*r

func _add_pair(k:Vector2i,a:CharacterBody3D,b:CharacterBody3D)->void:
	if exceptions.has(k): return
	a.add_collision_exception_with(b)
	b.add_collision_exception_with(a)
	exceptions[k]=[a,b]

func _drop_pair(k:Vector2i)->void:
	if not exceptions.has(k): return
	var pair:Array=exceptions[k]
	var a=_slot_body(pair[0])
	var b=_slot_body(pair[1])
	if a and b:
		a.remove_collision_exception_with(b)
		b.remove_collision_exception_with(a)
	exceptions.erase(k)

func remove_member(id:int,body:CharacterBody3D)->void:
	# Drop its collision bit immediately, not on deferred queue_free.
	_set_peer_solid(body,false)
	prior_positions.erase(id)
	var none:Array[CharacterBody3D]=[]
	body.set("peer_floor_actors",none)
	for k:Vector2i in exceptions.keys():
		if k.x==id or k.y==id: _drop_pair(k)

func prepare(bodies:Dictionary,peers:Dictionary)->void:
	# Only used by Round's real host just before everyone is moved.
	var solid:Dictionary={}
	var arrived:Dictionary={}
	for raw_id in bodies:
		var id=int(raw_id)
		var body=_slot_body(bodies[id])
		if not body: continue
		var on=peers.has(id) and not peers[id].get("down",false)
		_set_peer_solid(body,on)
		if not on: continue
		var iid=body.get_instance_id()
		var previous=prior_positions.get(id)
		if solid_instances.get(id,0)!=iid or previous==null or previous.id!=iid or body.global_position.distance_squared_to(previous.at)>EXTERNAL_MOVE_EPSILON_SQ:
			arrived[id]=true
		solid[id]=iid
	for k:Vector2i in exceptions.keys():
		var pair:Array=exceptions[k]
		var a=_slot_body(pair[0])
		var b=_slot_body(pair[1])
		if not a or not b or solid.get(k.x,0)!=a.get_instance_id() or solid.get(k.y,0)!=b.get_instance_id() or not overlapping(a,b,SEPARATION_PAD):
			_drop_pair(k)
	# Skip ordinary touching or walking contacts. A newly authored placement
	# or rescue can already overlap before physics can produce a legal sweep.
	# Permit that pair to separate in-place without warping/weakening others.
	var ids=solid.keys()
	for i in ids.size():
		for j in range(i+1,ids.size()):
			var id1:int=ids[i]
			var id2:int=ids[j]
			if not (arrived.has(id1) or arrived.has(id2)): continue
			var k=_key(id1,id2)
			if exceptions.has(k): continue
			var a=_slot_body(bodies[k.x])
			var b=_slot_body(bodies[k.y])
			if a and b and overlapping(a,b): _add_pair(k,a,b)
	if solid!=solid_instances:
		var actors:Array[CharacterBody3D]=[]
		for id in solid: actors.append(bodies[id])
		var none:Array[CharacterBody3D]=[]
		for id in bodies:
			var member=_slot_body(bodies[id])
			if member: member.set("peer_floor_actors",actors if solid.has(id) else none)
	solid_instances=solid

func record_motion(bodies:Dictionary)->void:
	# Must precede authored triggers/repositions, so an intentional warp
	# is detected on the next physics tick, not treated as an ordinary move.
	prior_positions.clear()
	for id in bodies:
		var body=_slot_body(bodies[id])
		if body:
			prior_positions[id]={"id":body.get_instance_id(),"at":body.global_position}

func clear(bodies:Dictionary)->void:
	var none:Array[CharacterBody3D]=[]
	for body in bodies.values():
		var member=_slot_body(body)
		if member: member.set("peer_floor_actors",none)
		_set_peer_solid(member,false)
	for k in exceptions.keys(): _drop_pair(k)
	solid_instances.clear()
	prior_positions.clear()
