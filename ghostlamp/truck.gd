extends "res://wallrain/shell.gd"
## Optical collision layer 4 belongs only to the rolling scenery. Targets or
## crew cannot be misread as shutters. Three probes span each of the two cells.
const Focus=preload("res://ghostlamp/focus.gd")
const CLOTH:=Color("#824131")
const GOLD:=Color("#dea86b")
const VELVET:=Color("#9a2635")
const LEATHER:=Color("#74332c")
const BOARD:=Color("#925a38")
const EDGE:=Color("#f2d199")
const LINEN:=Color("#d0b783")
const LACQUER:=Color("#326064")
const TYPE:=Color("#eeeece")
const CREAM:=Color("#ffd98a")
const DARK:=Color("#28201e")
const FX:=Vector3(HALF,.0,.0)
const FZ:=Vector3(.0,.0,HALF)
const WIDTH:=2.85
var slide_body:AnimatableBody3D
var casting:Node3D
var query:=PhysicsRayQueryParameters3D.new()
var rays:=0
var last_test:=Vector2(-95.,-95.)
var last_value:=0
var sheets:Array[Rect2]=[]

func _flat(x0:float,x1:float,y0:float,y1:float,colour:Color)->void:
	var middle:=Vector3((x0+x1)*.5,(y0+y1)*.5,.0)
	var size:=Vector3(x1-x0,y1-y0,2.*Focus.SKIN)
	block(slide_body,middle,size,colour,.312)
	sheets.append(Rect2(x0,y0,x1-x0,y1-y0))

func track()->void:
	slide_body=motor(site,Vector3.BACK*Focus.STEP_Z)
	slide_body.collision_layer=5
	slide_body.collision_mask=0
	query.collision_mask=4
	# A single cut-out house front. The two apertures lie between real boxes.
	var a:=Focus.EARS.x
	var b:=Focus.EARS.y
	var half:=Focus.HALF_HOLE
	var foot:=Focus.SILL
	var cap:=Focus.OVER
	_flat(-WIDTH,a-half,foot,cap,CLOTH)
	_flat(a+half,b-half,foot,cap,CLOTH)
	_flat(b+half,WIDTH,foot,cap,CLOTH)
	_flat(-WIDTH,WIDTH,cap,2.81,CLOTH)
	_flat(-2.437,-1.68,2.81,3.46,CLOTH)
	_flat(-.974,1.815,2.81,3.075,CLOTH)
	casting=part(site,Vector3(.0,Focus.LAMP_Y,Focus.LAMP_Z))

func position_track(r:Focus)->void:
	if not is_equal_approx(slide_body.position.z,r.z):slide_body.position.z=r.z
	if not is_equal_approx(casting.position.x,r.lx):casting.position.x=r.lx

func sample(force:=false)->int:
	var from:=casting.global_position
	var geometry:=Vector2(from.x,slide_body.global_position.z)
	if not force and last_test==geometry:return last_value
	var space:=site.get_world_3d().direct_space_state
	var bits:=0
	for side in 2:
		var open:=true
		for edge in range(-1,2):
			query.from=from
			query.to=Focus.target(side,edge)
			rays+=1
			if not space.intersect_ray(query).is_empty():open=false
		if open:bits|=1<<side
	last_test=geometry
	last_value=bits
	return bits
