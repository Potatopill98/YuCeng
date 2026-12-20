extends "res://wallrain/shell.gd"
## Offline pump-shop kit, frozen into a compressed PackedScene. No project
## call to this builder, no geometry creation while walking the route.
const C=preload("res://watermark/level.gd")
const SAGE:=Color("#6c9088")
const GOLD:=Color("#edba59")
const GRASS:=Color("#45c590")
const FROST:=Color("#d9f4ed")
const LAKE:=Color("#203a3f")
const MOSS:=Color("#36605a")
const OLD:=Color("#d49b63")
const ENAMEL:=Color("#c9c6ad")
const MAROON:=Color("#883f30")
const AX:=Vector3(0.,0.,PI*.5)
const AZ:=Vector3(PI*.5,0.,0.)
const READY:=.935
const INBAND:=.912
const MOTION:=.901
const FLUOR:=.984
const AMBER:=.964
var names:Array[String]=[]
var rungs:=0
var decals:=0
var num_grates:=0

func joint(body:Node3D,tag:String,origin:Vector3,move:=false)->Node3D:
	var link:Node3D=motor(body,origin) if move else part(body,origin)
	link.name=tag
	names.append(tag)
	return link

func ring(body:Node3D,p:Vector3,r:float,d:float,tint:Color,grade:=.52,n:=24,xy:=true)->void:
	for i in n:
		var phi:=float(i)/n*TAU
		var end:=float(i+1)/n*TAU
		var offset:=Vector3.UP if xy else Vector3.BACK
		var s:=p+r*(Vector3.RIGHT*cos(phi)+offset*sin(phi))
		rod(body,s,p+r*(Vector3.RIGHT*cos(end)+offset*sin(end)),d,tint,grade)

func leg(body:Node3D,p:Vector3,h:float,diam:float,color:Color)->void:
	pipe(body,p+Vector3.UP*h*.5,diam,h,color,Vector3.ZERO,.449)
	for y in [.056,h-.056]:pipe(body,p+Vector3.UP*y,diam*1.39,.082,BRASS)
	pipe(body,p+Vector3.UP*.027,diam*2.19,.054,INK)
	for k in 4:
		pipe(body,p+Vector3(cos(k*HALF)*diam*.82,.067,sin(k*HALF)*diam*.82),diam*.18,.051,METAL)

func gate(z:float,x:float,index:int)->void:
	var near:=z>0.
	var side:float=signf(z)
	var carrier:=joint(site,"Gate"+str(index),Vector3(x,0.,z),true) as AnimatableBody3D
	solid(carrier,Vector3(0.,.748,0.),Vector3(2.6,1.496,.119))
	for y:float in [.064,.811,1.446]:
		panel(carrier,Vector3(0.,y,0.),Vector3(2.63,.125,.121),GOLD if y>1. else TEAL,.423)
	for j in 17:
		var a:=(j-8)*.1578
		panel(carrier,Vector3(a,.761,0.),Vector3(.028,1.319,.063),METAL,.479)
		if j%2==0:
			for k:float in [-1.,1.]:
				panel(carrier,Vector3(a,.812,k*.067),Vector3(.156,.116,.022),GOLD,.452,Vector3(.0,.0,.0))
	for s:float in [-1.,1.]:
		var p:=Vector3(x+1.393*s,0.,z)
		block(site,p+Vector3.UP*2.345,Vector3(.189,4.69,.265),MOSS,.436)
		for q:float in [-1.,1.]:
			panel(site,p+Vector3(s*.02,1.15,q*.149),Vector3(.103,1.45,.034),GRASS,READY)
		for y:float in [.256,1.49,3.26,4.373]:
			panel(site,p+Vector3.UP*y,Vector3(.203,.13,.285),BRASS,.516)
	block(site,Vector3(x,4.629,z),Vector3(3.017,.29,.46),STEEL,.45)
	for s:float in [-1.,1.]:
		for y:float in [.087,1.419]:
			panel(carrier,Vector3(.0,y,s*.075),Vector3(2.531,.025,.024),OLD,.516)
		var front:=Vector3(.0,.0,s)
		var sign0:=Vector3(x,3.147,z)+front*.262
		var title:="一池  /  下坡" if x<0. else "二池  /  浮台"
		var en:="01   /   RAMP" if x<0. else "02   /   FLOAT"
		if (near and x>0.) or (not near and x<0.):
			title="抄表间" if x>0. else "检修道"
			en="METER ROOM" if x>0. else "SERVICE"
		plaque(site,sign0,Vector2(2.37,.47),title,en,.0053,PI if s<0. else 0.,FROST)
		panel(site,sign0-Vector3.UP*.306,Vector3(2.367,.072,.135),GRASS,READY)
		for u:float in [-1.,1.]:rod(site,sign0+Vector3.RIGHT*u*.86,sign0+Vector3(u*.86,1.431,-s*.194),.033,INK)
	# Three raised dock stripes, not a collision lip.
	for i in 3:
		panel(site,Vector3(x,.005,z+side*(.154+i*.112)),Vector3(2.46,.009,.045),GOLD,.76)

