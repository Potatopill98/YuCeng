extends RefCounted

# Alternate costumes share the character's actual animated pivots. Only geometry
# and light colors change. The host never needs to know which costume is worn.
const MILK="fff1d6"
const TEA="522f3b"
const ROSE="f98488"
const PEACH="ffac50"
const MINT="43bcac"
const BLUE="83cced"
const LILAC="9e8ad9"
const GOLD="ffcc50"
const FUR=[MILK,PEACH,"c58b69",MILK]
const COAT=[MINT,"49799e",LILAC,"ba5266"]
var original=[]
var parts=[]
var eyes=[]
var mouths=[]
var colors={}
var sphere=SphereMesh.new()
var active=false
var kind=0


func _init():
	sphere.radial_segments=32
	sphere.rings=18

func cover(root):
	for m in root.find_children("*","GeometryInstance3D",true,false):
		if m.visible: original.append(m)

func wear(on):
	active=on
	for m in original: m.visible=not on
	for m in parts: m.visible=on
	for pair in links: pair[0].mesh=null if on else pair[1]

func pivot(parent,pos=Vector3.ZERO):
	var n=Node3D.new()
	parent.add_child(n)
	n.position=pos
	parts.append(n)
	return n

func fabric(hex):
	if not colors.has(hex):
		var mat=ShaderMaterial.new()
		mat.shader=preload("res://office/plush.gdshader")
		mat.set_shader_parameter("dye",Color(hex))
		mat.set_shader_parameter("button",hex==TEA)
		colors[hex]=mat
	return colors[hex]

func puff(parent,at,dim,color,z_angle=0.):
	var m=MeshInstance3D.new()
	parent.add_child(m)
	m.mesh=sphere
	m.position=at
	m.scale=dim
	m.rotation.z=z_angle
	m.material_override=fabric(color)
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m

func floret(parent,at,r=1.):
	var p=pivot(parent,at)
	p.scale=Vector3.ONE*r
	for i in 5:
		var a=TAU*i/5.
		puff(p,Vector3(sin(a)*.04,cos(a)*.04,0),Vector3(.054,.086,.035),MILK,-a)
	puff(p,Vector3(0,0,.022),Vector3(.063,.063,.037),GOLD)

func star(parent,at,r):
	var p=pivot(parent,at)
	p.scale=Vector3.ONE*r
	puff(p,Vector3.ZERO,Vector3(.135,.132,.076),GOLD)
	for i in 5:
		var a=i*TAU/5.
		puff(p,Vector3(sin(a)*.058,cos(a)*.058,0),Vector3(.061,.099,.056),GOLD,-a)
	puff(p,Vector3(-.021,.02,.034),Vector3(.027,.018,.011),MILK)

func paw(parent,at,r=1.):
	var p=pivot(parent,at)
	p.scale=Vector3.ONE*r
	puff(p,Vector3.ZERO,Vector3(.214,.215,.168),FUR[kind])
	puff(p,Vector3(0,-.016,.078),Vector3(.098,.078,.025),ROSE)
	for i in [-1,0,1]:
		var y=.076-.018*abs(i)
		puff(p,Vector3(i*.061,y,0),Vector3(.095,.105,.124),FUR[kind])
		puff(p,Vector3(i*.059,y,.06),Vector3(.04,.041,.016),ROSE)
	return p

