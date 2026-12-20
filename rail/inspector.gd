extends RefCounted

const S=preload("res://rail/service.gd")
const NAVY="141d21"
const BRASS="b09057"
const GLOVE="857359"
const COAT="253033"
const Detail=preload("res://office/articulated.gd")
const Punch=preload("res://rail/punch.res")
var attack
var close_attack
var surface=ShaderMaterial.new()
var root
var head
var skull
var wrists=[]
var shoulders=[]
var elbows=[]
var feet=[]
var legs=[]
var photograph
var scare
var id_label

func mask(g,parent):
	var pivot=g.root3(parent,Vector3.ZERO)
	var m=MeshInstance3D.new()
	m.name="Mask"
	pivot.add_child(m)
	m.mesh=skull
	m.scale=Vector3(.234,.256,.22)
	m.material_override=surface
	g.oval(pivot,Vector3(0,.017,-.079),Vector3(.471,.528,.374),NAVY)
	for s in [-1,1]:
		g.oval(pivot,Vector3(.215*s,-.033,0),Vector3(.058,.137,.059),GLOVE)
		for j in 3:
			var x=s*(.181+j*.012)
			g.beam(pivot,Vector3(x,.134,.105),Vector3(x,-.184-j*.027,.091),.006,NAVY)
	var cap=g.root3(pivot,Vector3(0,.18,0))
	cap.rotation.z=-.118
	cap.rotation.x=.081
	g.uniform(cap,Vector3(0,.055,0),.315,.247,.118,"111419")
	g.uniform(cap,Vector3(0,.117,0),.314,.342,.022,COAT)
	g.uniform(cap,Vector3(0,-.028,0),.251,.245,.07,"552b23")
	g.uniform(cap,Vector3(0,-.051,0),.252,.251,.009,BRASS)
	g.oval(cap,Vector3(0,-.068,.199),Vector3(.511,.034,.297),"101311",4)
	g.box(cap,Vector3(0,-.003,.255),Vector3(.099,.083,.012),BRASS,-1).rotation.z=.785
	g.label(cap,Vector3(0,-.003,.264),"04",.00053,NAVY,true,false)
	Detail.attach(cap,Punch,"braid",attack)
	return pivot

# Use the same visible mesh node across shifts so cotton owns visibility even
# when the shutter opens or a player changes the costume during the chase.
func split(pivot,material,active,jaw):
	var face=pivot.get_node("Mask")
	var selected=Punch.get_meta("maw") if active else skull
	if face.mesh!=selected:
		face.mesh=selected
		face.scale=Vector3.ONE if active else Vector3(.234,.256,.22)
		face.material_override=material if active else surface
		face.extra_cull_margin=.12 if active else 0.
	if active: material.set_shader_parameter("jaw",jaw)

func build(g):
	skull=preload("res://bath/cleaner.gd").new().sculpt()
	surface.shader=preload("res://rail/face.gdshader")
	surface.set_shader_parameter("grain",g.grain)
	root=g.root3(g,Vector3.ZERO)
	root.name="Clerk04"
	attack=Detail.material(g.grain)
	head=mask(g,root)
	g.oval(root,Vector3(0,1.31,0),Vector3(.58,.95,.382),COAT)
	g.uniform(root,Vector3(0,.972,0),.24,.337,.466,NAVY).scale.z=.62
	g.oval(root,Vector3(0,1.576,0),Vector3(.852,.267,.32),COAT)
	g.beam(root,Vector3(0,1.5,0),Vector3(0,1.97,.039),.112,NAVY)
	g.box(root,Vector3(0,1.566,.153),Vector3(.171,.218,.049),"b2a383")
	g.box(root,Vector3(0,1.422,.199),Vector3(.064,.421,.016),"67251b")
	for s in [-1,1]:
		g.box(root,Vector3(s*.14,1.496,.161),Vector3(.089,.39,.049),NAVY).rotation.z=-s*.48
		for j in 4: g.oval(root,Vector3(.096*s,1.334-.095*j,.189),Vector3.ONE*.026,BRASS,4)
		g.box(root,Vector3(s*.291,1.687,0),Vector3(.164,.026,.141),BRASS)
		shoulders.append(g.oval(root,Vector3.ZERO,Vector3.ONE,COAT))
		elbows.append(Detail.attach(root,Punch,"sleeve",attack))
		legs.append(g.oval(root,Vector3.ZERO,Vector3.ONE,NAVY))
		feet.append(g.oval(root,Vector3.ZERO,Vector3(.16,.155,.36),"100e0d"))
		var hand=g.root3(root,Vector3.ZERO)
		wrists.append(hand)
		var claw=Detail.attach(hand,Punch,"claw",attack)
		claw.scale.x=s
	photograph=g.root3(wrists[1],Vector3(-.124,.092,.046))
	g.box(photograph,Vector3.ZERO,Vector3(.298,.409,.012),"d8c595")
	g.box(photograph,Vector3(0,.035,.013),Vector3(.256,.27,.011),"623127")
	g.oval(photograph,Vector3(0,-.086,.022),Vector3(.243,.132,.018),"bc8333")
	g.oval(photograph,Vector3(0,.038,.026),Vector3(.16,.209,.027),"1c2926")
	g.oval(photograph,Vector3(0,.097,.044),Vector3(.175,.117,.02),"d9a441")
	g.box(photograph,Vector3(0,.063,.059),Vector3(.197,.014,.009),"d9a441")
	g.box(photograph,Vector3(0,.024,.049),Vector3(.131,.044,.01),"456661")
	for side in [-1,1]: g.oval(photograph,Vector3(side*.055,-.034,.039),Vector3(.054,.055,.012),NAVY)
	id_label=g.label(photograph,Vector3(0,-.157,.019),"047",.00073,NAVY,true,false)
	root.hide()