func lane(body:CollisionObject3D,x:float,ya:float,za:float,yb:float,zb:float,waterborne:=false)->void:
	var rot:=Vector3(atan2(ya-yb,zb-za),0.,0.)
	var basis:=Basis.from_euler(rot)
	var depth0:=Vector2(yb-ya,zb-za).length()
	var p:=Vector3(x,(ya+yb)*.5,(za+zb)*.5)
	var ctr:=p-basis.y*.097
	var dims:=Vector3(2.657,.194,depth0)
	panel(body,ctr,dims,Color("#5e7371") if waterborne else Color("#6b7271"),.158,rot)
	solid(body,ctr,dims)
	(body.get_child(-1) as CollisionShape3D).rotation.x=rot.x
	var n:=ceili(depth0/.294)
	for j in n:
		var t:=(j+.5)/n-.5
		var here:=p+basis.z*depth0*t
		var color:Color=YELLOW if j%7==0 else METAL
		panel(body,here+basis.y*.006,Vector3(2.508,.012,.038),color,.488,rot)
		if j%3==2:panel(body,here-basis.y*.235,Vector3(2.63,.129,.167),MOSS,.465,rot)
		num_grates+=1
	for side:float in [-1.,1.]:
		var at:=p+Vector3.RIGHT*1.237*side
		var guard0:=at+Vector3.UP*.763
		solid(body,guard0,Vector3(.119,1.566,depth0+.03))
		(body.get_child(-1) as CollisionShape3D).rotation.x=rot.x
		for y:float in [.074,.525,1.10]:
			panel(body,at+Vector3.UP*y,Vector3(.095,.126 if y<.1 else .057,depth0+.025),GOLD if y>1. else MOSS,.447,rot)
		var count:=ceili(depth0/1.155)
		for j in count+1:
			var a:=at+basis.z*(float(j)/count-.5)*(depth0-.042)
			pipe(body,a+Vector3.UP*.55,.055,1.122,STEEL,Vector3.ZERO,.436)
			pipe(body,a+Vector3.UP*.973,.065,.149,FROST,Vector3.ZERO,.767)
			panel(body,a+Vector3.UP*.222,Vector3(.109,.273,.099),STEEL,.449)
			pipe(body,a+Vector3.UP*1.097,.093,.085,METAL)
			if j%2==0:
				panel(body,a+Vector3(.0,.081,.0),Vector3(.121,.067,.083),FROST,FLUOR)
			rungs+=1
		panel(body,p+Vector3.RIGHT*1.105*side+basis.y*.008,Vector3(.058,.015,depth0),GOLD,.717,rot)

func bottles(p:Vector3)->void:
	var outer:=part(site,p)
	for s:float in [-1.,1.]:
		var v:=Vector3(s*.309,0.,0.)
		pipe(outer,v+Vector3.UP*.625,.503,1.25,MOSS,Vector3.ZERO,.458)
		pipe(outer,v+Vector3.UP*1.297,.347,.167,STEEL)
		pipe(outer,v+Vector3.UP*1.428,.148,.235,BRASS)
		for a:float in [.216,.929]:
			pipe(outer,v+Vector3.UP*a,.535,.072,BRASS)
		pipe(outer,v+Vector3.UP*.679,.506,.211,MILK,Vector3.ZERO,.671)
		rod(outer,v+Vector3.UP*1.476,v+Vector3.UP*1.633+Vector3.FORWARD*.291,.036,INK)
	solid(site,p+Vector3.UP*.794,Vector3(1.231,1.588,.629))

