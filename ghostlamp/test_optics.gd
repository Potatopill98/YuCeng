extends SceneTree
## Samples actual engine geometry, including non-detent positions. Expected
## openings come from ray-plane intersection, not the game's cached mask.
const R:=preload("res://ghostlamp/focus.gd")
const T:=preload("res://ghostlamp/truck.gd")
var errs:=0
var samples:=0
var f:=R.new()
var hall:=T.new()

func _initialize()->void:call_deferred("bench")

func predicted(x:float,z:float)->int:
	var m:=0
	for s in 2:
		var ok:=true
		for edge in range(-1,2):
			var end:=R.target(s,edge)
			for face in [-R.SKIN,R.SKIN]:
				var distance:float=(R.LAMP_Z-z-face)/(R.LAMP_Z-end.z)
				var hit:=lerpf(x,end.x,distance)
				var h:=lerpf(R.LAMP_Y,end.y,distance)
				if not (h>R.SILL and h<R.OVER and minf(absf(hit-R.EARS.x),absf(hit-R.EARS.y))<R.HALF_HOLE):ok=false
		if ok:m|=1<<s
	return m

func bench()->void:
	root.add_child(hall.site)
	hall.track()
	await physics_frame
	await physics_frame
	var count:=0
	var rows:=[]
	var matrix:=[]
	for iz in range(-1,2):
		var row:=[]
		for ix in range(-2,3):
			var lamp:=R.STEP_X*ix
			var wagon:=R.STEP_Z*iz
			matrix.append(Vector2(lamp,wagon))
			row.append(predicted(lamp,wagon))
			if row.back()==3:count+=1
		rows.append(row)
	print("predicted detents: ",rows," valid=",count)
	if count!=1:errs+=1
	if hall.sample()!=1:
		print("FAIL starting plate")
		errs+=1
	for k in 167:
		matrix.append(Vector2(sin(6.157*k)*R.STEP_X*2.,cos(.07912*k)*R.STEP_Z))
	for point:Vector2 in matrix:
		f.lx=point.x
		f.z=point.y
		hall.position_track(f)
		await physics_frame
		var fresh:=hall.sample()
		var total:=hall.rays
		var cached:=hall.sample()
		var expect:=predicted(f.lx,f.z)
		if cached!=fresh or expect!=fresh or hall.rays!=total:
			print("FAIL ",point," expected ",expect," collision ",fresh)
			errs+=1
		samples+=1
	var at:=hall.rays
	for i in 400:hall.sample()
	if at!=hall.rays:errs+=1
	print("GHOSTLAMP_OPTICS ",samples," positions, ",hall.rays," rays, 400 identical cache samples, ",errs," failures")
	quit(0 if errs==0 else 1)
