extends RefCounted
# Local stage business. The brass drop flags are the three acknowledged calls;
# they are not carbon copies and have no bearing on the absence decision.
const FORM=preload("res://early_shift/counterfoil.scn")
const Slips=preload("res://lore/slips.gd")
var rack
var flags=[]
var cancel
var call_slip
var last_zone=-1
var last_step=-1.
var pressed=0

func mount(room):
	rack=FORM.instantiate()
	room.apparatus.add_child(rack)
	rack.position=Vector3(-.411,1.354,6.123)
	rack.rotation.y=PI
	for j in 3: flags.append(rack.get_node("Flag"+str(j)))
	rack.get_node("ReceiptRim").reparent(room.strip,false)
	rack.get_node("SchoolRim").reparent(room.register,false)
	cancel=rack.get_node("Cancel")
	cancel.reparent(room.strip,false)
	cancel.position=Vector3(0,-.034,.005)
	cancel.rotation.z=.042
	call_slip=rack.get_node("CallSlip")
	call_slip.reparent(room.register,false)
	# A fold of the already readable 05 call. Do not bring the school's
	# pencil rubbing or the outbound destination back through this printer.
	var note=Slips.slip(5)
	var lines=note[2].split("，",false,1)
	var child=note[1].get_slice("：",1)
	room.label(call_slip,Vector3(-.021,.027,.0038),lines[0]+"，",.000546,"503a2b",false)
	room.label(call_slip,Vector3(-.052,-.032,.0038),lines[1],.000535,"503a2b",false)
	var pencil=room.label(call_slip,Vector3(.157,-.034,.0039),child,.00051,"7c3326",false)
	pencil.rotation.z=.087
	reset()

func reset():
	last_zone=-1
	last_step=-1.
	pressed=0
	cancel.hide()
	call_slip.hide()
	for j in 3: flag(j,0.)

func flag(j,value):
	# Clear the brass seat as the flag turns, then let it rest in its slot.
	flags[j].rotation.x=PI*(value-1.)
	flags[j].position.z=.061+.038*sin(PI*value)

func record(b,t):
	var elapsed=t-b.stamp
	var step=1.
	if b.phase in [b.CHECKIN,b.EVAC] and b.zone>0:
		step=smoothstep(.075,.48,elapsed)
	if b.zone==last_zone and step==last_step: return
	for j in 3: flag(j,1. if j<b.zone-1 else step if j==b.zone-1 else 0.)
	last_zone=b.zone
	last_step=step

func deliver(room,t,complete):
	# The feed roller releases three ratchets in order, in the existing 05
	# post-signature shot. A slow frame or a late seek cannot stack clicks.
	var drops=0
	var at=0.
	for j in 3:
		var end=.23+.229*j
		flag(j,1.-smoothstep(end-.184,end,t))
		if t>=end:
			drops+=1
			at=end
	if drops>pressed:
		pressed=drops
		if t-at<.104 and not room.lighting.cotton and not room.lighting.reduced:
			room.sound("relay",rack.position,-22.).pitch_scale=1.32-.14*drops
	cancel.visible=complete and t>=1.66
	if cancel.visible:
		var press=smoothstep(1.66,1.81,t)
		cancel.scale=Vector3(1.+.082*(1.-press),.68+.32*press,1.)
	# The copy pulls free of the overlap, still tucked beneath the register.
	# Its last line is the caller's question, not a new finding about 047.
	var slip=smoothstep(2.52,3.075,t)
	call_slip.visible=slip>0.
	if call_slip.visible:
		call_slip.position=Vector3(.025*(1.-slip),-.068-.153*slip,-.008)
		call_slip.rotation.z=-.035-.029*sin(PI*slip)

func acknowledge(actor,age,last):
	# No change in the route or in a player's orientation. The second
	# worker turns to face the glass once more as the lift doors close.
	var begin=1.23 if last else .04
	var up=smoothstep(begin,begin+.44,age)
	var pose=up*(1.-smoothstep(begin+.82,begin+1.29,age))
	if pose<=0.: return
	var nod=sin(PI*clampf((age-begin-.22)/.67,0.,1.))
	var look=atan2(-actor.position.x,1.5-actor.position.z)
	actor.rotation.y=lerp_angle(actor.rotation.y,look,up if last else pose)
	actor.turn("Head",.21*nod,-.08*pose,-.044*pose)
	actor.turn("ArmR",.04-.735*pose,0.,-.106-.113*pose)
	actor.turn("ElbowR",-.34-1.127*pose)
	actor.turn("WristR",-.143*pose,.1-.23*pose)
	actor.lens_mat.set_shader_parameter("powered",.67*pose)

