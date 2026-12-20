extends RefCounted
# 仅供 bake.gd 在开发机离线调用。原始度量：米；局部 -Z 顺着逃生方向。
const Route=preload("res://runout/route.gd")
const Data=preload("res://runout/transfer.gd")
const H=Route.HALF
const CEIL=4.96
const PAINT=0
const FLOOR=1
const ENAMEL=2
const IRON=3
const RUBBER=4
const PAPER=5
const BULB=6
const HAZARD=7
const TAG=8
const HUSH=9
const DUCT="212d33"
const PLATE="435455"
const EDGE="859491"
const SEA="20524e"
const MINT="87ffe1"
const RED="a84934"
const BRASS="bf8854"
const LIGHT="ffe9bd"
const DIM="132125"
const DYE="23383d"
const PAPER_TINT="cebb90"
const LIME="d6f6e4"
var data=Data.new()
var groups={}
var xform=Transform3D.IDENTITY
var group="Hall"
var detail=false
var moving=false
var count=0
var noise=RandomNumberGenerator.new()

func generate():
	noise.seed=2357047
	shell()
	for s in Route.PLATES: arch(s)
	for row in Route.SLOTS: obstacle(row[0],row[1],row[2])
	for i in Route.FORKS.size(): fork_gates(Route.FORKS[i],i)
	for i in Route.BENDS.size(): turn(Route.BENDS[i],Route.TURNS[i],i)
	entry()
	receipt()
	press()
	var keys=groups.keys()
	keys.sort()
	for key in keys:
		var m=groups[key]
		data.cells.append([key,m.kind,m.buf,m.box,m.small,m.actor])
	data.totals={parts=count,batches=groups.size(),solids=data.bounds.size(),text=data.labels.size(),lights=0}
	return data

func frame(name,at=Vector3.ZERO,yaw=0.,pitch=0.):
	group=name
	detail=false
	xform=Transform3D(Basis.from_euler(Vector3(pitch,yaw,0.)),at)

func station(name,s,floor_offset=false):
	frame(name,Route.on_floor(s) if floor_offset else Route.point(s),Route.yaw(s))

func part(p,size,hex,kind,glow,basis,form):
	assert(size.x>0. and size.y>0. and size.z>0.)
	var key=group+("_Fine" if detail else "_Shell")+str(form)
	var wp=xform*p
	var ax=xform.basis*basis.scaled_local(size)
	var c=Color(hex).srgb_to_linear()
	if not groups.has(key):
		groups[key]={kind=form,buf=PackedFloat32Array(),box=AABB(wp,Vector3.ZERO),small=detail,actor=moving}
	var m=groups[key]
	var buf:PackedFloat32Array=m.buf
	buf.append_array(PackedFloat32Array([
		ax.x.x,ax.y.x,ax.z.x,wp.x,ax.x.y,ax.y.y,ax.z.y,wp.y,ax.x.z,ax.y.z,ax.z.z,wp.z,
		c.r,c.g,c.b,1.,kind/16.,glow*.25,noise.randf(),float(moving)
	]))
	var span=(ax.x.abs()+ax.y.abs()+ax.z.abs())*.5
	m.box=m.box.expand(wp-span).expand(wp+span)
	count+=1

func b(x,y,z,w,h,d,hex,k=PAINT,glow=0.,roll=0.,yaw=0.,pitch=0.):
	part(Vector3(x,y,z),Vector3(w,h,d),hex,k,glow,Basis.from_euler(Vector3(pitch,yaw,roll)),0)

func bar(a,end,r,hex,k=IRON,glow=0.):
	var v=end-a
	part((a+end)*.5,Vector3(r*2.,v.length(),r*2.),hex,k,glow,Basis(Quaternion(Vector3.UP,v.normalized())),1)

func solid(x,y,z,w,h,d,rotation=Basis.IDENTITY):
	data.bounds.append([xform*Vector3(x,y,z),Vector3(w,h,d),xform.basis*rotation])

func text(x,y,z,line,height,c=LIGHT,yaw=0.,reach=18.,bold=true):
	data.labels.append([xform*Vector3(x,y,z),line,height/80.,c,xform.basis.get_euler().y+yaw,reach,bold])

