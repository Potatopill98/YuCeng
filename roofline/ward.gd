extends "res://wallrain/shell.gd"
## OFFLINE. Set construction in metres. Split static groups for frustum rejection.
const Pathway=preload("res://roofline/trail.gd")
const SW=Color("#e0d2a9")
const RUST=Color("#a16041")
const BLUE=Color("#275660")
const WORN=Color("#699092")
const WEATHER=Color("#a3a291")
const PUDDLE=Color("#52606b")
const SIGNAL=Color("#ffbf60")
const GUM=Color("#1b2631")
const BLUEGREY=Color("#354653")
const PAPER=Color("#f6e6b8")
const MINT=Color("#9ce5db")
const FOG=Color("#7a8387")
const ARC:=Vector3(.0,.0,HALF)
const BAR:=Vector3(HALF,.0,.0)
var group:Node3D
var meshes:=0
var seed0:=RandomNumberGenerator.new()

func named(parent:Node3D,key:String,at:=Vector3.ZERO)->Node3D:
	var n:=part(parent,at)
	n.name=key
	return n

func section(key:String)->void:group=named(site,key)

func box(at:Vector3,size:Vector3,c:Color,k:=.8,hard:=false,rot:=Vector3.ZERO)->void:
	panel(group,at,size,c,k,rot)
	if hard:solid(site,at,size)

func footprint(x1:float,x2:float,z1:float,z2:float,top:float,h:float,c:Color,k:=.1,hard:=true)->void:
	box(Vector3((x1+x2)*.5,top-h*.5,(z1+z2)*.5),Vector3(x2-x1,h,z2-z1),c,k,hard)

func roof(x1:float,x2:float,z1:float,z2:float)->void:
	footprint(x1,x2,z1,z2,.0,.42,PUDDLE)
	footprint(x1-.08,x2+.08,z1-.08,z2+.08,-.35,.21,WEATHER,.2,false)
	footprint(x1+.22,x2-.22,z1+.22,z2-.22,-.54,68.,FOG,.755,false)
	for x in [x1+.124,x2-.124]:
		for z in [z1+.36,z2-.36]:
			pipe(group,Vector3(x,-27.4,z),.18,54.44,BLUEGREY)
			for j in 4:pipe(group,Vector3(x,-.921-j*2.704,z),.22,.091,RUST)

func fence(p:Vector3,q:Vector3,c:=BLUE,solid_bar:=false)->void:
	var dist:=p.distance_to(q)
	var u:=(q-p).abs()
	var thickness:=Vector3(1.,.0,1.)-u/dist
	var mid:=(p+q)*.5
	solid(site,mid+Vector3.UP*.661,u+thickness*.121+Vector3.UP*1.322)
	if solid_bar:
		box(mid+Vector3.UP*.432,u+thickness*.21+Vector3.UP*.864,WEATHER,.216)
		box(mid+Vector3.UP*.855,u+thickness*.275+Vector3.UP*.079,COLD,.22)
	else:
		box(mid+Vector3.UP*.069,u+thickness*.088+Vector3.UP*.138,c,.422)
		for h in [.587,.309]:
			rod(group,p+Vector3.UP*h,q+Vector3.UP*h,.035,c,.42)
	rod(group,p+Vector3.UP*1.136,q+Vector3.UP*1.136,.064,WORN,.513)
	var n:=ceili(dist/(2.563 if solid_bar else 1.72))
	for j in n+1:
		var post:=p.lerp(q,float(j)/n)
		box(post+Vector3.UP*.566,Vector3(.052,1.136,.052),c,.41)
		box(post+Vector3.UP*.117,Vector3(.105,.201,.111),RUST,.515)
		if not solid_bar and j<n:
			for m in 3:
				var inner:=post+(q-p)*(.25*(m+1)/n)
				box(inner+Vector3.UP*.359,Vector3(.02,.493,.02),c,.423)
		if j%4==0 or j==n:
			for y in [.927,.984]:box(post+Vector3.UP*y,Vector3(.055,.031,.056),SW,.823)

func along_z(x:float,a:float,b:float,wall:=false)->void:
	fence(Vector3(x,.0,a),Vector3(x,.0,b),BLUE,wall)
func along_x(z:float,a:float,b:float,wall:=false)->void:
	fence(Vector3(a,.0,z),Vector3(b,.0,z),BLUE,wall)

func enamel(at:Vector3,cn:String,en:String,w:float,px:float,facing:=.0,tint:=SW)->void:
	plaque(group,at,Vector2(w,.498),cn,en,px,facing,tint)
	var turn:=Basis(Vector3.UP,facing)
	var side_on:=absf(sin(facing))>.8
	solid(site,at,Vector3(.146,.498,w) if side_on else Vector3(w,.498,.146))
	for side:float in [-1.,1.]:
		box(at+turn*Vector3(.0,side*.214,.071),Vector3(w-.07,.017,.012),RUST,.472,false,Vector3(.0,facing,.0))
		var post:=at+turn*Vector3(side*(w*.5-.136),-at.y*.5,-.045)
		pipe(group,post,.044,at.y,BLUEGREY)
		solid(site,post,Vector3(.048,at.y,.048))

