extends "res://dialtone/forms.gd"
## Offline fabrication of the public address training floor. Dimensions in metres.
const INK:=Color("#13181a")
const ASH:=Color("#c7bf9c")
const WALNUT:=Color("#8c4931")
const FELT:=Color("#334949")
const CLOTH:=Color("#465a59")
const HIDE:=Color("#743f32")
const VU:=Color("#fae2ac")
const AUBURN:=Color("#8d2f21")
const PALE:=Color("#ebeee1")
const VERD:=Color("#679d91")
const ARM:=Color("#e96c37")
const MUTE:=Color("#1c2a30")
const FLOOR:=Color("#505c58")
const KEY:=Color("#e3af79")
const W:=9.92
const D:=-26.62
const WIDTH:=3.342
const HELM:=.474

func xyz(x:float,y:float,z:float,w:float,h:float,d:float,c:Color,f:=.334)->void:
	plate(root,Vector3(x,y,z),Vector3(w,h,d),c,f)

func skin(p:Vector3,s:Vector3,c:Color,f:=.334)->void:
	plate(root,p,s,c,f)

func box(p:Vector3,s:Vector3,c:Color,f:=.334)->void:
	block(root,p,s,c,f)

func mark(o:Node3D,p:Vector3,zh:String,en:String,px:float,tint:=PAPER,outline:=2,ang:=Vector3.ZERO)->void:
	var text:=Label3D.new()
	o.add_child(text)
	text.modulate=tint
	text.position=p
	text.font_size=52
	text.rotation=ang
	text.pixel_size=px
	text.double_sided=false
	text.outline_size=outline
	text.set_meta("sign",[zh,en,px])
	labels+=1

func bolt(p:Vector3,d:=.033)->void:
	tube(root,p,d,.015,TIN,AZ,.517)
	skin(p+Vector3.BACK*.009,Vector3(d*.75,.006,.004),INK)

func band(at:Vector3,index:int,size:float,lit:bool)->void:
	var n:=3 if index==0 else 1
	var w:=size/n
	var dy:=size*.186
	var c:=VU if lit else INK
	for i in n:
		var p:=at+Vector3((float(i)-.5*(n-1))*w,.0,.0)
		skin(p,Vector3(w*.79 if n>1 else size,dy,.018),c,.933 if lit else .46)
		if n==3:
			skin(p+Vector3.BACK*.011,Vector3(w*.488,dy*.41,.009),INK if lit else VU,.416 if lit else .829)

func meter(i:int,j:int,pos:Vector3)->void:
	# The two printed target arcs are permanently part of the meter. In monochrome
	# the thick sector and two end stops remain distinct from the fine graduations.
	skin(pos+Vector3(.0,.191,.0),Vector3(.958,.659,.051),INK,.421)
	skin(pos+Vector3(.0,.191,.033),Vector3(.914,.619,.026),TIN,.51)
	skin(pos+Vector3(.0,.191,.056),Vector3(.883,.589,.026),VU,.884)
	band(pos+Vector3(.0,.642,.038),j,.482,true)
	for k in 21:
		var a:=lerpf(.888,-.888,k/20.)
		var heading:=Vector3(-sin(a),cos(a),.0)
		var r:=.377 if k%5==0 else .411
		var target:bool=(i==j and k>=18) or (i!=j and k<=2)
		plate(root,pos+heading*((r+.452)*.5)+Vector3.BACK*.077,Vector3(.017 if k%5==0 else .009,.452-r,.012),INK,.351,Vector3(.0,.0,a))
		if target:
			plate(root,pos+heading*.455+Vector3.BACK*.082,Vector3(.053,.063,.012),INK,.442,Vector3(.0,.0,a))
	# Lined throat and pivot, with a dark balance arm and a tapering orange pointer.
	var limb:=part(root,"Needle%d%d"%[i,j],pos+Vector3.BACK*.103)
	plate(limb,Vector3(.0,.184,.0),Vector3(.027,.448,.013),INK,.399)
	plate(limb,Vector3(.0,.29,.008),Vector3(.012,.221,.009),AUBURN,.65)
	tube(root,pos+Vector3.BACK*.12,.098,.03,INK,AZ)
	tube(root,pos+Vector3.BACK*.139,.045,.011,BRASS,AZ)
	for sign0:float in [-1.,1.]:
		bolt(pos+Vector3(.404*sign0,-.063,.081))
	# A solid notch at the bottom repeats high or low in the same place.
	var side:=1. if i==j else -1.
	
	skin(pos+Vector3(.301*side,.054,.072),Vector3(.143,.023,.012),INK,.441)
	if i==j:skin(pos+Vector3(.301*side,.054,.073),Vector3(.026,.138,.012),INK,.441)