func shell():
	# One seamless collision floor for every section. Turn halls share an
	# inside face, not overlapping volumes. No joins involve teleportation.
	for i in 3:
		var l=50. if i!=1 else 42.6
		var mid=[21.3,94.,166.7][i]
		station("Run"+str(i),mid)
		b(0,-.11,0,7.4,.22,l,["68716b","596665","5e675f"][i],FLOOR)
		solid(0,-.15,0,7.4,.3,l)
		b(0,CEIL+.09,0,7.4,.18,l,"394349",PAINT)
		for side in [-1,1]:
			wall(side,l,i)
		if i!=1:
			var signz=1. if i==0 else -1.
			solid(0,2.5,(l*.5+.11)*signz,7.4,5.,.22)
			b(0,2.48,(l*.5+.11)*signz,7.4,4.96,.22,"71817d",ENAMEL)
		for j in 7:
			var s=Route.HEAD[i]+7.6+j*5.7
			if i==0: s-=3.7
			if i==2: s+=2.
			if s>=Route.HEAD[i]+l-1.: continue
			station("Bay"+str(i)+str(int(j/3)),s)
			roof(i,j)
			alcove(i,j,-1)
			alcove(i,j,1)
	for i in 2:
		station("Join"+str(i),59.5+69.*i)
		var side=-1 if i==0 else 1
		# Local +X is south. Inner wall only between the two corridor mouths.
		b(0,-.11,0,7.4,.22,26.4,"777666",FLOOR)
		solid(0,-.15,0,7.4,.3,26.4)
		b(0,CEIL+.09,0,7.4,.18,26.4,"394349")
		wall(side,26.4,1)
		wall(-side,11.6,2)
		for z in [-13.31,13.31]:
			b(0,2.48,z,7.4,4.96,.22,"8d968a",ENAMEL)
			solid(0,2.48,z,7.4,4.96,.22)
			b(0,.71,z*.989,7.39,1.42,.068,"325753",ENAMEL)
			b(0,1.49,z*.989,7.39,.08,.071,BRASS,IRON)
		for t in [-4.,4.]:
			station("Join"+str(i),59.5+69.*i+t)
			roof(1,i)
	bridge()

func wall(side,l,i):
	b(side*(H+.13),CEIL*.5,0,.26,CEIL,l,["adb6a4","8ca29e","ae937d"][i],PAINT)
	solid(side*(H+.115),CEIL*.5,0,.29,CEIL,l)
	b(side*3.666,.772,0,.072,1.544,l,["346b61","355c68","874639"][i],ENAMEL)
	b(side*3.641,.113,0,.21,.226,l,DUCT,RUBBER)
	b(side*3.633,1.6,0,.143,.097,l,["b7a579","879d9d","b68b66"][i],IRON)
	b(side*3.521,.846,0,.159,.165,l,"26363b",RUBBER)
	b(side*3.516,.917,0,.167,.035,l,EDGE,IRON)
	b(side*3.61,4.39,0,.22,.4,l,DUCT,IRON)
	b(side*3.462,4.45,0,.089,.076,l,BRASS,IRON)
	b(side*3.331,.009,0,.085,.013,l,"c5c39c",TAG,.19)

func roof(i,j):
	var tone=["cafce9","bdeaf4","ffd5a3"][i]
	b(0,4.72,0,7.31,.454,.23,PLATE,IRON)
	for signx in [-1,1]:
		b(signx*1.08,4.25,0,2.01,.165,.455,DUCT,IRON)
		b(signx*1.08,4.135,0,1.88,.076,.357,"758780",ENAMEL)
		for z in [-.075,.075]:
			var tired=i==2 and (j+int(signx))%3==1
			b(signx*1.08,4.075,z,1.79,.049,.084,tone,BULB,.195 if tired else 1.92)
		for x in [.48,1.68]:
			b(signx*x,4.542,0,.03,.45,.05,PLATE,IRON)
		b(signx*2.84,4.29,0,.98,.41,5.69,DUCT,IRON)
		detail=true
		for p in [-.37,.0,.37]:
			bar(Vector3(signx*(2.84+p),4.03,-2.84),Vector3(signx*(2.84+p),4.03,2.84),.065,RED if p==0 else EDGE)
		for q in [-1.8,0.,1.8]:
			b(signx*2.82,3.945,q,1.17,.049,.061,EDGE,IRON)
		detail=false

