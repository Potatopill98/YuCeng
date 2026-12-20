extends Node3D
## After 02: steady floor guidance, dimmed intake lamps, one brief figure behind a real grille.
const Worker:=preload("res://office/worker.gd")
const BROKEN_MARROW:=Color("#35494b")
const STOCK:=Color("#474d43")
var internal:OmniLight3D
var echo
var started:=false
var moment:=0.0
var lamps:Array[OmniLight3D]=[]
var defaults:Array[float]=[]
var cabinet:MeshInstance3D

func build(room,circuit:Array[OmniLight3D])->void:
	lamps=circuit
	for source in lamps:defaults.push_back(source.light_energy)
	var x:=4.512
	var center:=-19.10
	# Player-facing service grille; maintenance strip sits outside the walkable deck.
	room.box(Vector3(5.58,-.183,center),Vector3(2.31,.36,5.70),STOCK).material_override=room.dressing.finish(1)
	room.box(Vector3(6.73,1.21,center),Vector3(.15,2.42,5.55),BROKEN_MARROW).material_override=room.dressing.finish(2)
	for edge in [-2.76,2.76]:
		room.box(Vector3(5.59,1.21,center+edge),Vector3(2.27,2.42,.17),BROKEN_MARROW)
	for y in [.09,2.38]:
		room.box(Vector3(x,y,center),Vector3(.145,.16,5.66),STOCK)
	var shaft := BoxMesh.new()
	shaft.size=Vector3(.12,2.34,.087)
	var grate := MultiMesh.new()
	grate.transform_format=MultiMesh.TRANSFORM_3D
	grate.mesh=shaft
	grate.instance_count=15
	var bar:=0
	for j in 17:
		if j==10 or j==11:continue
		grate.set_instance_transform(bar,Transform3D(Basis.IDENTITY,Vector3(x,1.23,center-2.72+.337*j)))
		bar+=1
	var frame:=StaticBody3D.new()
	frame.position=Vector3(x,1.16,-19.35)
	var bound:=BoxShape3D.new()
	bound.size=Vector3(.14,2.32,4.99)
	var collider:=CollisionShape3D.new()
	collider.shape=bound
	frame.add_child(collider)
	add_child(frame)
	var batched := MultiMeshInstance3D.new()
	batched.multimesh=grate
	batched.material_override=room.material(STOCK,false)
	batched.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batched)
	room.box(Vector3(x-.032,.45,center),Vector3(.09,.078,5.56),BROKEN_MARROW)
	# Lintel split at the viewing aperture; not a second doorway.
	room.box(Vector3(x-.032,1.80,-20.37),Vector3(.09,.078,3.15),BROKEN_MARROW)
	room.box(Vector3(x-.032,1.80,-17.04),Vector3(.09,.078,1.48),BROKEN_MARROW)
	room.box(Vector3(5.58,2.59,center),Vector3(2.31,.36,5.70),BROKEN_MARROW)
	cabinet=room.box(Vector3(5.627,1.12,-21.29),Vector3(1.70,2.24,1.02),STOCK)
	cabinet.material_override=room.dressing.finish(4)
	internal=room.light(Vector3(6.39,2.06,-18.81),Color("#e2ab73"),.0,4.6)
	bake_footlights(room,Vector3(.18,.034,.42),.025,Color("#667d79"),false)
	bake_footlights(room,Vector3(.112,.03,.30),.062,Color("#bed2a4"),true)
	echo=Worker.new()
	add_child(echo)
	echo.position=Vector3(5.235,0,-16.483)
	echo.rotation.y=PI
	echo.construct(room.uniforms,0)
	echo.number.hide()
	echo.demo=1
	echo.hide()

func bake_footlights(room,size:Vector3,y:float,tint:Color,lit:bool)->void:
	var quad:=BoxMesh.new()
	quad.size=size
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=quad
	mm.instance_count=6
	var i:=0
	for z in [-14.32,-17.38,-20.20]:
		for x in [-1.39,1.39]:
			mm.set_instance_transform(i,Transform3D(Basis.IDENTITY,Vector3(x,y,z)))
			i+=1
	var batch:=MultiMeshInstance3D.new()
	batch.multimesh=mm
	batch.material_override=room.material(tint,lit)
	batch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(batch)

func begin()->void:
	if started:return
	started=true
	moment=0.0

func spin_down(dt:float,worker_uniform)->void:
	if not started or moment>=4.4:return
	moment=minf(moment+dt,4.4)
	for i in lamps.size():
		var cutoff:=smoothstep(.18+i*.06,1.13+i*.08,moment)
		var remaining:float=[.29,.28,.25,.23,.32,.46,.89][i]
		lamps[i].light_energy=lerpf(defaults[i],defaults[i]*remaining,cutoff)
	var lit:=smoothstep(.35,1.09,moment)*(1.0-smoothstep(2.73,3.65,moment))
	internal.light_energy=lit*.94
	var move_step:=smoothstep(.75,3.14,moment)
	echo.position.z=lerpf(-16.483,-21.36,move_step)
	echo.visible=moment>.79 and moment<3.15
	if echo.visible:
		echo.animate(dt,worker_uniform,false,false,0.0,0.0,false)