func wheel(i:int,centre:Vector3)->void:
	tube(root,centre,.686,.059,MUTE,AZ)
	tube(root,centre+Vector3.BACK*.033,.574,.027,TIN,AZ,.446)
	tube(root,centre+Vector3.BACK*.047,.538,.033,INK,AZ,.493)
	for k in range(-2,3):
		var a:=-k*HELM
		var e:=Vector3(-sin(a),cos(a),.0)
		plate(root,centre+e*.341+Vector3.BACK*.072,Vector3(.041,.106,.021),VU,.871,Vector3(.0,.0,a))
		plate(root,centre+e*.402+Vector3.BACK*.069,Vector3(.082,.019,.026),TIN,.526,Vector3(.0,.0,a))
	var axle:=part(root,"Dial%d"%i,centre+Vector3.BACK*.093)
	tube(axle,Vector3.ZERO,.411,.131,INK,AZ,.525)
	tube(axle,Vector3.BACK*.071,.343,.048,KIT,AZ,.49)
	tube(axle,Vector3.BACK*.095,.307,.017,MUTE,AZ,.52)
	for k in 19:
		var a:=k*TAU/19.
		var v:=Vector3(cos(a),sin(a),.0)
		plate(axle,v*.202+Vector3.BACK*.034,Vector3(.019,.024,.084),SMOKE,.513,Vector3(.0,.0,a))
	plate(axle,Vector3(.0,.099,.101),Vector3(.074,.359,.069),INK,.42)
	plate(axle,Vector3(.0,.121,.137),Vector3(.043,.306,.012),PALE,.964)
	plate(axle,Vector3(.0,.238,.144),Vector3(.058,.083,.015),ARM,.974)
	plate(axle,Vector3(.0,.273,.148),Vector3(.015,.036,.017),VU,.991)

func receiver(i:int)->void:
	var p:Vector3=R.Rx[i]
	# Sheet steel stand, timber cheeks, enamel face. Single solid plinth for the
	# controls; a low shelf keeps the near plane out of the dial at walking speed.
	box(p+Vector3(.0,-.261,-.37),Vector3(WIDTH,2.278,.74),FELT,.326)
	box(p+Vector3(.0,-.735,.26),Vector3(WIDTH+.063,.115,.556),WALNUT,.251)
	skin(p+Vector3(.0,-.03,.031),Vector3(WIDTH-.095,1.196,.044),INK,.421)
	skin(p+Vector3(.0,-.03,.06),Vector3(WIDTH-.165,1.137,.033),MUTE,.374)
	skin(p+Vector3(.0,-.527,.086),Vector3(WIDTH-.189,.034,.032),TIN,.437)
	skin(p+Vector3(.0,.488,.086),Vector3(WIDTH-.19,.025,.032),TIN,.553)
	for side:float in [-1.,1.]:
		skin(p+Vector3(side*1.636,-.092,.079),Vector3(.119,1.7,.18),WALNUT,.255)
		bolt(p+Vector3(side*1.636,.68,.178),.047)
		for y in 8:skin(p+Vector3(side*1.517,-.327+.09*y,.082),Vector3(.081,.032,.018),INK,.362)
		var j:=(0 if side<.0 else 1)
		meter(i,j,p+Vector3(side*.924,-.373,.091))
	wheel(i,p+Vector3(.0,-.104,.091))
	for k in 12:
		var x:=(k-5.5)*.229
		skin(p+Vector3(x,-1.01,.004),Vector3(.149,.338,.043),INK,.323)
		skin(p+Vector3(x,-1.02,.029),Vector3(.012,.291,.015),TIN,.469)
	plaque(root,p+Vector3(.0,.677,.048),Vector2(3.05,.332),"甲台    只留断音" if i==0 else "乙台    只留连音","A    KEEP THE GAPS" if i==0 else "B    KEEP THE BAND",.00345,.0,VU)
	mark(root,p+Vector3(.0,-.568,.137),"两针入粗线","BOTH NEEDLES IN BOLD",.00177,PALE)
	# When the two needles rest in their ink sectors a stamped match tab rises.
	var tag:=part(root,"Pass%d"%i,p+Vector3(.0,.864,-.02))
	plate(tag,Vector3.ZERO,Vector3(1.128,.225,.046),VERD,.841)
	plate(tag,Vector3(.0,.0,.026),Vector3(1.058,.185,.018),INK,.415)
	mark(tag,Vector3(.0,.0,.041),"已分清","ISOLATED",.00254,PALE)
	ambient(root,p+Vector3(.0,1.132,1.311),.995,4.12,Color("#ffe6bf"))