func alcove(i,j,side):
	var x=side*3.638
	var elevated=Route.height(Route.along(xform.origin))
	# Deep inset doors, gauges and clipped transfer slips on the normal wall.
	if (j+i+(1 if side<0 else 0))%3==0:
		b(x,1.52+elevated,0,.11,2.94,2.22,DUCT,IRON)
		b(x-side*.082,1.48+elevated,0,.07,2.84,2.03,["506e65","415c69","76554b"][i],IRON)
		for signz in [-1,1]:
			b(x-side*.12,2.26+elevated,signz*.504,.035,.66,.446,"112528",HUSH)
			b(x-side*.11,1.176+elevated,signz*.925,.082,.42,.07,BRASS,IRON)
		detail=true
		for z in [-1.,0.,1.]:
			b(x-side*.125,1.478+elevated,z,.041,2.831,.035,PLATE,IRON)
		for m in 5: b(x-side*.128,1.99+elevated+.13*m,0,.046,.031,1.6,EDGE,IRON)
		detail=false
	else:
		b(x,2.33,0,.124,4.652,.208,PLATE,IRON)
		b(x-side*.089,1.529,0,.109,3.045,.153,EDGE,IRON)
		b(x-side*.133,1.06,0,.045,.33,.192,BRASS,IRON)
		if j%2==0:
			b(x-side*.076,2.07+elevated,.95,.16,.68,.532,RED,IRON)
			b(x-side*.174,2.07+elevated,.95,.044,.518,.414,DUCT,ENAMEL)
			b(x-side*.201,2.256+elevated,.95,.031,.056,.229,"f29963",BULB,.48)
		else:
			b(x-side*.085,2.396+elevated,1.14,.1,.976,1.61,DYE,IRON)
			detail=true
			for n in 3:
				var z=.633+n*.501
				b(x-side*.147,2.33+elevated,z,.014,.69,.398,PAPER_TINT,PAPER)
				for m in 4: b(x-side*.159,2.47+elevated-m*.073,z,.009,.015,.291,"5c6354",PAPER)
				b(x-side*.163,2.13+elevated,z+.061,.018,.123,.128,RED,PAPER)
			detail=false

func bridge():
	# Broad passenger ramp over the return conveyor. Low side risers are
	# dressings; the entire walkable width uses the same smooth collision.
	station("Bridge",96.)
	b(0,.522,0,7.33,1.116,7.2,"656358",FLOOR)
	solid(0,.522,0,7.4,1.116,7.2)
	for signz in [-1.,1.]:
		var slope=signz*atan(.2)
		var depth=sqrt(5.4*5.4+1.08*1.08)
		var bx=Basis(Vector3.RIGHT,slope)
		var p=Vector3(0,.54,signz*6.3)+bx*Vector3.DOWN*.12
		b(0,p.y,p.z,7.33,.24,depth,"686f64",FLOOR,0.,0.,0.,slope)
		solid(0,p.y,p.z,7.4,.24,depth,bx)
		for side in [-1,1]:
			b(2.99*side,p.y+.128,p.z,.065,.033,depth,LIGHT,TAG,.34,0.,0.,slope)
			bar(Vector3(side*3.45,1.048,signz*9.),Vector3(side*3.45,2.128,signz*3.6),.06,BRASS)
			for j in 9:
				var z=signz*(8.7-.6*j)
				b(3.279*side,.06+j*.06,z,.634,.12*(1+j),.601,PLATE,IRON)
				b(3.279*side,.142+j*.12,z+.296*signz,.634,.034,.05,LIGHT,TAG,.21)
			for j in 4:
				b(3.45*side,.53+j*.36,signz*(9.-1.8*j),.051,1.05,.051,PLATE,IRON)
	for side in [-1,1]:
		bar(Vector3(side*3.45,2.128,-3.6),Vector3(side*3.45,2.128,3.6),.06,BRASS)
		b(side*2.99,1.092,0,.065,.013,7.2,LIGHT,TAG,.34)

