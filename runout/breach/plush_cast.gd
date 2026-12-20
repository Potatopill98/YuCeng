extends RefCounted

# Costumes are local to the viewer. The original joints keep the chapter's
# movement, positions and activation windows, including changes during a cue.
const Cotton=preload("res://office/cotton.gd")
var toys=Cotton.new()
var mounted=false
var capture
var bear
var mittens=[]
var sleeves=[]

func _init():
	toys.sphere.radial_segments=16
	toys.sphere.rings=9

func dress(stage,on):
	if on and not mounted:
		mounted=true
		for amb in stage.ambushes:usher(amb.rig,1)
		usher(stage.blink_stalker,0)
		for cr in stage.crawlers:skater(cr.rig)
		for i in stage.smilers.size():lantern(stage.smilers[i].rig,i)
	if mounted and toys.active!=on:
		toys.wear(on)
	if capture and not on:capture.hide()

func usher(rig,kind):
	toys.cover(rig.root)
	toys.kind=kind
	var face=toys.face(rig.head,Vector3(0,-.12,.04))
	face.scale=Vector3.ONE*1.62
	toys.suit(rig.torso,Vector3(0,.46,.04)).scale=Vector3(1.58,1.75,1.47)
	for i in 2:
		var side=i*2.-1.
		var sleeve=toys.pivot(rig.arms[i])
		toys.puff(sleeve,Vector3(side*.105,-.45,.14),Vector3(.37,1.08,.39),toys.COAT[kind],side*.19).rotation.x=-.33
		toys.paw(sleeve,Vector3(side*.19,-.97,.36),1.48).rotation.x=PI
		var leg=toys.pivot(rig.legs[i])
		toys.puff(leg,Vector3(0,-.61,.07),Vector3(.41,1.36,.45),toys.FUR[kind])
		toys.puff(leg,Vector3(0,-1.23,.13),Vector3(.466,.38,.69),toys.COAT[kind])
		toys.puff(leg,Vector3(0,-1.34,.14),Vector3(.47,.17,.684),toys.GOLD)

func skater(rig):
	# Six padded skates on the existing ceiling pivots.
	toys.cover(rig.root)
	toys.kind=2
	var belly=toys.pivot(rig.root)
	toys.puff(belly,Vector3(0,-.09,0),Vector3(.91,.63,1.68),toys.MINT)
	for i in 3:
		toys.puff(belly,Vector3(0,-.24,.26-.35*i),Vector3(.76,.43,.37),toys.MILK if i!=1 else toys.GOLD)
	var head=toys.face(belly,Vector3(0,-.32,.71))
	head.scale=Vector3.ONE*1.37
	head.rotation.x=.64
	for i in rig.legs.size():
		var pivot=toys.pivot(rig.legs[i])
		var side=signf(rig.legs[i].position.x)
		toys.puff(pivot,Vector3(.38*side,-.06,0),Vector3(.97,.18,.21),toys.LILAC,-side*.19)
		toys.puff(pivot,Vector3(.8*side,-.132,0),Vector3(.29,.26,.34),toys.GOLD)
		toys.puff(pivot,Vector3(.8*side,-.018,0),Vector3(.23,.14,.28),toys.MILK)

func lantern(rig,i):
	# Small floating festival lanterns in the dark side aisles.
	toys.cover(rig.root)
	var n=toys.pivot(rig.face)
	var tint=[toys.PEACH,toys.MINT,toys.LILAC][i%3]
	toys.puff(n,Vector3.ZERO,Vector3(.89,.76,.73),tint)
	toys.puff(n,Vector3(0,-.04,.194),Vector3(.78,.57,.409),toys.MILK)
	for side in [-1,1]:
		toys.puff(n,Vector3(.263*side,.327,0),Vector3(.189,.355,.157),tint,-.38*side)
		toys.puff(n,Vector3(.151*side,.006,.38),Vector3(.062,.095,.048),toys.TEA)
		toys.puff(n,Vector3(.149*side,.029,.406),Vector3.ONE*.018,"ffffff")
		toys.puff(n,Vector3(.237*side,-.073,.344),Vector3(.094,.047,.026),toys.ROSE)
		toys.puff(n,Vector3(.033*side,-.071,.398),Vector3(.085,.025,.022),toys.TEA,.4*side)
		toys.puff(n,Vector3(.082*side,-.51,.029),Vector3(.05,.28,.041),toys.GOLD,.13*side)
	toys.puff(n,Vector3(0,-.365,0),Vector3(.32,.097,.32),toys.GOLD)

func hug(cam,age,reduced):
	if not capture:
		bear=Cotton.new()
		bear.kind=3
		capture=Node3D.new()
		capture.name="TicketBearHug"
		cam.add_child(capture)
		bear.face(capture)
		bear.suit(capture,Vector3(0,-.55,-.06))
		for side in [-1,1]:
			sleeves.append(bear.puff(capture,Vector3.ZERO,Vector3(.15,.44,.16),bear.COAT[3]))
			mittens.append(bear.paw(capture,Vector3(side*.36,-.17,.12),.95))
	capture.visible=true
	var enter=smoothstep(0.,.31,age)
	var wave=sin(PI*clampf(age/.78,0.,1.))
	capture.position=Vector3(0,-.07,lerpf(-1.38,-1.19 if reduced else -.98,enter))
	capture.rotation.z=.085*wave
	for i in 2:
		var side=i*2.-1.
		mittens[i].position.y=-.21+wave*(.19 if i==1 else .12)
		mittens[i].rotation.z=side*wave*.43
		var shoulder=Vector3(side*.245,-.413,0.)
		var reach=mittens[i].position-shoulder
		sleeves[i].position=shoulder+reach*.5
		sleeves[i].basis=Basis(Quaternion(Vector3.UP,reach.normalized())).scaled_local(Vector3(.15,reach.length()+.055,.15))
	bear.update(age,.3+wave*.47)