func tag_meter(p:Vector3,j:int)->void:
	skin(p,Vector3(.462,.441,.039),INK,.432)
	skin(p+Vector3.BACK*.023,Vector3(.43,.359,.013),VU,.861)
	var c:=p+Vector3(.0,-.095,.042)
	for k in 9:
		var a:=lerpf(.872,-.872,k/8.)
		var h:=Vector3(-sin(a),cos(a),.0)
		plate(root,c+h*.211,Vector3(.012,.043 if k%2==0 else .023,.008),INK,.437,Vector3(.0,.0,a))
	var limb:=part(root,"Send%d"%j,c+Vector3.BACK*.013)
	plate(limb,Vector3(.0,.088,.0),Vector3(.022,.208,.011),INK,.387)
	tube(root,c+Vector3.BACK*.019,.054,.022,BRASS,AZ)
	band(p+Vector3(.0,.294,.0),j,.338,true)

func speaker(p:Vector3,d:float)->void:
	tube(root,p,d,.059,BRASS,AZ,.525)
	tube(root,p+Vector3.BACK*.034,d*.91,.036,INK,AZ,.447)
	tube(root,p+Vector3.BACK*.049,d*.71,.026,MUTE,AZ,.657)
	tube(root,p+Vector3.BACK*.066,d*.38,.025,INK,AZ,.445)
	for i in range(-5,6):
		var y:=float(i)*d*.071
		skin(p+Vector3(.0,y,.092),Vector3(sqrt(d*d*.188-y*y)*2.,.021,.015),SMOKE,.531)
	