func mark(a:Vector3,b:Vector3,strip:=false,c:=YELLOW)->void:
	var d:=(b-a).normalized()
	var e:=d.cross(Vector3.UP)
	var n:=floori(a.distance_to(b)/1.747)
	for i in n+1:
		var p:=a.lerp(b,float(i)/maxi(1,n))+Vector3.UP*.005
		for j in 2:
			var offset:=d*(j*.122-.061)
			if strip:offset=e*(j*.281-.14)
			var length:=d.abs()*.458+e.abs()*.032 if strip else d.abs()*.068+e.abs()*.369
			box(p+offset,length+Vector3.UP*.009,c,.33)

func bay(at:Vector3,east:bool,drill:=false)->void:
	var sign_x:=1. if east else -1.
	var base:=at-Vector3.RIGHT*sign_x*.673
	for i in 2:
		var s:float=(-1.+i*2.)*1.058
		var foot:=at+Vector3(-sign_x*.154,.0,s)
		box(foot+Vector3.UP*.722,Vector3(.16,1.444,.15),BLUE,.45)
		for y in [.46,.849,1.239]:
			box(foot+Vector3.UP*y,Vector3(.18,.109,.16),SIGNAL if i==0 else MILK,.814)
		box(foot+Vector3.UP*1.46,Vector3(.24,.074,.25),BLUEGREY,.54)
		box(foot+Vector3.UP*1.505,Vector3(.177,.049,.18),MINT if drill else LAMP,2.)
		solid(site,foot+Vector3.UP*.766,Vector3(.237,1.532,.231))
		box(base+Vector3(-sign_x*.16,.006,s*.793),Vector3(1.602,.011,.049),SIGNAL,.33)
	for i in 3:
		box(at+Vector3(-sign_x*(.12+i*.476),.011,.0),Vector3(.081,.021,1.54),SW if drill else SIGNAL,.33)
	var tip:=at+Vector3(-.952*sign_x,Pathway.GRAB_Y,-Pathway.OFFSET)
	pipe(group,tip-Vector3.UP*.698,.083,1.361,BLUE)
	pipe(group,tip-Vector3.UP*1.293,.162,.071,RUST)
	box(tip+Vector3.UP*.039,Vector3(.224,.029,.139),SIGNAL,.944)

func rail(a:float,b:float,z:float)->void:
	var n:=ceili((b-a)/1.381)
	var notch:=z-Pathway.OFFSET
	var p:=Vector3(a,Pathway.GRAB_Y,notch)
	var q:=Vector3(b,Pathway.GRAB_Y,notch)
	rod(group,p,q,.091,SW,.461)
	rod(group,p+Vector3(.0,-.14,-.168),q+Vector3(.0,-.14,-.168),.039,BLUE,.426)
	for i in n+1:
		var t:=p.lerp(q,float(i)/n)
		pipe(group,t,.104,.13,GUM,ARC)
		pipe(group,t,.107,.083,SIGNAL,ARC,.843)
		rod(group,t,t+Vector3(.0,-.14,-.168),.037,RUST)
		if i%2==0:
			rod(group,t+Vector3(.0,-.14,-.168),t+Vector3(.0,-.32,-.62),.053,BLUE)
			box(t+Vector3(.0,-.31,-.592),Vector3(.116,.154,.12),RUST,.55)
			if i>0:
				rod(group,t+Vector3(.0,-.325,-.62),t-Vector3((q.x-p.x)*2./n,.325,.62),.055,BLUE)
	for cap in [p,q]:
		pipe(group,cap,.142,.061,BLUEGREY,ARC)
		pipe(group,cap,.121,.078,SIGNAL,ARC,.892)

func net(x1:float,x2:float,z1:float,z2:float)->void:
	var top:=Pathway.NET_Y
	solid(site,Vector3((x1+x2)*.5,top-.045,(z1+z2)*.5),Vector3(x2-x1,.09,z2-z1))
	# The mesh has true open sightlines down to the next window bands.
	var count:=ceili((x2-x1)/.273)
	for i in count+1:
		box(Vector3(lerpf(x1,x2,float(i)/count),top,(z1+z2)*.5),Vector3(.021,.022,z2-z1),BLUE,.47)
	var m:=ceili((z2-z1)/.286)
	for i in m+1:
		box(Vector3((x1+x2)*.5,top-.017,lerpf(z1,z2,float(i)/m)),Vector3(x2-x1,.024,.021),WORN,.45)
	for z in [z1,z2]:
		box(Vector3((x1+x2)*.5,top-.017,z),Vector3(x2-x1,.09,.08),RUST,.42)
		for j in 4:
			rod(group,Vector3(lerpf(x1,x2,j/3.),top,z),Vector3(lerpf(x1,x2,j/3.),top-.59,z),.024,GUM)