func face(parent,at=Vector3.ZERO):
	var p=pivot(parent,at)
	var fur=FUR[kind]
	puff(p,Vector3(0,-.014,0),Vector3(.704,.594,.533),fur)
	for s in [-1,1]:
		if kind==0:
			var ear=pivot(p,Vector3(s*.145,.192,-.039))
			ear.rotation.z=-s*(.33 if s==1 else .17)
			puff(ear,Vector3(0,.152,0),Vector3(.163,.414,.123),MILK)
			puff(ear,Vector3(0,.16,.034),Vector3(.098,.318,.068),"ffafae")
		elif kind==1:
			var ear=pivot(p,Vector3(.191*s,.168,-.018))
			ear.rotation.z=-.39*s
			for i in 7:
				var r=1.-i*.115
				puff(ear,Vector3(0,.029*i,0),Vector3(.241*r,.138*r,.166*r),PEACH)
				puff(ear,Vector3(0,.022*i,.052),Vector3(.139*r,.104*r,.092*r),ROSE)
			for i in 2:
				puff(p,Vector3(s*.293,.047-i*.071,.11),Vector3(.044,.054,.125),"cc692e",.13*s)
		else:
			puff(p,Vector3(s*.26,.16,-.022),Vector3(.183,.192,.147),"463447" if kind==3 else fur)
			puff(p,Vector3(s*.26,.16,.026),Vector3(.116,.119,.082),"97544d")
		# Glazed button eyes with two sewn-in highlights.
		if kind==3: puff(p,Vector3(s*.138,.009,.234),Vector3(.159,.142,.054),"453848",.49*s).rotation.y=.32*s
		var eye=pivot(p,Vector3(s*.132,.011,.249))
		eye.rotation.y=s*.3
		puff(eye,Vector3.ZERO,Vector3(.065,.083,.038),TEA)
		puff(eye,Vector3(-.01,.015,.018),Vector3.ONE*.021,"ffffff")
		puff(eye,Vector3(.012,-.015,.018),Vector3.ONE*.009,MILK)
		eyes.append(eye)
		puff(p,Vector3(.196*s,-.059,.221),Vector3(.087,.042,.021),"ff9795",s*.16).rotation.y=.45*s
		puff(p,Vector3(.044*s,-.065,.255),Vector3(.136,.104,.07),MILK)
		puff(p,Vector3(.021*s,-.076,.286),Vector3(.044,.011,.011),TEA,.38*s)
		if kind in [1,2]:
			for j in 2:
				puff(p,Vector3(.249*s,-.081-.039*j,.166),Vector3(.147,.009,.012),MILK,.15*s*(1-j*2))
	puff(p,Vector3(0,-.046,.288),Vector3(.049,.035,.025),TEA if kind==2 else "a85359")
	var mouth=pivot(p,Vector3(0,-.092,.27))
	puff(mouth,Vector3.ZERO,Vector3(.049,.055,.019),TEA)
	puff(mouth,Vector3(0,-.014,.008),Vector3(.032,.019,.008),ROSE)
	mouths.append(mouth)
	if kind==0:
		var hat=pivot(p,Vector3(0,.227,.072))
		hat.rotation.z=-.14
		puff(hat,Vector3.ZERO,Vector3(.371,.129,.305),MINT)
		puff(hat,Vector3(0,-.036,.098),Vector3(.406,.033,.232),"29797f")
		star(hat,Vector3(0,.009,.149),.52)
	elif kind==1:
		for i in [-1,0,1]:
			puff(p,Vector3(.063*i,.188,.164),Vector3(.039,.126,.049),"cd6737",.22*i).rotation.x=-.64
		floret(p,Vector3(.222,.191,.136),1.12)
	elif kind==3:
		var cap=pivot(p,Vector3(.03,.242,.04))
		cap.rotation.z=-.18
		puff(cap,Vector3.ZERO,Vector3(.483,.167,.369),"374863")
		puff(cap,Vector3(0,-.012,.01),Vector3(.479,.044,.37),GOLD)
		puff(cap,Vector3(0,-.052,.112),Vector3(.426,.039,.307),"27344e")
		star(cap,Vector3(0,.018,.182),.67)
	else:
		var cap=pivot(p,Vector3(-.064,.228,0))
		cap.rotation.z=.21
		puff(cap,Vector3.ZERO,Vector3(.445,.104,.342),MILK)
		puff(cap,Vector3(0,.058,0),Vector3(.402,.145,.294),BLUE)
		for i in 4:
			puff(cap,Vector3(.084*float(i)-.116,.127,.039),Vector3.ONE*(.11+.034*sin(i)),MILK)
		star(cap,Vector3(.045,.039,.158),.57)
	return p