func terminal()->void:
	# Left: the powered send deck. Right: a repeat booth deliberately not plugged in.
	var p:=R.MID
	box(p+Vector3(.0,-.252,-.456),Vector3(3.784,2.318,.912),FELT,.426)
	box(p+Vector3(.0,-.783,.296),Vector3(3.814,.132,.594),WALNUT,.246)
	for side:float in [-1.,1.]:
		var c:=p+Vector3(side*.931,.01,.016)
		skin(c,Vector3(1.797,1.627,.096),WALNUT,.259)
		skin(c+Vector3.BACK*.066,Vector3(1.702,1.522,.044),MUTE,.428)
		for d:float in [-1.,1.]:
			for y:float in [-1.,1.]:
				bolt(c+Vector3(.786*d,y*.699,.098),.04)
	var l:=p+Vector3(-.934,.0,.157)
	for i in 2:tag_meter(l+Vector3((i-.5)*.544,.08,.0),i)
	skin(l+Vector3(.0,.581,.0),Vector3(1.436,.269,.038),INK,.444)
	mark(root,l+Vector3(.0,.581,.022),"两路发送","BOTH SENDS",.00329,PALE)
	for side:float in [-1.,1.]:
		skin(l+Vector3(.469*side,-.388,.027),Vector3(.207,.377,.052),TIN,.54)
		tube(root,l+Vector3(.468*side,-.358,.082),.146,.129,INK,AX)
		skin(l+Vector3(.521*side,-.355,.165),Vector3(.184,.421,.048),INK,.474)
	var lever:=part(root,"Disconnect",l+Vector3(.0,-.366,.14))
	for side:float in [-1.,1.]:
		rod(lever,Vector3(side*.424,.0,.0),Vector3(side*.424,.0,.265),.063,TIN)
	tube(lever,Vector3(.0,.0,.278),.114,.984,ARM,AX,.693)
	var ctl:=part(root,"Silence",l+Vector3(.0,.568,.036))
	plate(ctl,Vector3.ZERO,Vector3(1.476,.267,.029),PALE,.963)
	mark(ctl,Vector3(.0,.0,.022),"两路停送","SENDS OFF",.00352,INK,0)
	# The speaker and black power socket are on the same machine immediately
	# beneath the flap. The unwired plug has exposed parallel brass blades.
	speaker(R.FLAG+Vector3(-.055,-.197,.055),.538)
	var port:=R.SOCKET+Vector3.BACK*.037
	skin(port,Vector3(.461,.369,.063),ASH,.843)
	skin(port+Vector3.BACK*.036,Vector3(.411,.321,.018),INK,.371)
	for sign0:float in [-1.,1.]:
		skin(port+Vector3(sign0*.081,.0,.05),Vector3(.047,.162,.029),WARM,.924)
		skin(port+Vector3(sign0*.081,.0,.068),Vector3(.031,.144,.016),INK,.411)
	var plug:=R.PLUG+Vector3(.015,-.194,.07)
	skin(plug,Vector3(.337,.192,.128),YELLOW,.897)
	for sign0:float in [-1.,1.]:
		skin(plug+Vector3(sign0*.081,.142,.0),Vector3(.045,.143,.043),BONE,.969)
		skin(plug+Vector3(sign0*.112,-.003,.071),Vector3(.021,.101,.017),MUTE,.471)
	# Thick cable goes down to the return jack, not into the wall socket.
	var cable:=[plug+Vector3(.0,-.046,.0),plug+Vector3(.0,-.10,.448),plug+Vector3(-.128,-.352,.527),plug+Vector3(-.434,-.444,.527),plug+Vector3(-.624,-.37,.515),plug+Vector3(-.78,-.087,.489),plug+Vector3(-.76,.064,-.112)]
	for k in cable.size()-1:rod(root,cable[k],cable[k+1],.057,INK,.65)
	tube(root,cable.back(),.133,.097,TIN,AZ)
	mark(root,port+Vector3(.0,.273,.056),"电源","POWER",.00261,PALE)
	# A horizontal vane, raised toward the listener by an unpowered spindle.
	var hub:=R.FLAG+Vector3(-.034,.18,.161)
	rod(root,hub+Vector3(-.481,.0,.0),hub+Vector3(.481,.0,.0),.063,TIN)
	for side:float in [-1.,1.]:
		skin(hub+Vector3(side*.496,.0,-.075),Vector3(.082,.146,.21),YELLOW,.56)
	var tab:=part(root,"RepeatVane",hub)
	plate(tab,Vector3(.0,.196,.0),Vector3(.897,.394,.051),AUBURN,.751)
	plate(tab,Vector3(.0,.196,.032),Vector3(.85,.346,.021),ARM,.852)
	plate(tab,Vector3(.0,.196,.046),Vector3(.798,.304,.011),INK,.52)
	mark(tab,Vector3(.0,.196,.061),"请跟读","REPEAT",.00394,VU)
	plaque(root,p+Vector3(.0,1.114,.009),Vector2(3.512,.372),"西间    停送后离室","WEST BOOTH     CUT SENDS TO LEAVE",.00345,.0)
	ambient(root,p+Vector3(.0,1.359,1.504),1.254,4.821,Color("#ffe1b6"))

