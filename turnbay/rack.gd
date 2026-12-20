extends "res://wallrain/shell.gd"
## Offline construction only. The slot is offset from the spindle: half a
## revolution exchanges the west and east pairs of *fixed* doors.
const C:=preload("res://turnbay/clutch.gd")
const AX:=Vector3(HALF,0.,0.)
const AZ:=Vector3(0.,0.,HALF)
const PALE:=Color("#d6ccb2")
const RED:=Color("#bf4933")
const GILT:=Color("#ddad5a")
const MOSS:=Color("#356758")
const INK2:=Color("#171f20")
const VELVET:=Color("#6f3427")
const STONE:=Color("#67706c")
const WHITE:=Color("#ffedcc")
const AZURE:=Color("#80c8c1")
const SHEETS:=[Color("#92754d"),Color("#b5956d"),Color("#827458"),Color("#cfb38d"),Color("#a88c5c"),Color("#616d67"),Color("#263e3c")]
var names:Array[String]=[]
var wallets:=0
var hinges:=0
var keys:=0
func joint(parent:Node3D,title:String,at:Vector3,physical:=false)->Node3D:
	var j:Node3D=motor(parent,at) if physical else part(parent,at)
	j.name=title
	names.append(title)
	return j

func band(a:Node3D,at:Vector3,r:float,wire:float,tone:Color,grade:=.52,count:=32,vert:=false,start_angle:=.0,sweep:=TAU)->void:
	for j in count:
		var t:=start_angle+sweep*float(j)/count
		var u:=start_angle+sweep*float(j+1)/count
		var d:=Vector3(cos(t),sin(t) if vert else 0.,0. if vert else sin(t))
		var e:=Vector3(cos(u),sin(u) if vert else 0.,0. if vert else sin(u))
		rod(a,at+d*r,at+e*r,wire,tone,grade)

func screen(body:CollisionObject3D,p:Vector3,dims:Vector3,angle:float,tint:Color,grade:float)->void:
	panel(body,p,dims,tint,grade,Vector3(.0,angle,.0))
	solid(body,p,dims)
	(body.get_child(-1) as CollisionShape3D).rotation.y=angle

func files(a:Node3D,base:Vector3,span:float,side:float,seed0:int,rows:=6,interval:=.156)->void:
	# Flat enamel rails and tied bundles face the walking surface; deep
	# shelf copies sit behind a single simple collision hull.
	var slots:=floori(span/interval)
	for k in rows+1:
		var y:=.22+.443*k
		var rail:=base+Vector3(.0,y,0.)
		panel(a,rail,Vector3(.407,.042,span),TEAL,.473)
		panel(a,rail+Vector3(side*.191,-.034,.0),Vector3(.034,.064,span),STEEL,.48)
		if k==rows:break
		for i in slots:
			var n:=absi((i*37+13*k+seed0*31+i*k*13)%1777)
			if n%19==7 or (i>slots-4 and k==1 and seed0%2==0):continue
			var w:=interval*(.896+float(n%5)*.016)
			var h:=.304+.009*(n%9)
			var p:=base+Vector3(-.027*side+float(n%7)*.005*side,y+h*.5+.021,-span*.5+(i+.5)*span/slots)
			var blue:bool=n%121==0
			var grain:Color=SHEETS[(n/4+seed0+k)%7]
			panel(a,p,Vector3(.324,h,w),VELVET if blue else grain,.636)
			var edge:=p+Vector3(side*.164,.0,.0)
			panel(a,edge+Vector3(.0,.018,.0),Vector3(.009,h*.58,w*.645),PALE,.731)
			if n%2==0:
				panel(a,edge+Vector3(side*.006,.067,.0),Vector3(.008,.025,w*.49),RED if n%3==2 else INK,.617)
				panel(a,edge+Vector3(side*.007,-.049,.0),Vector3(.009,.102,.013),COPPER,.561)
			if n%3==0:panel(a,edge+Vector3(.0,-.104,.0),Vector3(.014,.012,w),CORD,.55)
			wallets+=1
	var posts:=ceili(span/1.29)
	for n in posts+1:
		var pos:=base+Vector3(side*.185,1.549,span*(float(n)/posts-.5))
		panel(a,pos,Vector3(.097,2.841,.056),STEEL,.45)
		for k in rows:panel(a,pos+Vector3(.055*side,-1.186+.443*k,.0),Vector3(.009,.047,.017),INK2,.422)