func lathe(at:Vector3,diameter:float,h:float,tone:Color,hard:=true)->void:
	# Banded rooftop cisterns, vent cap, welded access plate and fill pipe.
	var r:=diameter*.5
	pipe(group,at+Vector3.UP*(h*.5+.321),diameter,h,tone,Vector3.ZERO,.504)
	if hard:
		var shape:=CollisionShape3D.new()
		var barrel:=CylinderShape3D.new()
		barrel.radius=r+.04
		barrel.height=h+.345
		shape.shape=barrel
		shape.position=at+Vector3.UP*(h+.345)*.5
		site.add_child(shape)
		colliders+=1
	for i in 6:
		pipe(group,at+Vector3.UP*(.331+h*(i/5.)),diameter+.062,.068,BLUEGREY)
	for i in 10:
		var side:=Vector3.BACK.rotated(Vector3.UP,TAU*i/10.)
		pipe(group,at+side*r*.849+Vector3.UP*.16,.172,.33,GUM)
	box(at+Vector3.BACK*r+Vector3.UP*(h*.643),Vector3(.84,.628,.092),BLUE,.416)
	for k in 4:
		box(at+Vector3.BACK*(r+.053)+Vector3.UP*(h*.59+.082*k),Vector3(.582,.035,.029),WEATHER,.455)
	pipe(group,at+Vector3.UP*(h+.481),diameter*.212,.379,BLUEGREY)
	pipe(group,at+Vector3.UP*(h+.674),diameter*.297,.056,RUST)
	var tip:=at+Vector3(r+.114,h+.64,.0)
	rod(group,tip,tip-Vector3.UP*(h+.64),.098,RUST)
	rod(group,tip,tip-Vector3.RIGHT*r,.082,RUST)
	for j in 6:
		rod(group,at+Vector3(.0,j*.362+.08,-r),at+Vector3(.0,j*.362+.08,-r-.091),.039,BLUE)
		rod(group,at+Vector3(-.192,j*.362+.08,-r-.091),at+Vector3(.192,j*.362+.08,-r-.091),.034,STEEL)

func spindle(p:Vector3,h:float,hard:=true)->void:
	box(p+Vector3.UP*.135,Vector3(.52,.27,.52),FOG,.225,hard)
	pipe(group,p+Vector3.UP*h*.5,.069,h,WORN)
	if hard:solid(site,p+Vector3.UP*h*.5,Vector3(.158,h,.158))
	for side:float in [-1.,1.]:
		var arm:=p+Vector3.UP*(h-.439)
		rod(group,arm,arm+Vector3.RIGHT*side*.92,.033,STEEL)
		for i in 3:
			var corner:=arm+Vector3.RIGHT*side*(.38+.191*i)
			pipe(group,corner,.051,.41,METAL,BAR)
		rod(group,p+Vector3.UP*(h*.651),p+Vector3(side*.96,.117,.327),.012,STEEL)
	pipe(group,p+Vector3.UP*(h-.608),.103,.118,RUST)

func cups(p:Vector3)->void:
	pipe(group,p+Vector3.UP*1.27,.049,2.54,STEEL)
	pipe(group,p+Vector3.UP*2.559,.112,.248,BLUEGREY)
	for j in 3:
		var to:=Vector3.RIGHT.rotated(Vector3.UP,j*TAU/3.+.16)
		var t:=p+Vector3.UP*2.617
		rod(group,t,t+to*.477,.019,WEATHER)
		var c:=t+to*.47
		var perp:=to.cross(Vector3.UP)
		rod(group,c-perp*.08,c+perp*.066,.165,SW)
		rod(group,c+perp*.064,c+perp*.072,.121,GUM)
	solid(site,p+Vector3.UP*1.242,Vector3(.24,2.484,.24))
	box(p+Vector3.UP*1.516,Vector3(.158,.391,.76),BLUE,.45)
	label3(group,p+Vector3(-.082,1.516,.0),"0.0  m/s","0.0  m/s",.00332,-HALF,MINT)

func fixture(p:Vector3,turn:float=0.,warm:=true)->void:
	var rot:=Vector3(.0,turn,.0)
	var u:=Basis(Vector3.UP,turn)
	box(p,Vector3(.236,.38,.177),BLUEGREY,.485,false,rot)
	box(p+u*Vector3(.0,.0,.112),Vector3(.151,.242,.078),PAPER if warm else MINT,2.,false,rot)
	for j in 3:box(p+u*Vector3(.0,-.073+j*.073,.157),Vector3(.18,.011,.012),GUM,.486,false,rot)
	box(p+u*Vector3(.0,.202,.048),Vector3(.34,.032,.286),WORN,.42,false,rot)