func slide(p:Vector3,i:int)->void:
	# Recess to the right of each doorway catches the moving leaf.
	var leaf:=part(root,"Slide%d"%i,p,1) as AnimatableBody3D
	var sheet:=Vector3(2.553,2.89,.176)
	solid(leaf,Vector3.ZERO,sheet)
	plate(leaf,Vector3.ZERO,sheet,FELT,.323)
	plate(leaf,Vector3(.0,.0,.1),Vector3(2.337,2.646,.044),MUTE,.623)
	for s:float in [-1.,1.]:
		plate(leaf,Vector3(s*.995,.0,.13),Vector3(.026,2.541,.031),BRASS,.569)
	for j in 9:
		plate(leaf,Vector3(.0,-.993+j*.091,.141),Vector3(1.339,.039,.037),INK,.514)
	plate(leaf,Vector3(.0,.17,.14),Vector3(1.54,.433,.036),INK,.335)
	mark(leaf,Vector3(.0,.175,.179),"等两台分清" if i==0 else "等停送","ISOLATE BOTH SETS" if i==0 else "CUT SENDS",.00355)
	for s:float in [-1.,1.]:
		skin(p+Vector3(s*1.289,.0,.146),Vector3(.071,2.893,.135),TIN,.556)
		skin(p+Vector3(s*1.286,.0,.226),Vector3(.035,2.884,.024),KEY,.766)
	var end:=p+Vector3(.0,1.75,.401)
	plaque(root,end,Vector2(2.634,.47),"西练习室" if i==0 else "出口    交班","WEST BOOTH" if i==0 else "EXIT    SIGN OUT",.00499,.0)
	# Fixed cheeks leave a real cavity around the moving panel, not a paper wall.
	var x0:=p.x-1.242
	var x1:=p.x+1.242
	var xn:=W if i==0 else .0
	for s:float in [-1.,1.]:
		box(Vector3((-W+x0)*.5,1.914,p.z+s*.237),Vector3(x0+W,H,.177),CLOTH,.231)
		box(Vector3((xn+x1)*.5,1.914,p.z+s*.237),Vector3(xn-x1,H,.177),CLOTH,.231)
	box(Vector3(p.x,3.344,p.z),Vector3(2.49,.909,.633),FELT,.335)

func chair(p:Vector3,flip:float)->void:
	var underside:=p+Vector3(.0,.416,.0)
	skin(underside,Vector3(.533,.06,.47),INK,.478)
	skin(underside+Vector3.UP*.061,Vector3(.511,.087,.461),HIDE,.634)
	skin(underside+Vector3.UP*.103,Vector3(.472,.013,.429),Color("#995840"),.639)
	skin(p+Vector3(.0,.736,flip*.201),Vector3(.544,.394,.086),WALNUT,.253)
	skin(p+Vector3(.0,.759,flip*.157),Vector3(.497,.323,.068),HIDE,.656)
	for side:float in [-1.,1.]:
		var off:=Vector3(.224*side,.0,.0)
		rod(root,p+off+Vector3(.0,.027,-.209),p+off+Vector3(.0,.027,.209),.043,INK)
		rod(root,p+off+Vector3(.0,.029,.197),p+off+Vector3(.0,.456,.166),.032,TIN)
		rod(root,p+off+Vector3(.0,.029,-.197),p+off+Vector3(.0,.456,-.166),.032,TIN)
		rod(root,p+off+Vector3(.0,.411,flip*.188),p+off+Vector3(.0,.777,flip*.229),.034,SMOKE)
		for z:float in [-.163,.163]:tube(root,p+off+Vector3(.0,.021,z),.075,.042,INK)

func headband(p:Vector3)->void:
	for side:float in [-1.,1.]:
		tube(root,p+Vector3(side*.132,.0,.0),.192,.068,INK,AX)
		tube(root,p+Vector3(side*.17,.0,.0),.156,.018,TIN,AX)
		tube(root,p+Vector3(side*.185,.0,.0),.097,.018,VERD,AX)
	var prev:=p+Vector3(.177,.0,.0)
	for j in range(1,11):
		var a:=j*PI/10.
		var q:=p+Vector3(.177*cos(a),.237*sin(a),.0)
		surface(root,prev,q,Vector2(.027,.063),INK,.415)
		prev=q
	line(root,p+Vector3(-.141,-.066,.0),p+Vector3(-.54,-.105,.117),.016,INK,.329)