func drum()->void:
	var turn:=joint(site,"Shelf",Vector3.ZERO,true) as AnimatableBody3D
	var radius:=4.434
	var shell:=4.766
	var span:=TAU/72.
	var outer:=part(site,Vector3.ZERO)
	for j in 72:
		var t:=(j+.5)*span
		var d:=Vector3(sin(t),0.,cos(t))
		var rot:=Vector3(0.,t,.0)
		var open0:=absf(sin(t))>.167 and absf(sin(t))<.57
		if not open0:
			screen(site,d*shell+Vector3.UP*1.88,Vector3(2.*shell*tan(span*.5)+.014,3.76,.162),t,TEAL,.443)
			for h:float in [.126,2.846]:panel(outer,d*(shell-.084)+Vector3.UP*h,Vector3(.424,.093,.062),STEEL,.488,rot)
		if open0 and sin(t)>0.:continue
		var p:=d*radius
		screen(turn,p+Vector3.UP*1.65,Vector3(2.*radius*tan(span*.5)+.028,3.294,.091),t,MOSS if j%4 else TEAL,.424)
		for h:float in [.217,2.796,3.161]:
			panel(turn,d*(radius+.069)+Vector3.UP*h,Vector3(.403,.084,.064),METAL,.485,rot)
		panel(turn,d*(radius+.069)+Vector3.UP*1.53,Vector3(.026,2.713,.056),INK,.477,rot)
		for k in 5:
			var y:=.518+.504*k
			panel(turn,d*(radius+.057)+Vector3.UP*y,Vector3(.294,.383,.029),STEEL,.442,rot)
			panel(turn,d*(radius+.079)+Vector3.UP*(y+.086),Vector3(.211,.116,.019),BRASS,.547,rot)
			panel(turn,d*(radius+.092)+Vector3.UP*(y+.08),Vector3(.171,.079,.014),BONE,.632,rot)
			panel(turn,d*(radius+.09)+Vector3.UP*(y-.057),Vector3(.156,.028,.047),INK,.55,rot)
		if j in [67,40]:
			var sign0:=d*(radius+.135)+Vector3.UP*1.611
			plaque(turn,sign0,Vector2(.963,.323),"不 通 行","NO ENTRY",.00421,t,Color("#f1a471"))
	for sign0:float in [-1.,1.]:
		var inner:=sign0<0.
		var mid:=.435 if inner else 2.983
		var length0:=8.579 if inner else 6.345
		var lip:=.731 if inner else 2.636
		var plate:=Vector3(mid,1.638,.0)
		panel(turn,plate,Vector3(.17,3.212,length0),TEAL,.429)
		solid(turn,Vector3(lip+sign0*.185,1.6,.0),Vector3(.37,3.22,length0))
		files(turn,Vector3(lip+.193*sign0,.0,.0),length0-.114,-sign0,15 if inner else 17)
		for dx:float in [-1.,1.]:
			var end:=Vector3(lip+sign0*.178,1.589,dx*length0*.502)
			panel(turn,end,Vector3(.425,3.163,.065),MOSS,.476)
			for y:float in [.317,2.839]:panel(turn,end+Vector3(0.,y-1.589,.0),Vector3(.435,.061,.089),BRASS,.527)
	# Behind the outside rail an easy-to-miss wedge leads around the first
	# files. These short jambs close it, and stay inside the envelope.
	for side:float in [-1.,1.]:
		var cover:=Vector3(2.671,1.554,3.398*side)
		block(turn,cover,Vector3(.129,3.11,.528),STEEL,.46)
		panel(turn,Vector3(1.68,2.967,3.52*side),Vector3(1.983,.265,.157),TEAL,.449)
		panel(turn,Vector3(1.68,2.82,3.52*side),Vector3(1.749,.058,.091),LAMP,.96)
	for x:float in [.861,2.492]:
		panel(turn,Vector3(x,.009,0.),Vector3(.052,.015,7.763 if x<1. else 7.034),BRASS,.568)
	panel(turn,Vector3(1.68,3.281,.0),Vector3(2.229,.263,6.494),INK,.337)
	for n in 5:
		var p:=Vector3(1.68,3.113,(n-2)*1.27)
		panel(turn,p,Vector3(2.062,.149,.213),STEEL,.45)
		panel(turn,p-Vector3.UP*.109,Vector3(.792,.068,.115),LAMP,.96)
		if n%2==0:lamp(turn,p-Vector3.UP*.368,1.048,3.544,Color("#ffd399"))
	var hang:=Vector3(.933,2.612,-.341)
	rod(turn,hang,hang+Vector3.UP*.48,.016,BRASS)
	plaque(turn,hang,Vector2(.407,.362),"A-6","",.00343,.0,PALE)
	plaque(turn,hang+Vector3.FORWARD*.119,Vector2(.407,.362),"A-6","",.00343,PI,PALE)
	for height:float in [.029,3.331]:band(turn,Vector3.UP*height,4.563,.082,BRASS,.553,80)
	pipe(turn,Vector3(0.,3.43,0.),8.96,.161,TEAL,Vector3.ZERO,.345)
	pipe(turn,Vector3(0.,3.76,0.),.462,.683,STEEL)