func suit(parent,at):
	var p=pivot(parent,at)
	puff(p,Vector3(0,-.065,0),Vector3(.667,.804,.55),COAT[kind])
	puff(p,Vector3(0,-.099,.172),Vector3(.468,.552,.249),MILK)
	puff(p,Vector3(0,.182,0),Vector3(.699,.172,.568),[GOLD,ROSE,BLUE,"354966"][kind])
	for s in [-1,1]:
		puff(p,Vector3(.082*s,.123,.272),Vector3(.178,.119,.085),[GOLD,ROSE,BLUE,"354966"][kind],.4*s)
	star(p,Vector3(0,.122,.318),.62)
	puff(p,Vector3(0,-.205,.271),Vector3(.292,.167,.085),COAT[kind])
	floret(p,Vector3(.054,-.192,.315),.51)
	puff(p,Vector3(0,-.222,-.247),Vector3.ONE*.25,FUR[kind])
	return p

func keeper(actor):
	kind=0
	cover(actor.body)
	suit(actor.trunk,Vector3(0,.249,0)).scale=Vector3(1.09,1.08,1.13)
	var head=face(actor.skull,Vector3(0,-.056,.086))
	head.rotation.x=1.02
	head.scale=Vector3(1.16,.953,1.16)
	for row in actor.joints:
		var h=.481 if row[0]==1 else .39
		for i in [1,2,3,4]:
			var piece=pivot(row[i])
			var l=h if i<3 else .445
			puff(piece,Vector3(0,-l*.5,0),Vector3(.246,l+.198,.239),MINT if i<3 else MILK)
			if i==2:
				puff(piece,Vector3(0,-l+.078,0),Vector3(.223,.098,.225),GOLD)
				paw(piece,Vector3(0,-l,0),1.22).rotation.x=PI
			if i==4:
				puff(piece,Vector3(0,-.388,.048),Vector3(.245,.204,.354),"f4a746")
				puff(piece,Vector3(0,-.45,.05),Vector3(.248,.084,.354),MILK)

# Keep the animated pivot for the padded limb. Detach only its original mesh
# so Godot can unpair the old lights even when leaving in costume.
var links=[]
func link(m,color,width):
	links.append([m,m.mesh])
	original.erase(m)
	var child=pivot(m)
	puff(child,Vector3.ZERO,Vector3(width,1.08,width),color)

func window(actor):
	kind=1
	cover(actor.actor)
	suit(actor.upper,Vector3(0,-.135,0))
	face(actor.skull)
	for i in 2:
		for j in 4:
			link(actor.limbs[i][j],PEACH if j<2 else COAT[1],[1.13,1.35,1.32,2.31][j])
		paw(actor.fingers[i],Vector3.ZERO,1.12)
		puff(pivot(actor.shoes[i]),Vector3(0,0,.048),Vector3(.278,.214,.357),MILK)
		puff(pivot(actor.cuffs[i]),Vector3.ZERO,Vector3.ONE*.212,COAT[1])

func mirror(actor):
	kind=2
	cover(actor.body)
	suit(actor.apron,Vector3(0,.022,0))
	face(actor.head,Vector3(0,0,-.184))
	for i in 2:
		link(actor.elbows[i],LILAC,1.54)
		link(actor.wrists[i],BLUE,2.06)
		paw(actor.palms[i],Vector3.ZERO,1.18)
		var leg=pivot(actor.apron,Vector3((i*2-1)*.16,-.588,0))
		puff(leg,Vector3.ZERO,Vector3(.235,.635,.226),FUR[2])
		puff(pivot(actor.boots[i]),Vector3.ZERO,Vector3(1.78,1.37,1.16),BLUE)
	actor.layer(actor.body,2)