func link(node,a,b,w):
	node.position=(a+b)*.5
	node.basis=Basis(Quaternion(Vector3.UP,(b-a).normalized()))
	node.scale=Vector3(w,a.distance_to(b)+.41*w,w)

func pose(g,r):
	var b=r.service
	var t=r.time_passed
	var running=b.phase==S.RUN
	var rejected=t-b.rejected_at
	var age=t-b.stamp
	var printing=b.phase==S.PRINTING
	root.visible=running or printing or (b.phase==S.REFUND and rejected<1.85)
	if not root.visible: return
	var seconds=age if printing or running else rejected
	var rush=smoothstep(.11,.53,seconds) if running else smoothstep(1.12,1.55 if g.lighting.reduced else 1.31,seconds)
	var leap=smoothstep(.54,1.51,age) if running else 0.
	var walk=maxf(0.,age-S.WINDUP) if running else 0.
	var gait=sin(walk*11.)
	root.position=Vector3((b.office-1)*13.,0,-4.24+.395*rush)
	root.rotation=Vector3.ZERO
	var fold=0.
	if running:
		fold=smoothstep(.26,.69,age)*(1.-smoothstep(1.14,1.63,age))
		root.position=root.position.lerp(r.keeper_pos+Vector3(0,0,.19),leap)
		# Pitch forward about the hips so the head clears the lintel.
		root.rotation.x=fold*1.31
		root.rotation.y=lerp_angle(0.,r.keeper_heading,smoothstep(1.49,1.82,age))
		root.position+=Vector3.UP*(1.683*fold)-root.basis.y*(fold*.99)
	var lean=sin(t*3.)*.034+gait*.041
	head.position=Vector3(lean,1.766+.08*leap+.04*cos(11.*walk),.17+.241*rush)
	head.rotation=Vector3(.036+.095*leap-root.rotation.x,-.03,.273-.47*rush+lean)
	# The perforation breaks before the head comes through the glass. Keep
	# the two hands staggered, leading with the arm opposite the raised knee.
	var hard=running and not g.lighting.cotton
	var lunge=leap if hard else 0.
	var bite=0. if g.lighting.reduced else maxf(0.,sin(11.*walk-.62))
	split(head,attack,hard and age>=.24,.116*(1.-rush)+.067*bite)
	attack.set_shader_parameter("reach",lunge*(.72+.27*gait))
	if hard:
		head.rotation.z+=.19*rush-.15*gait*lunge
		head.rotation.x+=.095*lunge
		head.position+=Vector3(-.052*gait,-.093,.116)*lunge
	photograph.visible=leap<.2
	id_label.text="047   /   P%d"%(b.extra+1)
	for i in 2:
		var s=2*i-1
		var base=Vector3(.334*s,1.548,0.)
		var elbow=base+Vector3(s*(.25+.14*leap),-.43+.18*leap,.16-s*.28*gait)
		var end=Vector3(.409*s,1.493+.099*s,.474)
		end=end.lerp(Vector3(.382*s,1.684+.15*gait*s,.732-.25*gait*s),leap)
		end=end.lerp(Vector3(.468*s,1.535,.492),fold)
		end+=lunge*(1.-fold)*Vector3(s*(.074+.062*gait*s),-.15+.055*s,.121-.061*gait*s)
		elbow.z-=lunge*.12
		link(shoulders[i],base,elbow,.176)
		link(elbows[i],elbow,end,.117)
		wrists[i].position=end
		wrists[i].rotation=Vector3(lunge*(1.11+.26*s*gait),-s*.33*lunge,-s*.139+s*.29*lunge)
		feet[i].position=Vector3(.152*s,.08+.266*maxf(0.,-gait*s),.089+.587*gait*s)
		link(legs[i],Vector3(s*.133,.966,0.),feet[i].position,.159)
	surface.set_shader_parameter("watch",smoothstep(.53,.88,seconds))
	if outfit and outfit.active: outfit.update(t,rush)
	surface.set_shader_parameter("gape",rush)
	surface.set_shader_parameter("flash",.4*exp(-15.*absf(seconds-1.29)))

func caught(g,cam,t):
	if t<0. or t>=1.25:
		if scare: scare.hide()
		return false
	if not scare:
		close_attack=Detail.material(g.grain)
		scare=mask(g,cam)
		dress(g.lighting.cotton)
	scare.visible=true
	var soft=g.lighting.reduced or g.lighting.cotton
	var rush=smoothstep(0.,.29 if soft else .134,t)
	scare.position=Vector3(.032*sin(t*14.),.082,-lerpf(1.45,.768 if soft else .623,rush))
	split(scare,close_attack,not g.lighting.cotton,.113*(1.-smoothstep(.07,.27,t)))
	if g.lighting.cotton:
		rush=smoothstep(.0,.4,t)
		scare.position.z=-lerpf(1.48,.918,rush)
		near_outfit.update(t,rush)
	scare.rotation=Vector3(.087,0.,-.49+.713*rush+(.0 if soft else .054*sin(48.*t)))
	surface.set_shader_parameter("watch",1.)
	surface.set_shader_parameter("gape",smoothstep(.09,.29,t))
	surface.set_shader_parameter("flash",.22)
	return true

const Costume=preload("res://office/cotton.gd")
var outfit
var near_outfit

func dress(on):
	if on and not outfit:
		outfit=Costume.new()
		outfit.inspector(self)
	if outfit: outfit.wear(on)
	if on and scare and not near_outfit:
		near_outfit=Costume.new()
		near_outfit.cameo(scare,3)
	if near_outfit: near_outfit.wear(on)
