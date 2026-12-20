extends "res://wallrain/shell.gd"
## Authoring kit only. Body position stays separate from its hand-operated bar.
const C=preload("res://afterheat/level.gd")
const AX=Vector3(0.,0.,PI*.5)
const AZ=Vector3(PI*.5,0.,0.)
const DUST=Color("#b5aa8d")
const PEARL=Color("#ece1ca")
const FOG=Color("#96bcc2")
const PALE=Color("#6dd2ba")
const SHADOW=Color("#17262a")
const AGED=Color("#57564f")
const GREEN=Color("#34534e")
const MAIL=Color("#28464b")
const CREAM=Color("#e5cf9d")
const RUST=Color("#995434")
const TAPE=Color("#c04029")
const CASE=Color("#343538")
const BROWN=Color("#402d21")
const INSET=Color("#282021")
const INERT:=.696 # static trim, outside contact and moving-key ranges
const CONTACT:=.646
const HEATER:=.681
const PILOT:=.871
const WELL:=.862
const FLUOR:=.989
const CLEAR:=.968
const SEAL:=.948
const DETENT:=.916
const HEIGHT:=3.86
var names:Array[String]=[]
var tubes:=0
var boards:=0
var room_lamps:=0
var lineplates:=0

func bracket(parent:Node3D,tag:String,pos:Vector3,moving:=false)->Node3D:
	var root0:Node3D=motor(parent,pos) if moving else part(parent,pos)
	names.append(tag)
	root0.name=tag
	return root0

func hoop(body:Node3D,p:Vector3,r:float,d:float,tint:Color,grade:=.52,n:=20)->void:
	for i in n:
		var a:=float(i)/n*TAU
		var b:=float(i+1)/n*TAU
		rod(body,p+r*Vector3(cos(a),sin(a),0.),p+r*Vector3(cos(b),sin(b),0.),d,tint,grade)

func line(body:Node3D,p:Vector3,size:float=.052)->void:
	# An inactive socket strip, capped in grey rubber with three old status lenses.
	for i in 8:
		var q:=p+Vector3.RIGHT*((i-3.5)*.093)
		pipe(body,q,size,.039,BRASS if i%3 else METAL,AZ,.543)
		pipe(body,q+Vector3.BACK*.022,size*.646,.022,INK,AZ,.432)
		if i in [1,6]:pipe(body,q+Vector3.UP*.039,size*.374,.019,TAPE if i==1 else PEARL,AZ,INERT)
	boards+=1

func coil(parent:Node3D,a:Vector3,b:Vector3,slack:float,d:float,c:Color,count:=9)->void:
	var before:=a
	for j in count:
		var q:=(j+1.)/count
		var sag:=a.lerp(b,q)+Vector3(.0,-slack*sin(q*PI),.121*sin(PI*q))
		rod(parent,before,sag,d,c,.41)
		before=sag

func handset(parent:Node3D,p:Vector3,span:float=.72)->void:
	# Solid Bakelite bridge, squared outer shell, brass microphone grille.
	for row in 3:
		panel(parent,p+Vector3.UP*(.015+row*.037),Vector3(span*(.943-.063*row),.044,.108-.012*row),INSET,.428)
	for s:float in [-1.,1.]:
		var q:=p+Vector3.RIGHT*(span*.421*s)
		rod(parent,q+Vector3.UP*.067,q-Vector3.UP*.045+Vector3.RIGHT*(s*.066),.109,BROWN,.43)
		pipe(parent,q+Vector3(.038*s,-.043,.0),.177,.123,INSET,Vector3(0.,0.,s*.376),.412)
		pipe(parent,q+Vector3(.064*s,-.114,.0),.184,.037,BRASS,Vector3(0.,0.,s*.376),.537)
		pipe(parent,q+Vector3(.073*s,-.135,.0),.139,.023,INK,Vector3(0.,0.,s*.376),.462)

