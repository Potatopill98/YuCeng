extends RefCounted
# The 205 bench holds one recorder for each worker. A cartridge is the
# duplicate classroom take, not a worker. Only the authoritative withdrawal
# may move it; both control faces and both meters stay identical beforehand.
const S=preload("res://school/service.gd")
const DECK=preload("res://school/rewind.scn")
const END=1.86
var decks=[]
var previous=-1
var released=-1
var last_t=-1.
var age=END
var clicked=false
var echoed=false

func mount(stage):
	for j in 2:
		var item=DECK.instantiate()
		item.name="ReturnBay"+str(j)
		stage.add_child(item)
		item.position=Vector3(S.POINTS[j+1].x,S.UPPER+1.05,-8.676)
		decks.append({
			unit=item,door=item.get_node("Flap"),tape=item.get_node("Cassette"),
			tail=item.get_node("Leader"),left=item.get_node("NeedleL"),right=item.get_node("NeedleR"),
			spindle=item.get_node("SpindleA"),takeup=item.get_node("SpindleB")
		})
	reset()

func closed(deck):
	deck.spindle.rotation.z=.18
	deck.takeup.rotation.z=-.28
	deck.left.rotation.z=.62
	deck.right.rotation.z=.62
	deck.door.position=Vector3(0.,0.,.04)
	deck.door.rotation.x=0.
	deck.tape.hide()
	deck.tail.hide()

func reset():
	previous=-1
	released=-1
	last_t=-1.
	age=END
	clicked=false
	echoed=false
	for deck in decks: closed(deck)

func pose(deck,t,quiet):
	# The latch hits its stop, the cassette pops upwards, then the loose
	# oxide leader sags over the speaker. Nothing drives the meter now.
	# A slight difference in brake timing leaves the hanging loop slack.
	# These are full-size rigid bodies, not flat sprites or a scaled reveal.
	var drive=1.-pow(1.-clampf(t/.332,0.,1.),2.22)
	var coast=1.-pow(1.-clampf(t/.475,0.,1.),2.1)
	deck.spindle.rotation.z=.18+2.88*drive
	deck.takeup.rotation.z=-.28+3.63*coast-.21*smoothstep(.47,.66,t)
	var unlock=smoothstep(.0,.138,t)
	var spring=smoothstep(.064,.354,t)
	var settle=smoothstep(.35,.552,t)
	var bounce=0. if quiet else spring-settle
	deck.door.position=Vector3(0.,-.078*unlock,.04+.069*unlock)
	deck.door.rotation.x=1.34*unlock
	deck.tape.visible=spring>.002
	# Top edge first: lift from inside the cabinet, through the black slot,
	# then lean back into the opened tray. A forward hinge alone poked the
	# top edge through the fader bank during the first eighth of a second.
	var tilt=lerpf(.76,.245,spring)+.097*bounce
	deck.tape.rotation=Vector3(tilt,.016*spring,-.038*spring-.046*bounce)
	var rest=Vector3(.006,-.061,.053)+Basis.from_euler(Vector3(.245,.016,-.038)).y*.12
	deck.tape.position=Vector3(rest.x*spring,lerpf(-.116,rest.y,sqrt(spring))+.012*bounce,lerpf(-.116,rest.z,spring))
	var slack=smoothstep(.31,.837,t)
	deck.tail.visible=slack>.002
	if deck.tail.visible:
		var wobble=0. if quiet else (1.-smoothstep(.72,END,t))*sin((t-.62)*12.)
		deck.tail.position=deck.tape.position+deck.tape.basis*Vector3(0.,-.11,.024)
		deck.tail.scale.y=maxf(.01,slack*(1.+wobble*.026))
		deck.tail.rotation.z=deck.tape.rotation.z+.092*wobble
		deck.tail.rotation.x=-.179-.08*wobble
	# An empty deck answers. The movement is mechanical, never a flash and
	# never a number, a new voice, a bell, or a change to the STOP signal.
	var reply=smoothstep(.867,.985,t)*(1.-smoothstep(1.052,1.33,t))
	var decay=smoothstep(1.119,1.258,t)*(1.-smoothstep(1.302,1.62,t))
	var throw_amount=(.68 if quiet else 1.)*(.61*bounce+1.164*reply+.278*decay)
	deck.left.rotation.z=.62-throw_amount
	deck.right.rotation.z=.62-throw_amount*.83

func advance(room,b,t,quiet):
	var returned=b.phase in [S.LEAVE,S.DONE] and b.marks==7
	var side=b.duplicate if returned else -1
	var fresh=last_t>=0. and t>=last_t-.125 and t-last_t<.75
	if side!=released:
		if released>=0: closed(decks[released])
		released=side
		if side>=0:
			# First observation already after 205, or changed authoritative
			# data: settle immediately. Never re-enact a stale tape or clicks.
			age=0. if previous==S.REPLAY and b.phase==S.LEAVE and fresh else END
			clicked=age>=END
			echoed=age>=END
			pose(decks[side],age,quiet)
	elif side>=0 and age<END:
		age=minf(END,age+maxf(0.,t-last_t)) if fresh and b.phase==S.LEAVE else END
		var deck=decks[side]
		pose(deck,age,quiet)
		if not clicked and age>=.345:
			clicked=true
			if age<.492 and not quiet and not b.fault_bits:
				room.sound("punch",deck.unit.position,-19.).pitch_scale=1.3
		if not echoed and age>=.928:
			echoed=true
			if age<1.062 and not quiet and not b.fault_bits:
				room.sound("relay",deck.unit.position,-18.5).pitch_scale=.72
	previous=b.phase
	last_t=t

