extends RefCounted

# Local presentation only. We read the same tape timestamps as the desk and
# never create a peer, a trigger, a collision, a new objective or a deadline.
const FORM=preload("res://early_shift/substitute.scn")
const AIR=preload("res://early_shift/crosstalk.res")
enum { SILENT, RETURN, DOORWAY, INTERRUPT }
const LIFT=Vector3(.61,0.,-12.44)
const GLASS=-.635
var figure
var head
var coat
var voice
var original_air=-23.
var stage_id=SILENT
var last_clock=-100.
var heard=false
var gain_cut=0.
var envelope=0.
var show_at=Vector3.ZERO
var cue_count=0
var soft_last=false
var outfit
var headset
var plush_parts=[]
var opacity_now=1.
var last_voice=-10.
var at_lift=-100.

func build(room):
	figure=FORM.instantiate()
	figure.hide()
	room.apparatus.add_child(figure)
	head=figure.get_node("Receiver")
	coat=figure.get_node("Coat")
	# One short non-looping, project-local recording. Do not reuse a looping
	# AudioStreamWAV left in the resource cache by a previous chapter.
	voice=AudioStreamPlayer3D.new()
	voice.name="串音"
	voice.stream=AIR
	voice.max_distance=14.
	voice.unit_size=3.15
	voice.max_db=-5.
	room.add_child(voice)
	original_air=room.ambient.volume_db

func dress(on):
	if on and not outfit:
		outfit=preload("res://office/cotton.gd").new()
		outfit.cover(figure)
		var body=outfit.pivot(figure)
		outfit.suit(body,Vector3(0.,.99,0.)).scale=Vector3(1.12,1.28,1.)
		headset=outfit.face(figure,head.position)
		# A padded switchboard headset and a short microphone under the cheek.
		for side in [-1,1]:
			outfit.puff(headset,Vector3(side*.325,0,.012),Vector3(.121,.264,.234),"344b67")
			outfit.puff(headset,Vector3(side*.377,0,.013),Vector3(.052,.175,.16),"ffc457")
			outfit.puff(body,Vector3(side*.18,.33,0.),Vector3(.255,.61,.23),"357f84")
			outfit.puff(body,Vector3(side*.18,.124,.072),Vector3(.31,.245,.417),"fff1d6")
			outfit.puff(body,Vector3(side*.347,.953,.087),Vector3(.235,.513,.24),"43bcac",side*.22)
			outfit.paw(body,Vector3(side*.32,.823,.267),1.)
		outfit.puff(headset,Vector3(.247,-.087,.171),Vector3(.04,.04,.403),"344b67").rotation.y=-.56
		outfit.puff(headset,Vector3(.143,-.087,.329),Vector3(.089,.07,.06),"344b67")
		plush_parts=body.find_children("*","GeometryInstance3D",true,false)+headset.find_children("*","GeometryInstance3D",true,false)
	if outfit:
		outfit.wear(on)
		if on:voice.stop()
	pose(0.,opacity_now)

func pose(t,opacity):
	opacity_now=opacity
	coat.transparency=1.-opacity
	head.transparency=1.-opacity
	if outfit and outfit.active:
		headset.rotation=head.rotation
		outfit.update(t,.24+.15*sin(t*3.))
		for item in plush_parts:item.transparency=1.-opacity

func clear(room):
	if not is_instance_valid(figure): return
	stage_id=SILENT
	last_voice=-10.
	at_lift=-100.
	heard=false
	last_clock=-100.
	gain_cut=0.
	envelope=0.
	figure.hide()
	voice.stop()
	room.ambient.volume_db=original_air

func select_event(b,t):
	if b.phase==b.MASKED: return INTERRUPT
	if b.zone==2 and b.phase in [b.CHECKIN,b.ECHO]: return DOORWAY
	if b.zone<3 and b.ring_at>=0. and b.phase in [b.READY,b.CROSS,b.HOLD]:
		if t-b.ring_at<=8.: return RETURN
	return SILENT