func chevron(x,y,z,side,scale=1.,tint=MINT):
	# Thick geometry, not a glyph: the player can read every turn with
	# sound off, guidance off, fallback font and reduced effects enabled.
	for dx in [-.165,.165]:
		for signy in [-1.,1.]:
			b(x+dx*scale,y+signy*.115*scale,z,.33*scale,.082*scale,.032,tint,BULB,1.16,-side*signy*.79)

func ahead(x,z,width=.75,c=MINT,far_y=0.):
	for dz in [-.25,.25]:
		for side in [-1.,1.]:
			b(x+side*.268*width,.021+far_y,z+dz*width,.77*width,.021,.132*width,c,TAG,.74,0.,-side*.745)

func arch(s):
	station("Check"+str(int(s)),s)
	for side in [-1,1]:
		b(side*3.356,2.056,0,.524,4.112,.885,DIM,IRON)
		b(side*3.31,1.96,.471,.314,3.885,.198,PLATE,IRON)
		b(side*3.208,1.74,.583,.084,2.938,.034,MINT,BULB,.88)
		solid(side*3.428,2.046,0,.544,4.092,.926)
		b(side*3.365,1.445,.632,.225,.391,.127,BRASS,IRON)
		b(side*3.365,1.445,.716,.162,.188,.021,DIM,HUSH)
		b(side*3.365,1.5,.731,.102,.022,.012,"ef8a55",BULB,1.05)
		b(side*2.332,3.41,.616,1.274,.637,.098,SEA,ENAMEL)
		text(side*2.332,3.41,.683,"23:57",.278,LIME,0.,20.)
	b(0,3.758,0,7.227,1.448,1.113,"364b4b",IRON)
	b(0,3.492,.62,3.322,.865,.175,"132724",IRON)
	b(0,3.954,.662,3.378,.043,.148,BRASS,IRON)
	b(0,3.0,.054,6.235,.114,.97,BRASS,HAZARD)
	b(0,2.93,.21,4.347,.05,.225,LIGHT,BULB,1.31)
	text(0,3.505,.731,"转  送      047",.421,LIGHT,0.,34.)
	# Repeated misprint differs only by torn receipt edges, still 23:57.
	var n=0 if s<10. else 1 if s<80. else 2
	b(0,4.264,.591,5.461,.49,.09,"263736",PAINT)
	text(0,4.264,.648,["岭川市总务处     /     人员转送","岭川市总务处     /     退回重填","岭川市总务处     /     去向未填"][n],.205,"b7d4ca",0.,22.)
	b(0,.013,0,6.29,.02,.136,LIME,TAG,.55)
	for offset in [-1.,1.]: ahead(offset*1.6,2.18,.65)
	ahead(0,-1.44,.84)
	detail=true
	for i in 11:
		b(-2.89+i*.578,3.845,-.578,.552,1.227,.061,"536565",IRON)
		b(-2.89+i*.578,.014,.176,.489,.024,.119,"202f30",RUBBER)
	detail=false

