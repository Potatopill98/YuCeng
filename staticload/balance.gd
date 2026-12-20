extends RefCounted
## A single endless rope couples the two cars. The latches, not timers, decide when
## a supported load can move. Positive travel is A going down / B going up.
enum Phase { FEED, HAUL, LOAD, BOARD, OFFLOAD, RIDE, LAND, ZERO, WEIGH, WARN, RUNAWAY, CAUGHT, RESET, SAFE }
enum Gate { FRONT_B, BACK_B, BACK_A, SIDE_A }
const DROP := 3.6
const START := 7.55
const DOG := 3.42
const PARK := -7.30
const CART_KG := 240.0
const MAN_KG := 68.0
const A := -3.0
const B := 3.0
var phase := Phase.FEED
var clock := 0.0
var stroke := 0.0
var rate := 0.0
var cart := START
var tow := false
var latched := false
var gates: Array[float] = [0.0,0.0,0.0,0.0]
var load_a := 0.0
var load_b := 0.0
var emergency := false
var released := false
var exit_slide := 0.0

func set_phase(next: Phase) -> void:
	if phase == next: return
	phase = next
	clock = 0.0
	tow = false

func a_y() -> float:
	return -stroke

func b_y() -> float:
	return stroke-DROP

func cart_y() -> float:
	if phase < Phase.LOAD: return 0.0
	if phase == Phase.LOAD: return a_y()
	return -DROP

func push(speed: float,dt: float) -> void:
	if phase!=Phase.FEED or not tow:return
	cart=clampf(cart-speed*dt,DOG,START)
	if cart<=DOG: set_phase(Phase.HAUL)

func discharge() -> bool:
	if phase!=Phase.BOARD or gates[Gate.FRONT_B]<1.0:return false
	set_phase(Phase.OFFLOAD)
	return true

func mark_clear() -> void:
	if phase==Phase.LAND and gates[Gate.BACK_B]>=1.0:set_phase(Phase.ZERO)

func witness() -> void:
	if phase==Phase.ZERO and clock>.35:set_phase(Phase.WEIGH)

func brake() -> bool:
	if phase==Phase.WEIGH or phase==Phase.WARN:
		latched=true
		if phase==Phase.WARN:set_phase(Phase.SAFE)
		return true
	if phase==Phase.CAUGHT:
		latched=true
		set_phase(Phase.RESET)
		return true
	return false

func step_unbraked()->void:
	if phase==Phase.WARN and not latched:
		emergency=true
		set_phase(Phase.RUNAWAY)

func approach_exit()->void:
	if phase==Phase.SAFE and latched and gates[Gate.SIDE_A]>=1.0:released=true

func _travel(dt:float, target:float, speed:float) -> bool:
	# Force-derived acceleration with a governor and physical end stops.
	var direction:=signf(target-stroke)
	var bias:=(load_a-load_b)*direction
	var effort:=clampf(absf(bias)*.022,.72,3.8)
	var remaining:=absf(target-stroke)
	var limit:=minf(speed,sqrt(2.0*effort*remaining))
	# If a passenger jumps, an unloaded shaft can coast but not gain energy.
	rate=move_toward(rate,direction*limit if bias>0.0 else 0.0,dt*effort)
	stroke=move_toward(stroke,target,dt*absf(rate))
	if is_equal_approx(stroke,target):
		stroke=target
		rate=0.0
		return true
	return false

func _open(index:int) -> bool:
	match index:
		Gate.FRONT_B: return phase==Phase.BOARD
		Gate.BACK_B: return phase==Phase.LAND
		Gate.BACK_A: return phase==Phase.WARN or phase==Phase.SAFE
		Gate.SIDE_A: return phase==Phase.SAFE
	return false

func update(dt:float,rider_b:bool,rider_a:bool)->void:
	clock+=dt
	if released:exit_slide=move_toward(exit_slide,1.0,dt*1.46)
	for i in Gate.size():
		gates[i]=move_toward(gates[i],1.0 if _open(i) else 0.0,dt*1.95)
	# 68 kg is the reading under test, not an assertion about a person's identity.
	load_a=MAN_KG if rider_a else 0.0
	load_b=MAN_KG if rider_b else 0.0
	if phase>=Phase.HAUL and phase<=Phase.OFFLOAD:
		load_a+=CART_KG*(1.0-smoothstep(1.55,3.18,absf(cart)))
	if phase>=Phase.WEIGH and phase<=Phase.SAFE:
		if phase==Phase.RUNAWAY or phase==Phase.CAUGHT:
			load_b=MAN_KG*3.0
		else:
			load_a+=MAN_KG*smoothstep(.58,1.08,clock) if phase==Phase.WEIGH else MAN_KG
	match phase:
		Phase.HAUL:
			cart=move_toward(cart,0.0,dt*1.85)
			if cart==0.0:set_phase(Phase.LOAD)
		Phase.LOAD:
			if _travel(dt,DROP,1.57):set_phase(Phase.BOARD)
		Phase.OFFLOAD:
			if gates[Gate.FRONT_B]<=0.0:
				cart=move_toward(cart,PARK,dt*2.37)
				if cart==PARK:set_phase(Phase.RIDE)
		Phase.RIDE:
			if _travel(dt,0.0,1.46):set_phase(Phase.LAND)
		Phase.WEIGH:
			if clock>1.14 and _travel(dt,DROP,1.46):
				set_phase(Phase.SAFE if latched else Phase.WARN)
		Phase.RUNAWAY:
			if gates[Gate.BACK_A]<=0.0 and _travel(dt,DROP-1.86,2.66): set_phase(Phase.CAUGHT)
		Phase.RESET:
			if _travel(dt,DROP,1.32): set_phase(Phase.SAFE)
