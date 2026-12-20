extends RefCounted
## Single source for slide, exposed floor plan and walkable emulsion, near row first.
## A dot is developer: the room forms wherever light has reached the emulsion.
const NEGATIVES:=[
	["#..#####", "#..#####", "#..#####", "########", "########"],
	["#####..#", "#####..#", "#......#", "#......#", "#..#####"]
]
const TILE:=1.5
const TABLE:=Vector3(0,0,3.80)
const TRAY:=Vector3(-.88,0,-15.52)
const FRAME_Z:=-16.45
const MARK_Z:=-19.68
const PAUSE:=.56
const DURATION:=1.24
const WET:=3.05
var plate:=0
var slide:=0.0
var engaged:=false
var automatic:=false
var still:=0.0
var elapsed:=0.0
var developing:=false
var exposures:=0
var ready:=false
var soak:=0.0
var rail:=0.0
var moved:=0.0
var latched:=false
var door:=0.0
var receipt:=0.0
var finished:=false

func grab()->void:
	if developing:return
	if engaged:
		automatic=true
		return
	engaged=true
	automatic=false
	still=0.0
	slide=float(plate)

func cancel()->void:
	if not engaged:return
	engaged=false
	automatic=false
	still=0.0
	slide=float(plate)

func register(direction:float,dt:float,safe:bool)->void:
	if developing:
		# Topology only changes upstream of a guarded control station.
		# Abort safely if a future spectator / launch mode displaces the operator.
		if not safe:
			elapsed=0
			developing=false
			slide=float(plate)
			return
		elapsed=minf(DURATION,elapsed+dt)
		if elapsed>=DURATION:
			plate=1-plate
			exposures+=1
			developing=false
			elapsed=0.0
			still=0.0
		return
	if not engaged:return
	if not safe:
		cancel()
		return
	var target:=float(1-plate)
	if absf(direction)>.03:automatic=false
	if automatic:slide=move_toward(slide,target,1.24*dt)
	elif absf(direction)>.03:slide=clampf(slide+direction*dt*.97,0.0,1.0)
	elif absf(slide-target)<.145:slide=move_toward(slide,target,dt*1.53)
	if slide==target and absf(direction)<.03:
		still+=dt
	else:still=0.0
	if still>=PAUSE:
		developing=true
		engaged=false
		automatic=false
		elapsed=0.0

func immerse()->bool:
	if ready or plate!=1 or engaged or developing:return false
	ready=true
	return true

func advance(pos:Vector3,dt:float,grounded:=true)->void:
	if not ready or finished:return
	soak=minf(WET,soak+dt)
	# The sheet finishes *before* the gate can clear a standing worker.
	# A split rail moves laterally, never lifting a jumping player's feet.
	if soak>=WET:rail=move_toward(rail,1.0,.94*dt)
	if soak>=WET and not latched:
		# Seen from the camera at the back of the shop. Retreat undoes the pose.
		moved=smoothstep(0.0,FRAME_Z-MARK_Z,FRAME_Z-pos.z)
		if pos.z<=MARK_Z:latched=true
	if latched and (pos.z< -22.43 or receipt>0.):receipt=move_toward(receipt,1.,1.79*dt)
	if latched and pos.x<-.45 and pos.z< -23.15:door=move_toward(door,1.0,.85*dt)
	if grounded and door==1.0 and pos.x< -7.43 and pos.z< -27.41 and pos.z> -31.18 and absf(pos.y)<.08:finished=true

func chair_x()->float:
	return lerpf(1.47,4.57,moved)

func backdrop_x()->float:
	return lerpf(1.5,4.5,moved)

func image()->Image:
	var mask:=Image.create(16,5,false,Image.FORMAT_L8)
	for p in 2:
		for row in 5:
			for x in 8:
				mask.set_pixel(8*p+x,4-row,Color.WHITE if NEGATIVES[p][row][x]=="." else Color.BLACK)
	return mask