func end_gear(body:Node3D,p:Vector3,n:int)->void:
	# Manual switchboard at desk height. Jack spacing repeated, patch leads staggered.
	panel(body,p,Vector3(1.118,1.91,.388),GREEN,.339)
	panel(body,p+Vector3(.0,.022,.2),Vector3(.975,1.707,.043),SHADOW,.362)
	panel(body,p+Vector3(.0,.709,.227),Vector3(.835,.162,.036),DUST,.551)
	for r in 4:
		var q:=p+Vector3(0.,.478-r*.212,.231)
		panel(body,q-Vector3.UP*.064,Vector3(.891,.055,.021),BRASS,.546)
		line(body,q+Vector3.BACK*.019)
	for k in 3:
		var u:=(n*3+k*5)%8
		var m:=p+Vector3((u-3.5)*.093,.478-((k+n)%4)*.212,.283)
		pipe(body,m,.062,.085,BRASS,AZ,.523)
		var s:=p+Vector3(((u+2)%8-3.5)*.093,-.518,.281)
		coil(body,m,s,.362+.087*k,.021,[BOOK_RED,CORD,RUBBER][k],9)
		pipe(body,s,.062,.082,BRASS,AZ,.524)
	panel(body,p+Vector3(.0,-.709,.226),Vector3(.884,.044,.041),COPPER,.554)

const BOOK_RED=Color("#863c2c")

func register_bar(parent:Node3D,k:int)->void:
	var base:Vector3=C.LEVELS[k]
	var lane:=C.sample(k)
	var gate:=bracket(parent,"Shutter"+str(k),base,true) as AnimatableBody3D
	var plate:=bracket(gate,"Handle"+str(k),Vector3(.0,C.BAR,.189))
	solid(gate,Vector3(.0,1.319,.0),Vector3(C.WIDTH*2.,2.638,.143))
	solid(gate,Vector3(.0,C.BAR,.158),Vector3(1.806,.514,.163))
	panel(gate,Vector3(.0,1.321,.0),Vector3(C.WIDTH*2.,2.639,.14),MAIL,.338)
	for s:float in [-1.,1.]:
		panel(gate,Vector3(s*1.072,1.307,.064),Vector3(.132,2.614,.077),INK,.359)
		panel(gate,Vector3(s*.974,1.311,.098),Vector3(.043,2.622,.028),BRASS,.521)
		panel(gate,Vector3(s*.402,1.974,.076),Vector3(.763,.676,.037),STEEL,.342)
		for u in 5:
			panel(gate,Vector3(s*.402,1.752+.105*u,.112),Vector3(.652,.044,.041),RUBBER,.431,Vector3(-.322,.0,.0))
		for y:float in [.172,.839,1.575,2.43]:
			pipe(gate,Vector3(1.07*s,y,.121),.037,.036,METAL,AZ)
	panel(gate,Vector3(0.,.525,.08),Vector3(1.824,.791,.063),SHADOW,.37)
	panel(gate,Vector3(0.,.529,.119),Vector3(1.774,.733,.028),TEAL,.375)
	panel(gate,Vector3(0.,.078,.0),Vector3(2.334,.142,.181),AGED,.519)
	panel(gate,Vector3(0.,.092,.095),Vector3(2.27,.044,.02),YELLOW,.581)
	for k0 in 2:
		var t:=-1.+2.*k0
		for j in 5:
			panel(gate,Vector3(t*(.156+.129*j),.089,.112),Vector3(.061,.064,.021),INK,.44,Vector3(0.,.0,-.447))
	# The push surfaces are intentionally identical until the viewer is raised.
	panel(gate,Vector3(0.,1.219,.109),Vector3(1.893,.609,.063),BROWN,.44)
	panel(plate,Vector3(.0,.0,.0),Vector3(1.812,.527,.088),BRASS,.547)
	panel(plate,Vector3(.0,.0,.047),Vector3(1.667,.451,.027),INSET,CONTACT if lane else HEATER)
	for side:float in [-1.,1.]:
		panel(plate,Vector3(.881*side,.0,.031),Vector3(.122,.484,.056),AGED,.337)
		pipe(plate,Vector3(.881*side,.0,.072),.067,.033,DUST,AZ,.527)
		for h:float in [-.199,.199]:
			pipe(plate,Vector3(.883*side,h,.065),.037,.016,BRASS,AZ)
		for p0 in 2:
			panel(plate,Vector3((.724-p0*.044)*side,.0,.064),Vector3(.011,.214,.012),DUST,.573)
	for t:float in [-1.,1.]:
		var edge:=base+Vector3((C.WIDTH+.084)*t,1.321,.0)
		panel(parent,edge,Vector3(.157,2.641,.526),MAIL,.324)
		panel(parent,edge+Vector3(0.,.0,.261),Vector3(.138,2.63,.086),INK,.356)
		panel(parent,edge+Vector3(0.,.08,.297),Vector3(.058,1.879,.04),COPPER, .782+k*.013)
		for r in 5:
			pipe(parent,edge+Vector3(.0,.978-r*.457,.328),.037,.023,BRASS,AZ)
	var b:=base+Vector3(.0,2.761,.015)
	block(site,b+Vector3.UP*.498,Vector3(2.332,1.241,.382),AGED,.287)
	panel(parent,b,Vector3(2.712,.312,.632),SHADOW,.31)
	for n in 4:panel(parent,b+Vector3(0.,.098-.057*n,.324),Vector3(2.561,.016,.025),METAL,.548)
	var titles:=["样   板　／　停 用","甲     1","甲     2","乙     1","乙     2"]
	var subs:=["CLOSED  /  SAMPLE","A     1","A     2","B     1","B     2"]
	plaque(parent,base+Vector3(.0,3.191,.231),Vector2(2.354,.458),titles[k],subs[k],.00557,.0,CREAM)
	label3(gate,Vector3(.0,1.565,.129),"推  杆","PRESS",.00314,.0,PEARL)
	for j in 2:panel(parent,base+Vector3(.0,.008,.397+.096*j),Vector3(2.225,.012,.044),BRASS,.55)
	var a:=base+Vector3(.0,.006,1.371)
	for t:float in [-1.,1.]:
		panel(parent,a+Vector3(.197*t,.0,.0),Vector3(.137,.009,.323),CREAM,INERT,Vector3(0.,-t*.157,.0))
		panel(parent,a+Vector3(.161*t,.0,.246),Vector3(.117,.009,.092),CREAM,INERT)
	lineplates+=1