func update(t,open):
	for eye in eyes: eye.scale.y=1.-.91*smoothstep(.992,1.,cos(2.29*t))
	for mouth in mouths: mouth.scale.y=.18+.88*open


func cameo(root,id):
	kind=id
	cover(root)
	face(root)
	if kind in [1,3]:
		suit(root,Vector3(0,-.534,-.024))
	if kind in [1,2,3]:
		for side in [-1,1]:
			var hand=paw(root,Vector3(.31*side,-.232 if kind in [1,3] else -.122,.122),.87)
			hand.rotation.z=.19*side
			hand.rotation.y=-.26*side

# Miniature sample displayed on the settings screen.
func sample(parent,id):
	kind=id
	var doll=pivot(parent)
	face(doll,Vector3(0,.32,0))
	suit(doll,Vector3(0,-.202,0)).scale=Vector3.ONE*.87
	for side in [-1,1]:
		paw(doll,Vector3(side*.284,-.129,.13),.87)
		puff(doll,Vector3(side*.134,-.496,.067),Vector3(.23,.197,.294),FUR[kind])
	return doll

const CUES={
	"rail_scream":"cotton_pop","rail_rip":"cotton_call","rail_glass":"cotton_tap",
	"window_catch":"cotton_pop","bath_cry":"cotton_pop","lost":"cotton_pop",
	"window_tap":"cotton_tap","bath_knock":"cotton_tap","garage_horn":"cotton_tap",
	"motor":"cotton_call","relay":"cotton_call","phone":"cotton_call","garage_cart":"cotton_call"
}

func inspector(actor):
	kind=3
	cover(actor.root)
	# Keep the printed ticket and player number readable on the moving wrist.
	for piece in actor.photograph.find_children("*","GeometryInstance3D",true,false):
		original.erase(piece)
	face(actor.head)
	suit(actor.root,Vector3(0,1.215,0)).scale=Vector3.ONE*1.17
	for i in 2:
		link(actor.shoulders[i],COAT[3],1.53)
		link(actor.elbows[i],COAT[3],1.99)
		link(actor.legs[i],"374863",1.61)
		paw(actor.wrists[i],Vector3(0,0,-.056),1.25)
		puff(pivot(actor.feet[i]),Vector3.ZERO,Vector3(1.64,1.4,1.),MILK)

# Low-detail platform passengers keep their individual neck pivots and timing.
func riders(heads):
	for i in heads.size():
		var node=heads[i]
		cover(node)
		var toy=pivot(node)
		var coat=FUR[i%4]
		puff(toy,Vector3.ZERO,Vector3(.531,.456,.433),coat)
		for side in [-1,1]:
			puff(toy,Vector3(side*.161,.182,-.036),Vector3(.131,.165,.113),"48394a" if i%4==3 else coat,-side*.38)
			puff(toy,Vector3(side*.098,.012,.206),Vector3(.052,.071,.028),TEA)
			puff(toy,Vector3(side*.139,-.041,.184),Vector3(.056,.028,.021),ROSE)
		puff(toy,Vector3(0,-.043,.203),Vector3(.148,.089,.056),MILK)
		puff(toy,Vector3(0,-.027,.235),Vector3(.04,.026,.02),TEA)
		var scarf=pivot(node.get_parent())
		node.get_parent().move_child(scarf,0)
		puff(scarf,Vector3(0,1.499,0),Vector3(.586,.142,.422),COAT[i%4])

# Story doubles use the same workwear rig as players. The cap follows
# the animated head, including the final head tilt and the train ticket.
func double_mask(worker,id):
	kind=id
	var pin=BoneAttachment3D.new()
	worker.rig.add_child(pin)
	pin.bone_name="Head"
	face(pin,Vector3(0,.101,.038)).scale=Vector3.ONE*.92