func obstacle(s,side,kind):
	station("Gate"+str(int(s)),s,true)
	var c=-1.55*side
	var w=4.3 if side!=0 else 1.84
	var h=[2.72,1.74,2.32,2.17][kind]
	# All carts are full physical obstacles and each passable shoulder
	# accepts two capsules. A drop in visual detail never drops a collider.
	solid(c,h*.5,0,w,h,1.15)
	b(c,.021,0,w+.175,.028,1.39,"202324",HUSH)
	b(c,.196,0,w,.161,1.151,DIM,IRON)
	b(c,.223,.594,w,.113,.074,BRASS,HAZARD,.125)
	for d in [-1,1]:
		var x=c+d*(w*.5-.118)
		b(x,h*.49,0,.147,h*.947,1.136,PLATE,IRON)
		b(x,h*.48,.59,.101,h*.85,.057,BRASS,IRON)
		b(x,h*.48,.624,.037,h*.83,.036,LIGHT,TAG,.35)
		if side==0 or side==d:
			var pass_x=d*2.115
			ahead(pass_x,2.345,.93)
			b(pass_x,2.842,.21,1.512,.412,.142,SEA,ENAMEL)
			for k in [-1,1]: b(pass_x+k*.61,3.462,.23,.031,.886,.031,PLATE,IRON)
			text(pass_x,2.84,.304,"通    行",.227,MINT,0.,16.)
	b(c,h-.054,0,w,.123,1.192,DIM,IRON)
	if kind==0:
		b(c,h*.504,0,w-.26,h-.45,1.021,"765045",IRON)
		for j in 11:
			b(c,.365+.193*j,.534,w-.337,.155,.056,"90553e",IRON)
		b(c,h-.124,.649,w-.16,.191,.099,BRASS,HAZARD,.113)
	elif kind==1:
		# Shift gear wrapped in canvas, constrained with oxidised buckles.
		var n=4 if side!=0 else 2
		for i in n:
			var x=c+(float(i)/n-.5+.5/n)*(w-.38)
			for j in 2:
				b(x,.643+.624*j,0,(w-.43)/n,.585,.954,"7a8068" if (i+j)%2 else "76604b",PAPER)
				b(x,.706+.624*j,.49,.29,.205,.024,PAPER_TINT,PAPER)
				b(x+.086,.714+.624*j,.514,.073,.095,.016,RED,ENAMEL)
			b(x-.27,.961,.506,.06,1.318,.034,DIM,RUBBER)
	elif kind==2:
		b(c,1.32,-.37,w-.319,1.956,.213,"253335",HUSH)
		for j in 4:
			var y=.337+j*.458
			b(c,y,0,w-.24,.065,1.07,EDGE,IRON)
			var n=7 if side!=0 else 3
			for i in n:
				var x=c+(float(i)/n-.5+.5/n)*(w-.358)
				b(x,y+.217,-.033,(w-.452)/n,.365,.828,"c6b493" if (j+i)%3 else "967653",PAPER)
				b(x,y+.209,.389,.267,.081,.023,DIM,PAINT)
		for i in 6: b(c+(i-2.5)*.212,1.23,.537,.028,2.046,.035,EDGE,IRON)
	else:
		# Return bins: one drawer has come loose. Its front stays within the
		# same collider depth as the rest of the cage.
		for i in 5:
			var y=.453+i*.357
			b(c,y,-.046,w-.246,.324,.964,"335557" if i!=3 else "97794f",IRON)
			b(c,y,.465,w-.316,.275,.062,"57706c" if i!=3 else "c5ad75",ENAMEL)
			b(c,y,.514,.451,.048,.058,DIM,IRON)
	if side==0:
		b(c,1.425,.636,1.48,.565,.087,DIM,IRON)
		for d in [-1,1]: chevron(c+d*.39,1.425,.699,d,.881)
	else:
		var marker=c+side*.919
		b(marker,1.244,.654,1.46,.663,.089,DIM,IRON)
		chevron(marker,1.244,.723,side,1.179)
		b(c-side*.892,1.216,.655,.808,.602,.066,"d1ba8d",PAPER)
		text(c-side*.892,1.216,.707,"退  回",.178,"572921",0.,11.)
	detail=true
	for side_x in [-1.,1.]:
		var x=c+side_x*(w*.5-.193)
		for z in [-.376,.376]:
			bar(Vector3(x-.054,.104,z),Vector3(x+.054,.104,z),.102,DIM,RUBBER)
	detail=false

func fork_gates(s,index):
	var divider=(Route.FORK_TAIL+.56)*.5-.56
	station("Divider"+str(index),s,true)
	b(0,1.23,-divider,1.77,2.46,Route.FORK_TAIL+.56,"383833",IRON)
	b(0,2.471,-divider,1.812,.064,Route.FORK_TAIL+.585,"74624c",IRON)
	solid(0,1.23,-divider,1.80,2.46,Route.FORK_TAIL+.56)
	for dir in [-float(Route.fork_open(index))]:
		station("Fork"+str(index),s+Route.FORK_TAIL,true)
		var x=2.3075*dir
		b(x,1.51,0,2.785,3.02,.14,"262b2c",IRON)
		for k in 10:
			b(x,.207+.276*k,.083,2.74,.219,.056,"514a40",IRON)
		b(x,.19,.124,2.78,.205,.066,BRASS,HAZARD,.17)
		b(x,1.56,.126,.683,.578,.075,"7e3e32",ENAMEL)
		b(x,1.56,.182,.5,.066,.027,LIGHT,TAG,.4)