func ponds()->void:
	# Equal plan area, one floating service gangway and one fixed ramp.
	for side:float in [-1.,1.]:
		var x:=C.WIDTH*side
		var surface:=joint(site,"Pool1" if side<0. else "Pool2",Vector3(x,0.,0.))
		panel(surface,Vector3(.0,-.024,.0),Vector3(8.194,.048,C.EDGE*2.),Color("#225960"),.024)
		block(site,Vector3(x,-2.791,.0),Vector3(8.45,.207,13.23),INK,.25)
		for zsign:float in [-1.,1.]:
			var z:=C.EDGE*zsign
			block(site,Vector3(x,-1.469,z+zsign*.094),Vector3(8.865,2.518,.183),MOSS,.204)
			gate(z,x,(0 if side<0. else 2)+(1 if zsign<0. else 0))
		for k:float in [-1.,1.]:
			var shift:=x+2.18*k
			for mark:float in [-4.61,4.61]:
				# Slender ruler and float on either side of each dock.
				var base:=Vector3(shift,0.,mark)
				leg(site,base-Vector3.UP*2.74,3.648,.127,TEAL)
				panel(site,base-Vector3.UP*.739,Vector3(.227,3.174,.098),ENAMEL,.699)
				for notch in 16:
					var ht:=-2.196+notch*.193
					var ink:Color=MAROON if notch%4==0 else INK
					var length0:=.185 if notch%4==0 else .115
					panel(site,base+Vector3(-.11+length0*.5,ht,.061),Vector3(length0,.027,.021),ink,.74)
					panel(site,base+Vector3(.11-length0*.5,ht,-.061),Vector3(length0,.027,.021),ink,.74)
				pipe(surface,Vector3(k*2.18,.081,mark),.368,.181,GOLD,Vector3.ZERO,.425)
				pipe(surface,Vector3(k*2.18,.089,mark),.39,.044,INK)
				pipe(site,base+Vector3.UP*.939,.226,.09,METAL)
	# Concrete walls and capped divider.
	for x:float in [-8.598,0.,8.598]:
		block(site,Vector3(x,-1.436,0.),Vector3(.448,2.71,13.27),MOSS,.23)
		panel(site,Vector3(x,-.069,0.),Vector3(.472,.146,13.25),STEEL,.342)
	for z:float in [-6.603,6.603]:
		for s:float in [-1.,1.]:
			guard(site,Vector3(7.358*s,0.,z),3.358)
		guard(site,Vector3(0.,0.,z),5.784)
	for z:float in [-5.482,0.,5.482]:
		leg(site,Vector3(.0,.0,z),5.226,.237,TEAL)
		for k in 4:pipe(site,Vector3(.0,.58+k*.387,z),.251,.112,GOLD if k%2==0 else RUBBER)
	lane(site,-C.WIDTH,0.,-C.EDGE,C.LOW,-C.LANDING)
	lane(site,-C.WIDTH,C.LOW,-C.LANDING,C.LOW,C.LANDING)
	lane(site,-C.WIDTH,C.LOW,C.LANDING,0.,C.EDGE)
	var dock:=joint(site,"Pontoon",Vector3(C.WIDTH,-C.LIFT,0.),true) as AnimatableBody3D
	lane(dock,.0,.0,-C.EDGE,.0,C.EDGE,true)
	for a:float in [-1.,1.]:
		for k in 6:
			var v:=Vector3(a*1.191,-.381,-5.37+2.148*k)
			pipe(dock,v,.453,2.072,Color("#a86633"),AZ,.437)
			for z:float in [-.799,.799]:
				pipe(dock,v+Vector3.BACK*z,.474,.112,INK,AZ,.5)
			panel(dock,v+Vector3(a*.1,.10,0.),Vector3(.136,.285,1.606),YELLOW,.461)
	for z:float in [-5.692,5.692]:
		for a:float in [-1.,1.]:
			var guide:=Vector3(C.WIDTH+a*1.615,0.,z)
			leg(site,guide-Vector3.UP*2.712,4.137,.179,METAL)
			pipe(dock,Vector3(a*1.615,-.146,z),.314,.385,BRASS)
			panel(dock,Vector3(a*1.396,-.156,z),Vector3(.541,.133,.204),STEEL,.474)
