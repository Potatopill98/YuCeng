extends Node3D
const R=preload("res://staticload/balance.gd")
const FILES:=[
	preload("res://staticload/audio/well.res"),preload("res://staticload/audio/rollers.res"),
	preload("res://staticload/audio/chain.res"),preload("res://staticload/audio/shoes.res"),
	preload("res://staticload/audio/pawl.res"),preload("res://staticload/audio/catch.res")
]
var voices:Array[AudioStreamPlayer3D]=[]
var hits:=[0,0,0,0,0,0]
var paused:=false
var bed:=0.0
var roll:=0.0
var chain:=0.0
var last_phase:=-1
var last_cart:=R.START
var last_brake:=false
var opened:=false

func _ready()->void:
	if DisplayServer.get_name()=="headless":return
	for i in FILES.size():
		var voice:=AudioStreamPlayer3D.new()
		add_child(voice)
		voice.stream=FILES[i]
		voice.unit_size=4.2 if i!=0 else 7.5
		voice.max_distance=24.0
		voice.volume_db=-46 if i<3 else -10
		voices.append(voice)
	voices[0].position=Vector3(.4,3.12,-1.15)
	voices[0].play()
	voices[2].position=Vector3(-.50,2.4,-.18)

func hold(value:bool)->void:
	if paused==value:return
	paused=value
	for v in voices:v.stream_paused=value

func shutdown()->void:
	# Stopping is different from pausing: a suspended mixer must release its
	# references before changing scene or exiting the independent preview.
	for v in voices:
		if not is_instance_valid(v):continue
		v.stream_paused=false
		v.stop()

func strike(i:int,at:Vector3)->void:
	hits[i]+=1
	if voices.is_empty():return
	voices[i].position=at
	voices[i].play()

func _loop(v:AudioStreamPlayer3D,amount:float)->void:
	if amount>.015 and not v.playing:v.play()
	if amount<=.015 and v.playing:v.stop()
	v.volume_db=linear_to_db(maxf(.0001,amount*.31))
	v.pitch_scale=.79+.31*amount

func follow(r:R,dt:float)->void:
	if r.phase!=last_phase:
		last_phase=r.phase
		match r.phase:
			R.Phase.WEIGH: strike(3,Vector3(-3,-.17,-1))
			R.Phase.BOARD,R.Phase.LAND,R.Phase.CAUGHT,R.Phase.WARN,R.Phase.SAFE:
				var pt:=Vector3(3,r.b_y(),.4) if r.phase in [R.Phase.BOARD,R.Phase.LAND] else Vector3(-3,r.a_y(),.4)
				strike(5,pt)
			R.Phase.HAUL: strike(4,Vector3(-3,.41,3.43))
			R.Phase.OFFLOAD: strike(4,Vector3(1.35,1.2,0))
	if r.latched and not last_brake:strike(4,Vector3(-1.47,-2.26,-3.35) if not r.emergency else Vector3(-1.51,-.91,1.31))
	last_brake=r.latched
	if r.released and not opened:
		opened=true
		strike(4,Vector3(-11.0,-1.7,0))
	roll=move_toward(roll,minf(1.0,absf(last_cart-r.cart)/(dt*1.71)),dt*10.0)
	last_cart=r.cart
	chain=move_toward(chain,minf(1.0,absf(r.rate)/1.46),dt*9.0)
	bed=move_toward(bed,.22 if r.phase>=R.Phase.WEIGH else 1.0,dt*.94)
	if voices.is_empty():return
	voices[0].volume_db=linear_to_db(maxf(.0001,bed*.117))
	voices[1].position=Vector3(-3,r.cart_y()+.19,r.cart)
	_loop(voices[1],roll)
	_loop(voices[2],chain)