func turn(s,d,index):
	var at=Route.point(s)
	var yaw=Route.yaw(s-.2)
	# Several meters of apparent straight passage, beyond the safe decision point.
	# This is backed by the structural wall; it never opens a valid branch.
	frame("FalseHall"+str(index),at,yaw)
	b(0,1.87,-3.275,7.02,3.72,.075,"0b171b",HUSH)
	for i in 5:
		var u=float(i)/4.
		var w=lerpf(5.9,1.3,u)
		var y=lerpf(3.25,2.12,u)
		b(0,y,-3.225,w,.052,.044,"b8cfc7",TAG,.25*(1.-u))
		for d2 in [-1.,1.]:
			b(d2*w*.5,y*.53,-3.222,.046,y,.035,"324f51",TAG,.045)
			b(d2*w*.5,3.53,-3.224,.11,.18,.045,"79928d",TAG,.11)
	frame("Shutter"+str(index),at,yaw)
	b(0,1.59,-3.108,7.0,3.1,.12,"293237",IRON)
	for i in 10:
		b(0,.205+i*.292,-3.031,6.94,.227,.054,"505353" if index%2==0 else "554642",IRON)
	for x in [-2.74,2.74]:
		b(x,1.53,-3.004,.154,2.89,.068,"41494a",IRON)
	b(0,.185,-3.002,6.97,.208,.067,BRASS,HAZARD,.14)
	b(0,1.586,-2.997,1.08,.61,.069,"914b38",ENAMEL)
	# Moving text is baked into small symbol bars, not a stationary label.
	b(0,1.592,-2.953,.74,.073,.025,LIGHT,TAG,.44)
	# Active guidance stays above the blocker and on the correct opening.
	frame("BendGuide"+str(index),at,yaw)
	b(d*1.62,3.52,-2.776,3.58,1.068,.095,"10282b",ENAMEL)
	for i in [-1,1]: chevron(d*1.62+i*.74,3.515,-2.710,d,2.46)
	b(d*2.82,3.52,-2.70,.095,.78,.047,MINT,TAG,.68)
	frame("Turn"+str(int(s)),at,yaw)
	# The complete width of each returning wall becomes a readable cue.
	b(0,1.97,-3.47,6.725,1.766,.153,"152b2c",IRON)
	b(0,2.913,-3.451,6.743,.094,.146,BRASS,IRON)
	b(0,.994,-3.467,6.731,.089,.149,BRASS,HAZARD,.084)
	b(0,1.969,-3.356,5.4,.148,.027,"405250",TAG,.027)
	b(0,3.422,-3.45,4.141,.824,.132,SEA,IRON)
	text(0,3.424,-3.357,"转 送 通 道     /     047",.296,LIME,0.,28.)
	for i in [-1.,1.]:
		b(i*2.372,3.433,-3.43,.274,.821,.178,DUCT,IRON)
		b(i*2.372,3.451,-3.321,.174,.506,.101,LIME,BULB,1.19)
	# Arrow ribbons bend round the elbow on the actual playable floor.
	frame("BendGuide"+str(index),at,yaw)
	for i in 7:
		var a=PI*.5*float(i)/6.
		var x=d*(1.-cos(a))*2.26
		var z=2.26-sin(a)*2.26
		b(x,.014,z,.135,.014,.502,"b2ada0",TAG,.22,0.,-d*a)