func update(room,b,t,dt):
	var reduced=room.lighting.reduced
	var cotton=room.lighting.cotton
	var event=select_event(b,t)
	var clock=b.stamp
	var late_line=b.WEST+b.EAST-b.correct()
	if event==DOORWAY:
		# Do not play the entrance twice when one teammate is already at
		# the monitor. Late arrivals may first see the incoming call.
		if b.phase==b.CHECKIN or at_lift<0.: at_lift=b.stamp
		clock=at_lift
	else: at_lift=-100.
	if event==RETURN:
		# The faulty extension breathes AFTER its final delayed mark. The
		# player's first/last pulse tests, hold windows and chase cues win.
		clock=b.ring_at+b.mark(late_line,b.BEATS[b.zone].size()-1)
	if stage_id!=event or absf(last_clock-clock)>.025:
		heard=false
		stage_id=event
		last_clock=clock
		if event!=RETURN: voice.stop()
	var age=t-clock
	var quiet=0.
	var show=0.
	var listen=0.
	var location=Vector3.ZERO
	var cue=false
	if event==DOORWAY:
		# They are both in front of B. Who took the call inside the lift?
		# Turning the page does not start another sound.
		show_at=LIFT
		listen=smoothstep(.37,1.77,age)
		show=smoothstep(.12,.70,age)*(1.-smoothstep(2.72,3.42,age))
		quiet=show*6.
	elif event==RETURN:
		quiet=smoothstep(-.68,-.07,age)*(1.-smoothstep(.63,1.75,age))*7.
		if b.zone==1:
			# Leave the B sweep's advance warning (ring + 6 s) uncovered.
			quiet*=1.-smoothstep(.10,.49,age)
		else:
			cue=true
			location=b.POINTS[late_line]+Vector3(0.,.14,-.13)
		# At C the same voice is now on the other side of the glass.
		if b.zone==2:
			listen=smoothstep(.07,.71,age)
			show=smoothstep(.03,.47,age)*(1.-smoothstep(1.43,2.13,age))
			show_at=Vector3(b.POINTS[late_line].x,0.,GLASS-.94*(1.-listen))
	elif event==INTERRUPT:
		# A wrong line moves the listener to the CRT. The screen, paper,
		# ink, disconnection prompt and real players remain unobstructed.
		listen=smoothstep(.20,1.08,age)
		show=smoothstep(.16,.72,age)
		show_at=Vector3(-4.33,0.,GLASS-.61*(1.-listen))
		quiet=smoothstep(0.,.29,age)*(1.-smoothstep(1.43,3.32,age))*9.
		location=b.POINTS[b.CHECK]+Vector3(.28,.18,-.11)
		cue=true
	var on_floor=room.field_visible
	if not on_floor or (reduced and not soft_last):
		if voice.playing: voice.stop()
	soft_last=reduced
	if cotton:
		quiet=0.
	elif reduced:
		# Never put this figure up against the player in soft lighting.
		if event!=DOORWAY: show=0.
		quiet*=.33
	if not on_floor:
		show=0.
		quiet=0.
	# Attenuate the fan only. Bell, ink, sweep and emergency messages do not
	# go through this source. Restore the level even on a mid-take retry.
	gain_cut=move_toward(gain_cut,quiet,maxf(0.,dt)*23.) if on_floor else 0.
	if absf(room.ambient.volume_db-original_air+gain_cut)>.01:
		room.ambient.volume_db=original_air-gain_cut
	if cue and not heard:
		var start=.46 if event==INTERRUPT else .14
		if age>=start:
			heard=true
			# Skip overdue sounds after a join, lost packet, or slow frame.
			if on_floor and not cotton and age-start<.29 and (t-last_voice>1.42 or event==INTERRUPT):
				voice.position=location
				voice.volume_db=-27. if reduced else -10.5 if event==INTERRUPT else -12. if b.zone==2 else -16.
				voice.pitch_scale=.93 if event==INTERRUPT else 1.02 if b.zone==2 else 1.17
				cue_count+=1
				last_voice=t
				if DisplayServer.get_name()!="headless": voice.play()
	envelope=show
	var appear=show>.013
	if appear!=figure.visible: figure.visible=appear
	if not appear: return
	figure.position=show_at
	# The glove pads finish just behind the glass. The coat stays rigid
	# while the receiver and helmet turn, as if waiting for an answer.
	var turn=lerpf(-.69,.0,listen) if event==DOORWAY else lerpf(.43,-.105,listen)
	var tilt=lerpf(.035,-.20,listen)
	head.rotation=Vector3(-.035+.02*sin(t*2.3),turn,tilt)
	pose(t,show*(.78 if reduced else 1.))