func dead_end(p:Vector3,s:float)->void:
	var upper:=p+Vector3.UP*2.941
	plaque(site,upper,Vector2(3.099,.468),"回 风 间　／　原 门 返 回","FAN ROOM   /   BACK OUT",.00544,.0,CREAM)
	var q:=p+Vector3.UP*1.619
	panel(site,q,Vector3(2.88,1.989,.253),GREEN,.349)
	pipe(site,q+Vector3.BACK*.13,1.834,.054,SHADOW,AZ,.442)
	for n in 7:
		var a:=n*TAU/7.+s
		panel(site,q+Vector3(.452*cos(a),.452*sin(a),.177),Vector3(.737,.292,.048),STEEL,.522,Vector3(0.,0.,a+.409))
	for n in 5:hoop(site,q+Vector3.BACK*.236,.227+n*.163,.036,METAL,.556,18)
	for i in 5:
		var a:=i*PI/5.
		rod(site,q+Vector3(cos(a),sin(a),.236)*.907,q+Vector3(-cos(a),-sin(a),.236)*.907,.04,INK,.377)
	pipe(site,q+Vector3.BACK*.267,.341,.079,AGED,AZ,.517)
	for side:float in [-1.,1.]:
		for j in 7:panel(site,q+Vector3(1.196*side,-.729+.214*j,.147),Vector3(.279,.046,.052),INK,.42)
	block(site,p+Vector3(.0,.285,.0),Vector3(3.047,.57,.63),STEEL,.365)
	for i in 10:panel(site,p+Vector3(i*.231-1.161,.281,.32),Vector3(.11,.331,.038),YELLOW if i%2 else INK,.592,Vector3(.0,.0,.292))
