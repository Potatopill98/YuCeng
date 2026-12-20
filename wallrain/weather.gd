extends RefCounted
## Instanced rain versus a real steel canopy. No particles, camera capture or collision loops.
const Rule=preload("res://wallrain/runoff.gd")
const RAIN=preload("res://wallrain/rain.gdshader")
const INK=preload("res://wallrain/ink.gdshader")
const TREAD=preload("res://wallrain/tread.res")
var water:=ShaderMaterial.new()
var dye:=ShaderMaterial.new()
var own:MultiMesh
var other:MultiMesh
var detail:Array[MultiMeshInstance3D]=[]
var sheets:Array[MultiMeshInstance3D]=[]
var ground:Array[int]=[]
var hidden:=Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*.001),Vector3(0,-1.9,3))
var was_dry:=[true,false,false]
var faint:=false
var rack:MultiMeshInstance3D
var seed_stream:=RandomNumberGenerator.new()
var layer_count:=0

func group(n:int)->MultiMesh:
	var mesh:=MultiMesh.new()
	mesh.mesh=QuadMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_custom_data=true
	mesh.instance_count=n
	return mesh

func showers(s,parent:Node3D,index:int,n:int,extra:bool)->void:
	var mesh:=group(n)
	var bound:AABB
	match index:
		0:bound=AABB(Vector3(-.09,-.52,6.83),Vector3(4.24,4.2,3.193))
		1:bound=AABB(Vector3(-4.02,-.646,-8.87),Vector3(8.19,4.84,9.221))
		_:bound=AABB(Vector3(-4.416,-.66,-27.94),Vector3(8.897,4.712,9.42))
	for i in n:
		var speed:=seed_stream.randf_range(1.404,2.549)
		var span:=seed_stream.randf_range(.086,.269)
		var origin:=Vector3.ZERO
		match index:
			0:origin=Vector3(seed_stream.randf_range(.025,3.873),3.386,seed_stream.randf_range(7.058,9.536))
			1:origin=Vector3(seed_stream.randf_range(-3.816,3.792),3.87,seed_stream.randf_range(-8.458,-.21))
			_:
				var seam:float=[.782,1.719,2.318][i%3]
				origin=Vector3(4.105,seam+seed_stream.randf_range(-.166,.191),seed_stream.randf_range(-27.328,-19.288))
				speed*=.464
				span*=2.18
		mesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,origin))
		mesh.set_instance_custom_data(i,Color(seed_stream.randf(),speed,span,float(index)))
	var view:MultiMeshInstance3D=s.batch(parent,mesh,water)
	view.custom_aabb=bound
	if extra:detail.append(view)
	sheets.append(view)
	layer_count+=n

func build(s,parent:Node3D,_field:ImageTexture)->void:
	water.shader=RAIN
	dye.shader=INK
	dye.set_shader_parameter("tread",TREAD)
	seed_stream.seed=139074
	for i in 3:
		showers(s,parent,i,[382,944,1024][i],false)
		showers(s,parent,i,[210,480,560][i],true)
	own=group(Rule.TREAD_LIMIT)
	other=group(Rule.PHANTOM_LIMIT)
	ground.resize(Rule.TREAD_LIMIT)
	ground.fill(-1)
	for i in Rule.TREAD_LIMIT:own.set_instance_transform(i,hidden)
	other.visible_instance_count=0
	s.batch(parent,own,dye)
	rack=s.batch(parent,other,dye)
	rack.custom_aabb=AABB(Vector3(-1.45,-.177,-33.58),Vector3(2.921,2.992,14.134))

func quality(low:bool)->void:
	if low==faint:return
	faint=low
	for m in detail:m.visible=not low

func place(mesh:MultiMesh,i:int,p:Vector3,turn:float,wet:bool,ss:int,clock:float,wall:=false,alien:=false)->void:
	var dimensions:=Vector3(.291,.472,1.) if not wall else Vector3(.275,.389,1.)
	var tilt:=0. if wall else -PI*.5
	var angle:=turn+(-.105 if ss%2 else .105)
	var frame:=Basis(Vector3.UP,angle)*Basis(Vector3.RIGHT,tilt) if not wall else Basis(Vector3.BACK,angle)
	mesh.set_instance_transform(i,Transform3D(frame.scaled_local(dimensions),p))
	mesh.set_instance_custom_data(i,Color(float(ss%2),float(wet),clock,float(alien)))

func sync(r:Rule)->void:
	water.set_shader_parameter("clock",r.clock)
	water.set_shader_parameter("cover",r.shade_x())
	water.set_shader_parameter("hinge",Vector2(sin(r.angle()),cos(r.angle())))
	dye.set_shader_parameter("clock",r.clock)
	for lane in 3:
		var dry:bool=r.level[lane]==1.
		if was_dry[lane] and not dry:
			for i in Rule.TREAD_LIMIT:
				if ground[i]==lane:
					own.set_instance_transform(i,hidden)
					ground[i]=-1
		was_dry[lane]=dry
	rack.visible=r.level[2]>=1.
	if r.own_mark:
		var p:=r.own_at
		var lane:=-1
		if p.z<0. and p.z> -8.6:lane=0 if p.x<0. else 1
		elif p.z< -19. and p.z> -27.6:lane=2
		ground[r.print_index]=lane
		place(own,r.print_index,p,r.own_turn,r.own_wet,r.solo_steps-1,r.clock)
	if r.phantom_moving:
		var i:=r.active_heel
		place(other,i,r.boot(i),0.,false,i,r.clock,r.highprint(i),true)
		other.visible_instance_count=r.steps