func entry():
	station("Intake",0.)
	# The start barrier is a marked line, not an interaction point.
	b(0,.015,-4.25,7.139,.019,.122,LIME,TAG,.62)
	for x in [-2.81,2.81]:
		b(x,1.203,-4.38,.863,2.406,.697,PLATE,IRON)
		b(x,2.385,-4.38,.869,.114,.715,BRASS,HAZARD,.076)
		b(x,1.841,-3.991,.657,.92,.094,DIM,IRON)
		b(x,1.935,-3.927,.438,.077,.038,MINT,BULB,1.439)
		b(x,1.63,-3.884,.463,.151,.094,"f5db9d",PAPER)
		solid(x,1.22,-4.38,.865,2.44,.743)
	ahead(0,-2.713,.818)
	b(0,1.681,3.5,4.879,3.334,.258,"33474a",IRON)
	for i in 14: b(0,.201+.221*i,3.342,4.74,.159,.076,EDGE,IRON)
	b(0,2.24,3.248,3.18,.665,.115,SEA,IRON)
	text(0,2.24,3.169,"七 中    /    放 学",.273,LIME,PI,13.)

func receipt():
	station("Release",Route.EXIT)
	b(0,.022,0,7.38,.029,.27,"fff8c8",TAG,.85)
	b(0,3.482,0,7.383,1.088,.98,"123335",IRON)
	b(0,2.892,0,6.412,.121,.468,"fff6ca",BULB,1.828)
	text(0,3.488,.534,"人 员 出 门    /    本 机 有 效",.361,"fff3d5",0.,28.)
	for side in [-1.,1.]:
		b(side*3.49,1.458,0,.353,2.917,.791,EDGE,IRON)
		b(side*3.418,1.462,.426,.111,2.852,.051,LIGHT,BULB,.914)
		solid(side*3.49,1.458,0,.353,2.917,.791)
	# A deep, recessed pass-out counter. Windows give way to white mist.
	b(0,2.303,-8.498,7.371,4.571,.526,DUCT,IRON)
	for n in [-1.,0.,1.]:
		b(n*2.374,2.613,-8.197,2.231,2.554,.081,"a8c1b8",BULB,.931)
		b(n*2.374,2.556,-8.114,2.268,.071,.082,DIM,IRON)
		b(n*2.374,1.105,-8.103,2.246,.824,.323,PLATE,IRON)
	b(0,.582,-6.898,6.942,1.164,1.411,SEA,ENAMEL)
	b(0,1.203,-6.865,7.211,.122,1.692,BRASS,IRON)
	solid(0,.643,-7.254,7.37,1.286,2.45)
	b(0,1.927,-6.649,2.723,1.449,.902,"3f5554",IRON)
	b(0,2.512,-6.173,2.593,.135,.09,"15191c",HUSH)
	b(0,2.804,-6.69,2.818,.29,.898,SEA,IRON)
	text(0,2.789,-6.219,"出 门 联     /     047",.191,LIME,0.,15.)
	b(0,1.993,-6.135,2.487,.902,.06,"193133",IRON)
	b(0,.701,-6.13,4.926,.227,.091,"dec48e",HAZARD,.069)
	for side in [-1.,1.]:
		b(side*2.281,1.717,-6.864,1.037,.902,1.141,PLATE,IRON)
		b(side*2.281,1.97,-6.267,.887,.112,.087,DIM,RUBBER)
		for n in 8: b(side*2.281,1.532+n*.034,-6.241,.828,.013,.052,"a7a894",IRON)

func round_part(x,y,z,w,h,d,color,kind,roll=0.,yaw=0.):
	part(Vector3(x,y,z),Vector3(w,h,d),color,kind,0.,Basis.from_euler(Vector3(0.,yaw,roll)),2)