func booth(x:float,z:float,j:int)->void:
	var side:=signf(x)
	var p:=Vector3(x,0.,z)
	# Fixed listening bench, headset and a narrow gooseneck.
	skin(p+Vector3(.0,.808,-.371),Vector3(1.766,.083,.708),WALNUT,.241)
	skin(p+Vector3(.0,.746,-.115),Vector3(1.794,.054,.076),TIN,.533)
	for s:float in [-1.,1.]:
		skin(p+Vector3(s*.764,.413,-.386),Vector3(.061,.789,.571),MUTE,.414)
		skin(p+Vector3(s*.843,1.164,-.382),Vector3(.053,.639,.668),FELT,.212)
	var console:=p+Vector3(.0,.931,-.453)
	skin(console,Vector3(.866,.172,.347),MUTE,.425)
	skin(console+Vector3(.0,.012,.181),Vector3(.786,.118,.027),TIN,.431)
	for k in 5:
		tube(root,console+Vector3((k-2)*.115,.009,.203),.066,.05,ARM if k==1 else INK,AZ)
	var mic:=console+Vector3(.0,.419,-.21)
	rod(root,console+Vector3(.0,.079,.0),mic,.023,INK)
	tube(root,mic,.075,.196,TIN,AZ)
	tube(root,mic+Vector3.BACK*.094,.098,.097,INK,AZ)
	if j%3!=1:
		var spot:=p+Vector3(side*-.431,1.226,-.399)
		rod(root,spot+Vector3(.0,-.395,.0),spot+Vector3(.0,.205,.0),.027,TIN)
		headband(spot)
	chair(p+Vector3((j%3-1)*.094,.0,.497),1.)
	# Absorbing septum. The bench and seat have one bounded footprint.
	var rear:=p+Vector3(.0,H*.5,-1.646)
	box(rear,Vector3(3.901,H,.143),FELT,.19)
	for k in 8:
		skin(rear+Vector3((k-3.5)*.453,.345,.091),Vector3(.425,2.604,.047),CLOTH if k%2==0 else FELT,.19)
	solid(root,p+Vector3(.0,.74,-.033),Vector3(1.819,1.48,1.741))
	# Alternating bays are open; a subject may stand next to a chair to retrace.
	if j%2==0:
		window(Vector3(side*5.983,.0,z),3.246)
	else:
		for end:float in [-1.,1.]:
			skin(Vector3(side*5.983,H*.5,z+end*1.543),Vector3(.117,H,.121),TIN,.539)
	for k in 4:
		skin(p+Vector3(.0,3.669,-1.213+k*.774),Vector3(3.679,.073,.699),MUTE,.193)
	var lamp:=p+Vector3(.0,2.841,-.381)
	skin(lamp,Vector3(1.406,.148,.282),INK,.44)
	skin(lamp+Vector3.DOWN*.082,Vector3(1.316,.032,.248),KEY if j%2==0 else VERD,.864 if j%3!=0 else .379)
	for k:float in [-.51,.51]:
		rod(root,lamp+Vector3(k,.0,.0),lamp+Vector3(k,.95,.0),.021,INK)
	if (j+int(x>0))%3==0:ambient(root,lamp+Vector3.DOWN*.202,.71,3.897,WARM if j==0 else AQUA)

func window(p:Vector3,span:float)->void:
	# Tinted, not mirrored. One material for the observation panels; the seal is solid.
	var size:=Vector3(.076,1.589,span-.044)
	var middle:=p+Vector3.UP*1.769
	solid(root,middle,size)
	var pane:=MeshInstance3D.new()
	var glass:=BoxMesh.new()
	glass.size=size
	glass.material=glazing
	root.add_child(pane)
	pane.position=middle
	pane.mesh=glass
	pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	panels+=1
	box(p+Vector3.UP*.504,Vector3(.179,1.008,span),FELT,.217)
	box(p+Vector3.UP*3.186,Vector3(.181,1.287,span),FELT,.217)
	for i:float in [-1.,1.]:
		skin(p+Vector3(.0,1.777,i*(span*.5-.048)),Vector3(.161,1.657,.091),TIN,.474)
		skin(p+Vector3(.0,1.773+i*.756,.0),Vector3(.217,.093,span),TIN,.478)
		skin(p+Vector3(.0,1.78+i*.689,.0),Vector3(.125,.046,span),INK,.451)
	for j in 2:
		var height:=1.186+float(j)*.049
		skin(p+Vector3(.0,height,.0),Vector3(.097,.015,span-.07),ASH,.585)
	for mark0 in range(1,floori(span/.53)):
		skin(p+Vector3(.0,1.281,mark0*.53-span*.5),Vector3(.094,.057,.057),ASH,.563)

