extends Node3D
## Local chase orchestration. Distance along the existing route and the
## authoritative lock timestamp also drive the breaker lamps. No local gates.
const Audio:=preload("res://audio/threshold.gd")
const Rules:=preload("res://runout/service.gd")
var parts:Array[AudioStreamPlayer]=[]
var warnings:Array[MeshInstance3D]=[]
var tripped:=false
var open_time:=-1.
var epoch:=-1.
var arm:Node3D
var contact:AudioStreamPlayer3D
var dark:=StandardMaterial3D.new()
var clearance:=StandardMaterial3D.new()
var stop:=StandardMaterial3D.new()

func _lamp(mat:StandardMaterial3D,tint:Color,power:float)->void:
	mat.albedo_color=tint
	mat.emission_enabled=true
	mat.emission=tint
	mat.emission_energy_multiplier=power

func build(stage)->void:
	var bus=stage.audio_pass
	var gate:Transform3D=stage.plant.place(Rules.LOCK)
	_lamp(clearance,Color("#81ddbf"),1.56)
	_lamp(stop,Color("#ff6b26"),1.72)
	_lamp(dark,Color("#212723"),.12)
	arm=Node3D.new()
	add_child(arm)
	arm.transform=gate
	# Two sealed strips on the approach wall. The distribution board
	# discharges from the room end, then fills from the far side on release.
	var box:=BoxMesh.new()
	box.size=Vector3(.062,.115,.35)
	for side in [-1.,1.]:
		for i in 12:
			var n:=MeshInstance3D.new()
			n.position=Vector3(side*2.22,.46,.48+i*.58)
			n.mesh=box
			n.material_override=dark
			n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			arm.add_child(n)
			warnings.append(n)
	if bus.disabled:return
	for id in ["drive","bow","panic"]:
		var stem:=AudioStreamPlayer.new()
		stem.name="Breach_"+id
		stem.stream=Audio.clip("runout/"+id,true)
		stem.volume_db=-68.
		bus.add_child(stem)
		parts.append(stem)
	contact=bus.point("Cutover",5.5,24.,-12.)
	contact.position=gate.origin+Vector3.UP*.73
	contact.stream=bus.get_clip("ram")

func reset()->void:
	for p in parts:
		p.stop()
		p.volume_db=-68.
	if contact:contact.stop()
	tripped=false
	open_time=-1.

func fade(dt:float)->void:
	for p in parts:
		p.volume_db=move_toward(p.volume_db,-68.,dt*88.)
		if p.volume_db<=-64. and p.playing:p.stop()

func mix(dt:float,rule,t:float,d:float,run:bool,soft:bool,cotton:bool,fear:float)->void:
	if epoch!=rule.opened:
		epoch=rule.opened
		reset()
	var past:bool=rule.released>=0.
	arm.visible=run and d>168. and d<210.
	if arm.visible:
		var extent:=clampf((200.-d)/12.,.0,1.)
		for i in warnings.size():
			var lit:=float(i%12)/12.<(smoothstep(0.,.46,t-rule.released) if past else extent)
			warnings[i].material_override=(clearance if past or cotton else stop) if lit else dark
	if cotton:
		if contact and contact.playing:contact.stop()
		for p in parts:
			if p.playing:p.stop()
		return
	if not run or parts.is_empty():
		fade(dt)
		return
	var elapsed:float=rule.age(t)
	if past and not tripped:
		tripped=true
		open_time=rule.released
		if absf(d-200.)<14. and t-open_time<.49:
			contact.pitch_scale=.67
			contact.volume_db=-14. if soft else -9.
			contact.play()
	if elapsed<.81:return
	# Match all three 32-bar tracks even after joining an active timeline.
	for p in parts:
		if not p.playing: p.play(fposmod(elapsed-.81,48.))
	var recovery:=t-open_time if tripped else 10.
	var build:=smoothstep(20.,139.,d)
	var finale:=smoothstep(585.,735.,d)
	var hold:float=1.-smoothstep(.05,.86,recovery)
	if not past:hold=smoothstep(178.,191.,d)*(1.-smoothstep(200.,208.,d))
	var blind:=1.-smoothstep(.6,5.,absf(d-323.))
	var shear_dip:=1.-smoothstep(.8,4.2,absf(d-218.))
	var stealth_pocket:=smoothstep(409.5,412.2,d)*(1.-smoothstep(417.5,420.5,d))
	var blackout_shock:=smoothstep(478.,481.5,d)*(1.-smoothstep(486.,492.,d))
	var vent_push:=smoothstep(595.,625.,d)*2.2
	var storm_swell:=smoothstep(676.,698.,d)*3.6
	var pressure:=maxf(fear,finale*.92)
	var restraint:=6. if soft else 0.
	# Pull back briefly before lock, floor shear, fold wall, rubber stealth bay, and breaker blowout
	# so mechanical/horror sound shocks hit hard before slamming back into full panic!
	var cut:=maxf(maxf(hold*13.,blind*7.5),shear_dip*5.5)+restraint
	var drive_cut:=cut+stealth_pocket*9.5+blackout_shock*10.5
	var targets:=[-12.2+pressure*2.9-drive_cut+vent_push*.5+storm_swell*.6,-23.5+build*10.5+pressure*3.2-cut+vent_push*.6+storm_swell*.8,-35.+pressure*22.+finale*4.+vent_push+storm_swell-drive_cut*.5]
	for i in parts.size():
		var p:=parts[i]
		p.volume_db=move_toward(p.volume_db,targets[i],dt*(120. if i==0 else 50.))
