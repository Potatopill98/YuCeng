extends Node3D
## 03 acoustic mechanics only. Follow the already moved solid, never request or time gameplay.
const HISS_PATH := "res://airwell/audio/terminal_hiss.tres"
const MOTOR_PATH := "res://airwell/audio/terminal_hoist.tres"
const STOP_PATH := "res://airwell/audio/terminal_seat.tres"
const PREPARE_RADIUS := 16.0
const RELIEF_FRESH_END := .18
const DRIVE_START := .14
const DRIVE_LATEST_START := .87
var relief:AudioStreamPlayer3D
var hoist:AudioStreamPlayer3D
var seat:AudioStreamPlayer3D
var vent_at := Vector3.ZERO
var primed:=false
var enabled:=false
var paused:=false
var heard_release:=false
var moving_observed:=false
var motor_started:=false
var settled:=false
var furthest_aperture:=0.0
# Local counters are useful for assertions, not game progression or synchronization.
var events:Array[int]=[0,0,0]

func set_vent_at(point:Vector3)->void:
	vent_at=point

func _source(caption:String, asset:String, offset:Vector3, range_m:float, gain:float)->AudioStreamPlayer3D:
	var stream:=load(asset) as AudioStreamWAV
	if stream==null:return null
	var node:=AudioStreamPlayer3D.new()
	node.name=caption
	node.stream=stream
	node.position=offset
	node.unit_size=3.1
	node.max_distance=range_m
	node.volume_db=gain
	add_child(node)
	node.stream_paused=paused
	return node

func _prime(at:Vector3)->void:
	if primed:return
	primed=true
	if DisplayServer.get_name()=="headless":return
	relief=_source("Terminal03Exhaust",HISS_PATH,vent_at,11.8,-12.0)
	hoist=_source("Terminal03Hoist",MOTOR_PATH,at,13.0,-21.0)
	seat=_source("Terminal03Stop",STOP_PATH,at,14.0,-12.5)

func pause_streams(on:bool)->void:
	paused=on
	for p in [relief,hoist,seat]:
		if is_instance_valid(p):p.stream_paused=on

func observe(released:bool, aperture:float, at_top:bool, actuator:Vector3, eye:Vector3)->void:
	if paused or settled or not is_finite(aperture) or not actuator.is_finite() or not eye.is_finite():return
	var near:=to_global(actuator).distance_to(eye)<PREPARE_RADIUS
	# Preload a few kilobytes only as the local player approaches 03; no new first-draw assets.
	if near:_prime(actuator)
	if not released:return
	var first:=not enabled
	enabled=true
	if at_top:
		settled=true
		if is_instance_valid(hoist) and motor_started:hoist.stop()
		# If this receiver first sees a settled gate, or jumps straight from early hiss to
		# top, do not retrospectively manufacture an unheard machinery sequence.
		if moving_observed and near:
			events[2]+=1
			if is_instance_valid(seat):
				seat.position=actuator+Vector3(0,.39,.08)
				seat.play()
		return
	furthest_aperture=maxf(furthest_aperture,clampf(aperture,0.0,1.0))
	if first and furthest_aperture<=RELIEF_FRESH_END and near:
		events[0]+=1
		heard_release=true
		if is_instance_valid(relief):relief.play()
	var spends_time_winding:=furthest_aperture>=DRIVE_START and furthest_aperture<DRIVE_LATEST_START
	# A single late sample must not fire both button-relief and a motor attack together.
	if first and heard_release:return
	if spends_time_winding:moving_observed=true
	if spends_time_winding and near and not motor_started:
		motor_started=true
		events[1]+=1
		if is_instance_valid(hoist):
			hoist.position=actuator
			hoist.play()
	if is_instance_valid(hoist) and motor_started:
		hoist.position=actuator
		hoist.volume_db=lerpf(-21.0,-16.0,smoothstep(.14,.59,furthest_aperture))-5.0*smoothstep(.83,1.0,furthest_aperture)