func master()->void:
	# The two physically offset filter baffles are also used in the sample math.
	for f:Vector3 in R.FIN:
		var b:=Vector3(.5*(f.x+f.y),1.901,f.z)
		box(b,Vector3(f.y-f.x,3.802,.12),MUTE,.206)
		skin(b+Vector3(.0,.0,.085),Vector3(f.y-f.x-.086,3.683,.069),FELT,.17)
	for i in 2:
		var p:Vector3=R.EMIT[i]
		var pole:=part(root,"Source%d"%i,p)
		pole.rotation.y=PI*.5 if i==1 else -PI*.5
		plate(pole,Vector3(.0,-.161,.0),Vector3(1.069,2.478,.681),INK,.473)
		plate(pole,Vector3(.0,.0,.353),Vector3(.972,1.957,.044),CLOTH,.201)
		for k in 14:
			plate(pole,Vector3(.0,-.774+k*.085,.395),Vector3(.781,.043,.053),INK,.439)
		for k in [-1,1]:
			plate(pole,Vector3(k*.431,.0,.399),Vector3(.031,1.948,.035),TIN,.416)
		var luminous:=part(pole,"SourceTag%d"%i,Vector3(.0,.701,.426))
		var n:=3 if i==0 else 1
		for k in n:
			var v:=Vector3((k-(n-1)*.5)*.24,.0,.0)
			plate(luminous,v,Vector3(.191 if n==3 else .708,.148,.035),VU,.988)
			if n==3:plate(luminous,v+Vector3.BACK*.023,Vector3(.117,.084,.015),INK,.379)
		mark(pole,Vector3(.0,1.251,.359),"断音源" if i==0 else "连音源","BURSTS" if i==0 else "BAND",.00387)
		for k in 3:
			var t:=p+Vector3((k-1)*.066,1.121,.0)
			line(root,t,Vector3(.0,H-.115,-6.91+k*.19),.029,INK,.192)
	ambient(root,Vector3(.0,3.347,-6.9),1.469,5.616,KEY)