func silhouette(x,y,z,lean,scale,front):
	# One worker was flattened into each carbon sheet. No copied skeleton:
	# bent paper seams, an unprinted face and the discharge stamp.
	var inks=["11181e","11171a","201d27","1a2022"]
	var w=scale
	var neck=Vector3(x,y-.233*w,z)
	var clutch=Vector3(x-lean*.46,y-.72*w,z-.11)
	var cloth="10171d" if front else "131a1c"
	round_part(clutch.x,clutch.y,clutch.z,.698*w,.965*w,.41*w,cloth,HUSH,lean*.37)
	bar(neck,clutch,.163*w,DIM,HUSH)
	round_part(x,y,z,.381*w,.538*w,.377*w,"10171b",HUSH,lean)
	# Tilted cut paper mask, ink lines and torn bottom edge. Every copy
	# turns at a slightly different angle while remaining one moving batch.
	for j in 9:
		var fx=(j-4)*.036*w
		var length=(.413-.012*absf(j-4)+noise.randf_range(-.051,.017))*w
		var xp=x+fx*cos(lean)
		var yp=y+fx*sin(lean)
		var p=z+(.206-.012*absf(j-4))*w
		b(xp,yp,p,.041*w,length,.019,"c9ba97" if front else "796d59",PAPER,.071 if front else .046,lean,-fx*2.)
		if j in [1,2,3,5,6,7]:
			b(xp-sin(lean)*.043,yp+cos(lean)*.043,p+.014,.042*w,.025*w,.021,"141a1d",HUSH,lean)
		if j in [1,2,6]:
			b(xp+sin(lean)*.024,yp-cos(lean)*.024,p+.017,.008*w,.118*w,.009,"453b34",PAPER,lean)
	b(x+.034*w,y-.092*w,z+.222*w,.112*w,.107*w,.015,"7d271a",PAPER,.056,lean-.19)
	b(x+.034*w,y-.092*w,z+.233*w,.078*w,.073*w,.014,"ae8463",PAPER,.038,lean-.19)
	# Rubberized work coat, porcelain buttons, neglected identity holder.
	for i in 4: b(clutch.x,y-(.48+.171*i)*w,z+.117,.034,.035,.034,BRASS,IRON)
	b(clutch.x+.144,y-.608*w,z+.118,.13,.169,.023,"b99674",PAPER,.029,.087)
	for i in 3: b(clutch.x+.144,y-(.58+.025*i)*w,z+.137,.082,.014,.008,DIM,HUSH,0.,.087)
	for d in [-1.,1.]:
		var shoulder=Vector3(clutch.x+d*.25*w,y-.459*w,z-.085)
		var joint=Vector3(clutch.x+d*.5*w,y-(.708+d*lean*.27)*w,z+.166*w)
		var wrist=Vector3(clutch.x+d*.412*w,y-(.55-d*lean*.84)*w,z+(.643-d*lean)*w)
		bar(neck,shoulder,.131*w,cloth,HUSH)
		bar(shoulder,joint,.114*w,cloth,HUSH)
		bar(joint,wrist,.08*w,cloth,HUSH)
		round_part(wrist.x,wrist.y,wrist.z,.174*w,.216*w,.117*w,"746552",PAPER,lean)
		for i in 4:
			var f=wrist+Vector3((i-1.5)*.034*w,.053*w,.015*w)
			var g=f+Vector3((i-1.5)*.027*w,(.12-.023*absf(i-1.5))*w,(.075+.036*i)*w)
			bar(f,g,.014*w,"9e8972",PAPER)
			bar(g,g+Vector3(-.014*w,-.035*w,.066*w),.011*w,"706251",PAPER)
	# Thin strips of punched paper trail below instead of legs.
	for i in 14:
		var dx=(i-6.5)*.046*w
		var top=y-.79*w
		var length=top-noise.randf_range(.042,.486)
		b(clutch.x+dx,top-.5*length,z+noise.randf_range(-.21,.07),.063*w,length,.047,inks[i%4],HUSH,0.,-.051+dx*.164)
		if i%4==1: b(clutch.x+dx,top-.337*length,z+.131,.028*w,.59*length,.014,"8c7960",PAPER,.024,dx*.162)

func press():
	moving=true
	frame("Carbon")
	silhouette(-.594,1.742,-.506,.34,.879,false)
	silhouette(.536,2.353,-.473,-.357,.932,false)
	silhouette(0.,1.973,0.,-.166,1.087,true)
	# The stamped slips are hung from a detached transfer rail.
	b(0,2.924,-.57,1.966,.122,.182,DIM,IRON)
	for i in 16:
		var x=(i-7.5)*.124
		var end=1.863+.432*sin(i*.77)
		b(x,(2.86+end)*.5,-.655,.041,2.86-end,.047,DIM,HUSH,0.,(i-7)*.011)
	for d in [-1.,1.]:
		b(.919*d,2.916,-.456,.095,.119,.091,"e58b47",BULB,.693)
	moving=false