var glazing:=StandardMaterial3D.new()
func floorplan()->void:
	glazing.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	glazing.albedo_color=Color(.181,.354,.315,.207)
	glazing.roughness=.185
	glazing.metallic=.236
	glazing.cull_mode=BaseMaterial3D.CULL_BACK
	box(Vector3(.0,-.122,-8.16),Vector3(19.864,.244,37.227),FLOOR,.068)
	box(Vector3(.0,H+.078,-8.16),Vector3(19.86,.156,37.227),MUTE,.193)
	for s:float in [-1.,1.]:
		box(Vector3(s*W,1.914,-8.16),Vector3(.213,H,37.161),CLOTH,.218)
		for z:float in [-21.,-12.,-3.,6.6]:
			skin(Vector3(s*9.768,.53,z),Vector3(.149,1.053,8.994),FELT,.29)
		for i in 5:booth(s*7.91,1.0-i*3.294,i)
		box(Vector3(s*7.916,1.913,2.646),Vector3(3.96,H,.155),FELT,.215)
		box(Vector3(s*7.916,1.913,-15.599),Vector3(3.96,H,5.437),FELT,.215)
		window(Vector3(s*1.819,.0,-6.981),13.377)
		for z:float in [-.216,-13.894]:
			box(Vector3(s*1.819,1.911,z),Vector3(.267,H,.263),TIN,.399)
		for z:float in [1.33,-2.6,-6.7,-10.8,-14.9]:
			skin(Vector3(s*3.984,3.616,z),Vector3(3.882,.358,.226),INK,.438)
			for x:float in [2.33,5.31]:
				skin(Vector3(s*x,3.472,z),Vector3(.097,.111,.482),BRASS,.449)
		for x:float in [2.33,5.31]:
			skin(Vector3(s*x,3.542,-6.813),Vector3(.043,.063,20.141),TIN,.537)
		# A runner between the windows. Discrete steps on the edge catch the eye.
		for x:float in [2.508,5.271]:
			skin(Vector3(s*x,.004,-6.778),Vector3(.047,.008,18.589),ASH,.592)
			for k in 20:skin(Vector3(s*x,.009,2.189-.937*k),Vector3(.182,.009,.031),ASH,.596)
		lamps(root,Vector3(s*3.974,3.173,-2.197),2.087,s<0.,5.949,1.073)
		lamps(root,Vector3(s*3.974,3.178,-9.141),1.95,s>0.,5.974,.911)
	for z:float in [10.27,D]:
		box(Vector3(.0,H*.5,z),Vector3(W*2,H,.193),CLOTH,.213)
	# Sound lock and returns. East is a real return hall. The two clear
	# passages behind the source room meet in front of receiver B.
	box(Vector3(.0,H*.5,-.188),Vector3(3.794,H,.119),FELT,.197)
	box(Vector3(.0,H*.5,-13.803),Vector3(3.794,H,.174),FELT,.197)
	for s:float in [-1.,1.]:
		for k in 7:
			tube(root,Vector3(s*1.148,3.366,-.461+k*.415),.043,1.813,ANCHOR,AX)
	# The corridor between the source classroom and B is the crossover.
	# No missed switch forces a restart; both lateral routes stay passable.
	box(Vector3(-.006,H*.5,-22.244),Vector3(.23,H,8.762),FELT,.191)
	box(Vector3(.0,H*.5,-16.996),Vector3(3.393,H,.206),MUTE,.174)
	skin(Vector3(.0,3.221,-16.867),Vector3(3.312,.518,.054),INK,.42)
	mark(root,Vector3(.0,3.222,-16.823),"岭川市    语训中心","LINGCHUAN   /   VOICE LAB",.00396)
	plaque(root,Vector3(4.197,1.926,-17.511),Vector2(3.217,.424),"东廊    请折返乙台","EAST   /   RETURN TO B",.00382)
	plaque(root,Vector3(-3.49,2.895,3.685),Vector2(2.942,.532),"西廊    乙台","WEST   /   B",.00691)
	plaque(root,Vector3(3.49,2.895,3.685),Vector2(2.942,.532),"东廊    监听","EAST   /   MONITOR",.00691)
	for s:float in [-1.,1.]:
		for k in [-1,1]:
			rod(root,Vector3(s*3.49+1.092*k,3.123,3.685),Vector3(s*3.49+1.092*k,H,3.685),.033,INK)
		for k in 4:
			var ax:=s*(3.217+k*.761)
			chair(Vector3(ax,.0,6.876),1.)
		solid(root,Vector3(s*4.358,.481,6.891),Vector3(2.962,.962,.535))
		for k in 5:
			var z:=3.737+1.479*k
			skin(Vector3(s*9.734,2.268,z),Vector3(.133,2.306,1.364),FELT,.198)
			skin(Vector3(s*9.644,2.268,z),Vector3(.055,2.168,1.204),MUTE,.196)
	for j in 3:
		var p:=Vector3(-1.193,.0,-19.566-j*1.146)
		chair(p,1.)
		solid(root,p+Vector3.UP*.48,Vector3(.545,.96,.567))
	for z in [6.431,-14.552,-20.739]:
		lamps(root,Vector3(-4.21 if z<-18. else .0,3.301,z),2.541,z>-13.,6.924,1.237)
	ambient(root,Vector3(-8.053,2.54,-25.001),1.395,4.619,VERD)
	ambient(root,Vector3(-4.712,2.698,-16.132),.814,5.683,AQUA)
	ambient(root,Vector3(4.418,2.722,-15.418),.787,4.931,KEY)
	# Vertical spine of the end wall leaves a clear sight line to both machines.
	for k in 8:
		skin(Vector3(-4.993+k*.613,1.753,-23.903),Vector3(.572,3.392,.164),MUTE,.184)

func layout()->void:
	floorplan()
	master()
	for i in 2:receiver(i)
	slide(R.PORT,0)
	slide(R.OUT,1)
	terminal()
