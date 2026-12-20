extends "res://crossgrade/stock.gd"
## Authoring functions only. The playable level loads the baked passage.scn.
const COLD:=Color("#86b9b2")
const SALT:=Color("#b8b8a7")
const MARL:=Color("#636358")
const UM:=Color("#685548")
const BLACK:=Color("#131f24")
const ECRU:=Color("#ede4ca")
const MUSTARD:=Color("#f1b34c")
const JADE:=Color("#397779")
const EXIT:=Color("#93dbad")
const ROW:=24
var planes:Array[StaticBody3D]=[]

func layout()->void:
	for n in 2:
		var slab:=StaticBody3D.new()
		slab.name="Departure" if n==0 else "Return"
		slab.basis=R.basis_for(n)
		slab.position=R.place(n,.0,.0,.0)
		root.add_child(slab)
		planes.append(slab)
		riser(slab,n)
		tiles(slab,n)
		land(slab,n)
	steel()
	well()
	index_board()
	outlet()

func riser(slab:StaticBody3D,n:int)->void:
	var u:=R.WIDTH*(n-.5)
	var d:= -12. if n==0 else 12.
	var h:float=R.terrain(n,d)
	var a:=atan2(R.RISE,R.RUN)
	var direction:=Vector3(a,.0,.0)
	var length:=Vector2(R.RISE,R.RUN).length()
	var centre:=Vector3(u,h,-d)
	solid(slab,centre+Vector3.DOWN.rotated(Vector3.RIGHT,a)*.168,Vector3(R.WIDTH,.336,length),direction)
	plate(slab,centre+Vector3.DOWN.rotated(Vector3.RIGHT,a)*.247,Vector3(R.WIDTH,.285,length),MARL,.153,direction)
	for i in ROW:
		var t:=(i+.5)/float(ROW)-.5
		var m:=centre+Vector3(.0,R.RISE*t,-R.RUN*t)
		plate(slab,m+Vector3.DOWN*.147,Vector3(R.WIDTH-.006,.294,R.RUN/ROW),SALT if i%3!=1 else LIME,.098)
		plate(slab,m+Vector3(.0,-.028,.166),Vector3(R.WIDTH-.033,.057,.016),DARK,.546)
		for z:float in [.042,.098,.122]:
			plate(slab,m+Vector3(.0,.002,z),Vector3(R.WIDTH-.104,.007,.016),SMOKE,.391)
		if i%6==0 or i==ROW-1:
			plate(slab,m+Vector3(.0,.009,.15),Vector3(R.WIDTH-.178,.012,.033),MUSTARD,.797)
		for side:float in [-1.,1.]:
			plate(slab,m+Vector3(side*2.134,.005,-.014),Vector3(.245,.015,.315),BLACK,.184)
			plate(slab,m+Vector3(side*2.134,.014,-.014),Vector3(.06,.009,.306),COLD if n==0 else MUSTARD,.846)
	for side:float in [-1.,1.]:
		var x:=u+side*2.371
		var p0:=Vector3(x,h-R.RISE*.5,-d+R.RUN*.5)
		var p1:=Vector3(x,h+R.RISE*.5,-d-R.RUN*.5)
		for i in 7:brace(slab,p0.lerp(p1,i/6.),.0,MUSTARD)
		for hh:float in [.554,1.043]:
			var v:=Vector3.UP*hh
			rod(slab,p0+v,p1+v,.079 if hh>1. else .037,TIN,.528)
			for j in 2:
				var t:=p0 if j==0 else p1
				rod(slab,t+v,t+v+Vector3.BACK*(.731 if j==0 else -.731),.076 if hh>1. else .036,TIN)
		solid(slab,centre+Vector3(side*2.477,.577,.0),Vector3(.338,1.237,length+.751),direction)
		plate(slab,centre+Vector3(side*2.523,.179,.0),Vector3(.121,.417,length+.047),KIT,.36,direction)
		plate(slab,centre+Vector3(side*2.454,.256,.0),Vector3(.049,.081,length),AQUA if n==0 else WARM,.827,direction)
	var sign0:=1. if n==1 else -1.
	var base:=R.RISE*sign0
	block(slab,Vector3(u,base-.189,-sign0*20.),Vector3(R.WIDTH,.378,8.),MARL if n==0 else UM,.101)
	var near_edge:=-3.19 if n==0 else -3.65
	var stretch:float=8.-near_edge
	block(slab,Vector3(u,-.189,-sign0*(near_edge+8.)*.5),Vector3(R.WIDTH,.378,stretch),Color("#737e79") if n==0 else Color("#907965"),.101)
	for xx:float in [-1.,1.]:
		var stripe:=Vector3(u+xx*2.164,.005,-sign0*(near_edge+8.)*.5)
		plate(slab,stripe,Vector3(.176,.012,stretch),Blackwash(),.185)
		plate(slab,stripe+Vector3.UP*.006,Vector3(.039,.014,stretch),COLD if n==0 else MUSTARD,.825)
		for part_id in 7:
			plate(slab,Vector3(u+xx*2.145,.024,-sign0*(6.+.276*part_id)),Vector3(.387,.014,.078),SALT,.593)
	for edge:float in [-1.,1.]:
		var xx:=u+2.363*edge
		for dn:float in [7.28,16.725]:
			var hh:float=R.terrain(n,dn*sign0)
			brace(slab,Vector3(xx,hh,-dn*sign0),.0,MUSTARD)

func Blackwash()->Color:return Color("#222e31")

func tiles(slab:StaticBody3D,n:int)->void:
	var sign0:=1. if n==1 else -1.
	var u:=R.WIDTH*sign0*.5
	var tint:=JADE if n==0 else SIENNA
	var top:=4.473 if n==0 else 6.823
	var low:= -3.297 if n==0 else -.401
	# The entrance canopy is stepped; the tall shaft opens at the upper landing.
	block(slab,Vector3(u,top+.077,-15.*sign0),Vector3(5.543,.154,18.026),MARL,.152)
	for side:float in [-1.,1.]:
		var x:=u+side*(R.WIDTH*.5+.118)
		block(slab,Vector3(x,(top+low)*.5,-15.*sign0),Vector3(.236,top-low,18.008),LIME,.193)
		for i in 9:
			var d:=sign0*(7.+i*2.)
			var h:float=R.terrain(n,d)
			plate(slab,Vector3(x-side*.126,h+.59,-d),Vector3(.031,1.96,1.996),tint,.194)
			plate(slab,Vector3(x-side*.143,h+1.581,-d),Vector3(.033,.073,2.),SALT,.338)
			for dy:float in [1.714,1.796]:
				plate(slab,Vector3(x-side*.147,h+dy,-d),Vector3(.024,.058,2.),tint,.412)
			if i%3==2:
				plate(slab,Vector3(x-side*.162,h+2.149,-d-.586),Vector3(.113,1.13,.338),SMOKE,.228)
				plate(slab,Vector3(x-side*.235,h+2.26,-d-.586),Vector3(.043,.194,.246),WARM if n else AQUA,.856)
				rod(slab,Vector3(x-side*.191,h+2.653,-d-.586),Vector3(x-side*.191,top,-d-.586),.042,DARK)
		for j in 13:
			if j%3==1:continue
			var d:=sign0*(6.425+1.31*j)
			var h:float=R.terrain(n,d)
			for k in 4:
				var stripe:=sin(j*7.512+k*2.641)*.174
				var r:=.38+absf(stripe)*3.3
				plate(slab,Vector3(x-side*.158,h+1.486-r*.5,-d+stripe),Vector3(.015,r,.013+absf(stripe)*.197),tint.darkened(.247),.383)
	var end_y:=R.RISE*sign0
	block(slab,Vector3(u,(end_y+top)*.5,-sign0*24.083),Vector3(5.426,top-end_y+.432,.166),SMOKE,.181)
	for i in 3:
		var d:=sign0*(7.17+5.71*i)
		var h:=R.terrain(n,d)+3.508
		plate(slab,Vector3(u,h+.264,-d),Vector3(R.WIDTH,.12,.317),DARK,.334)
		for side:float in [-1.,1.]:
			rod(slab,Vector3(u+side*2.228,h+.26,-d),Vector3(u+side*2.228,top,-d),.071,TIN)
			plate(slab,Vector3(u+side*1.947,h+.178,-d),Vector3(.231,.154,.213),tint,.336)
		light_group(slab,Vector3(u,h,-d),2.057,AQUA if n==0 else WARM,7.86,[1.54,.732,1.72][i])
	for x:float in [-1.95,-1.743,1.713]:
		tube(slab,Vector3(u+x,top-.22,-15.*sign0),.119 if x< -1.87 else .076,17.991,SMOKE if x<0. else BRASS,AZ)
		for i in 9:
			tube(slab,Vector3(u+x,top-.22,-sign0*(6.977+i*2.)),.161,.086,TIN,AZ)
	var z:=sign0* -15.838
	var board_h:=R.terrain(n,-z)+2.63
	plaque(slab,Vector3(u,board_h,z),Vector2(2.569,.535),"东渡地道　甲梯" if n==0 else "乙梯　出站口","DONGDU   /   A" if n==0 else "B   /   WAY OUT",.00518,.0,AQUA if n==0 else WARM)
	for i:float in [-1.,1.]:
		rod(slab,Vector3(u+i*1.071,board_h+.236,z),Vector3(u+i*1.071,top,z),.037,TIN)

func land(slab:StaticBody3D,n:int)->void:
	var sg:=1. if n==1 else -1.
	var u:=sg*R.WIDTH*.5
	var color0:=AQUA if n==0 else MUSTARD
	var ink:=TILE if n==0 else UM
	var rail_x:=.139*sg
	# Beside the band: the construction fence, not a paint-only stop.
	for j in 2:
		var dsign:=sg if j==0 else -sg
		var pole:=6.06 if j==0 else (3.089 if n==0 else 3.538)
		var dz:=(pole+R.HALF_BAND)*.5
		var l:=pole-R.HALF_BAND
		var center:=Vector3(rail_x,.555,-dsign*dz)
		solid(slab,center,Vector3(.219,1.28,l))
		plate(slab,center,Vector3(.103,.668,l),ink,.174)
		for hh:float in [.093,.974,1.119]:
			tube(slab,Vector3(rail_x,hh,-dsign*dz),.073,l,SMOKE if hh<1. else color0,AZ,.672)
		for k in 3:
			brace(slab,Vector3(rail_x,.0,-dsign*lerpf(R.HALF_BAND,pole,k*.5)),.0,color0)
	# Bottom of closed side. A forward fence; B backward fence.
	var end_z:=sg*(3.081 if n==0 else 3.521)
	var end0:=Vector3(u,.676,end_z)
	solid(slab,end0,Vector3(R.WIDTH,1.502,.163))
	plate(slab,end0,Vector3(R.WIDTH,.637,.101),ink,.352)
	for i in 6:brace(slab,Vector3(sg*(.122+.983*i),.0,end_z),.0,color0)
	for h:float in [.118,1.019,1.173]:tube(slab,Vector3(u,h,end_z),.074,R.WIDTH,TIN,AX)
	caution(slab,Vector3(u,.751,end_z-.082*sg),4.886,color0)
	for i in 2:
		var x:=sg*(3.682+.769*i)
		var p:=Vector3(x,.0,sg*1.626)
		tool_cone(slab,p)
	var text0:="甲　踏稳再换面" if n==0 else "乙　原处可折返"
	var text1:="A   /   CHANGE PLANE" if n==0 else "B   /   CROSS BACK"
	plaque(slab,Vector3(u,1.774,end_z-sg*.109),Vector2(2.967,.58),text0,text1,.00567,PI if n==1 else .0,color0)
	for side:float in [-1.,1.]:
		rod(slab,Vector3(u+side*1.141,.01,end_z),Vector3(u+side*1.141,1.991,end_z),.046,SMOKE)
	# Grip pads and shoe treads are visible with or without hints.
	var mat:=Vector3(sg*.914,.008,.0)
	plate(slab,mat,Vector3(1.522,.017,2.793),BLACK,.311)
	for row in 13:
		plate(slab,mat+Vector3(.0,.009,(row-6)*.201),Vector3(1.429,.016,.151),ink,.382)
	for sign0:float in [-1.,1.]:
		plate(slab,mat+Vector3(.0,.022,sign0*1.378),Vector3(1.533,.014,.056),color0,.856)
		plate(slab,mat+Vector3(sign0*.736,.023,.0),Vector3(.054,.016,2.731),color0,.856)
	for lane:float in [-1.,1.]:
		for i in 3:
			var pose:=Basis(Vector3.UP,(PI if n else .0)+sin((i+1)*11.183)*.151)
			var pos:=Vector3(sg*(1.409-.427*i),.033,lane*.727+(.124 if i%2==0 else -.124))
			shoe(slab,Transform3D(pose,pos),CHALK if lane>0. else color0,.837)
	# Matched rising tread bars; the actuator is the physical obstruction.
	var bolt:=part(slab,"Toe%d"%n,Vector3(sg*.039,.0,.0),1) as AnimatableBody3D
	solid(bolt,Vector3(.0,.096,.0),Vector3(.15,.213,R.HALF_BAND*2.))
	plate(bolt,Vector3(.0,.079,.0),Vector3(.144,.219,R.HALF_BAND*2.),DARK,.555)
	plate(bolt,Vector3(.0,.191,.0),Vector3(.144,.027,R.HALF_BAND*2.),color0,.803)
	for i in 16:plate(bolt,Vector3(sg*.074,.103,(i-7.5)*.266),Vector3(.011,.106,.108),MUSTARD,.741,Vector3(.262,.0,.0))
	if n==0:
		plaque(slab,Vector3(-.956,.713,end_z+.247),Vector2(1.562,.433),"E　换面站位","E   CROSS",.00422,.0,AQUA)
		slab.get_child(-1).set_meta("live_key",true)
		for side:float in [-1.,1.]:
			rod(slab,Vector3(-.956+side*.655,.699,end_z+.202),Vector3(-.956+side*.655,.699,end_z),.043,TIN)
	# Narrow repair niche to the right of the plumb sight forces B to leave on foot.
	if n==1:
		var mount:=Vector3(.696,1.747,-3.47)
		block(slab,mount,Vector3(1.411,3.494,.299),TILE,.196)
		plate(slab,mount+Vector3(.0,.0,.159),Vector3(1.264,3.344,.025),KIT,.354)
		for i in 11:plate(slab,mount+Vector3(.0,.471+i*.088,.18),Vector3(.831,.036,.019),BLACK,.316)
		plaque(slab,mount+Vector3(.0,-.568,.22),Vector2(1.114,.373),"乙梯","B",.00577,.0,WARM)
		plaque(slab,mount+Vector3(.0,-1.009,.226),Vector2(1.366,.403),"E　换面站位","E   CROSS",.00396,.0,WARM)
		slab.get_child(-1).set_meta("live_key",true)
		caution(slab,mount+Vector3(.0,-1.321,.179),1.216,MUSTARD)

func steel()->void:
	var a:=PI*.5/R.LEAVES
	var len0:=2.*R.RADIUS*tan(a*.5)
	for i in R.LEAVES:
		var q:=(i+.5)*R.ARC/R.LEAVES
		var frame:=R.pose(q)
		var p:=R.foot(q,.0)
		var rot:=frame.get_euler()
		solid(root,p-frame.y*.096,Vector3(len0+.0006,.192,2.*R.HALF_BAND),rot)
		plate(root,p-frame.y*.098,Vector3(len0-.002,.196,2.*R.HALF_BAND),TILE if i%3==0 else SMOKE,.541,rot)
		plate(root,p-frame.x*len0*.361+frame.y*.007,Vector3(.018,.014,2.*R.HALF_BAND),TIN,.555,rot)
		for side:float in [-1.,1.]:
			plate(root,p+frame.y*.014+Vector3.BACK*side*1.365,Vector3(len0,.018,.071),AQUA if i<16 else MUSTARD,.872,rot)
			for z:float in [1.564,2.139]:
				tube(root,p+frame.y*.021+Vector3.BACK*side*z,.039,.037,BRASS,rot,.656)
			plate(root,p+frame.y*.046+Vector3.BACK*side*2.09,Vector3(len0,.16,.171),BLACK,.481,rot)
			if i in [3,7,11,15,19,23,27]:
				shoe(root,Transform3D(frame,p+frame.y*.028+Vector3.BACK*(side*.727+(.131 if (i/4)%2==0 else -.131))),CHALK if side>0. else MUSTARD,.791)
	for edge:float in [-1.,1.]:
		for h:float in [.45,1.073]:
			var last:=R.foot(.0,edge*2.071)+R.pose(.0).y*h
			for j in range(1,17):
				var q:=j*R.ARC/16.
				var next:=R.foot(q,edge*2.071)+R.pose(q).y*h
				rod(root,last,next,.083 if h>1. else .036,MUSTARD if h>1. else TIN,.687)
				if j%4==0:rod(root,next,R.foot(q,edge*2.071),.064,BRASS)
				last=next
		rod(root,R.foot(.0,edge*2.071),R.foot(.0,edge*2.071)+Vector3.UP*1.073,.073,TIN)

func well()->void:
	# A single rectangular concrete envelope. Each stair opens on a different edge.
	block(root,Vector3(-5.291,4.181,.0),Vector3(.222,8.449,12.122),LIME,.193)
	block(root,Vector3(-.991,8.488,.0),Vector3(8.609,.217,12.12),MARL,.147)
	block(root,Vector3(1.631,4.181,6.127),Vector3(3.281,8.446,.254),JADE,.187)
	block(root,Vector3(-2.586,6.46,6.127),Vector3(5.195,3.939,.254),MARL,.144)
	block(root,Vector3(-1.651,1.618,-6.127),Vector3(9.707,3.24,.254),UM,.187)
	block(root,Vector3(-4.406,5.776,-6.127),Vector3(1.608,5.212,.254),MARL,.144)
	# Close the service voids on both sides of the steel band. The same
	# corner is visible from both landings. Use real louvres, not pure black.
	for side:float in [-1.,1.]:
		var v:=Vector3(1.631,1.597,side*2.68)
		plate(root,v,Vector3(3.245,3.277,.098),KIT,.154)
		for i in 16:
			plate(root,v+Vector3(.0,(i-7.5)*.192,-side*.064),Vector3(3.17,.082,.056),SMOKE if i%4==0 else DARK,.543,Vector3(.481*side,.0,.0))
		for i in 4:
			plate(root,v+Vector3((i-1.5)*.793,.0,-side*.121),Vector3(.045,3.163,.028),TIN,.423)
		for i in 8:
			var q:=(i+.5)*R.ARC/8.
			var b:=R.pose(q)
			plate(root,R.foot(q,side*2.325)-b.y*.152,Vector3(.501,.429,.218),SMOKE,.375,b.get_euler())
			plate(root,R.foot(q,side*2.251)-b.y*.057,Vector3(.436,.044,.023),BRASS,.681,b.get_euler())
	# Filled shafts hidden behind the construction fences.
	plate(root,Vector3(1.608,-.718,.0),Vector3(3.209,.224,12.),BLACK,.146)
	plate(root,Vector3(3.873,1.631,.0),Vector3(.165,3.303,12.),BLACK,.146)
	plate(root,Vector3(-2.589,-.101,-4.596),Vector3(5.158,.198,2.808),TILE,.159)
	plate(root,Vector3(3.304,5.787,4.838),Vector3(.217,5.189,2.352),UM,.159)
	for side:float in [-1.,1.]:
		for hh:float in [.364,2.191,4.468,6.294,8.118]:
			plate(root,Vector3(-5.096,hh,side*2.85),Vector3(.187,.131,5.613),SMOKE,.388)
		for x:float in [-3.731,-1.272,1.179]:
			tube(root,Vector3(x,7.796,side*3.035),.181,5.938,TILE if side>0. else UM,AZ)
			tube(root,Vector3(x,7.796,side*3.124),.253,.114,BRASS,AZ)
		for zi:float in [1.974,4.527]:
			plate(root,Vector3(-1.076,7.451,side*zi),Vector3(8.38,.168,.191),SMOKE,.364)
			plate(root,Vector3(-1.076,7.353,side*zi),Vector3(8.38,.036,.244),BRASS,.548)
			for x:float in [-4.877,-2.15,.473,2.81]:rod(root,Vector3(x,7.498,side*zi),Vector3(x,8.385,side*zi),.086,TIN)
	for u:float in [.324,2.771]:
		rod(root,Vector3(u,7.354,1.974),Vector3(u,5.991,1.667),.031,BLACK)
	light_group(root,Vector3(1.547,5.966,1.67),2.752,AQUA,8.14,1.88)
	# Two families of lights, visibly wired in perpendicular directions.
	for n in 2:
		var sg:=1. if n else -1.
		var slab:=planes[n]
		var col:=MUSTARD if n else COLD
		for i in 4:
			var z:= -sg*(1.327+i*.89)
			plate(slab,Vector3(sg*5.093,1.378,z),Vector3(.148,2.666,.068),KIT,.311)
			plate(slab,Vector3(sg*4.997,1.697,z),Vector3(.039,1.641,.054),col,.931)
		ambient(slab,Vector3(sg*4.421,1.66,-sg*2.714),1.314,5.371,WARM if n else AQUA)
		plate(slab,Vector3(sg*5.13,1.643,-sg*.325),Vector3(.095,3.28,11.218),SIENNA if n else TILE,.193)
		tube(slab,Vector3(sg*4.951,.256,.0),.11,11.892,TIN,AZ)
		tube(slab,Vector3(sg*4.954,3.238,.0),.062,11.892,SMOKE,AZ)
		plaque(slab,Vector3(sg*5.049,1.716,sg*1.582),Vector2(2.279,.653),"东渡　甲梯" if not n else "东渡　乙梯","DONGDU  /  A" if not n else "DONGDU  /  B",.00621,-sg*PI*.5,col)
		# Unspooled work cord and an enamel reel stand away from the crossing.
		var reel:=Vector3(3.829*sg,.352,sg*2.301)
		tube(slab,reel,.553,.429,DARK,AX)
		for i in 7:tube(slab,reel+Vector3.RIGHT*.058*(i-3),.577,.054,SIENNA if n else BRASS,AX)
		for side:float in [-1.,1.]:
			tube(slab,reel+Vector3.RIGHT*(side*.236),.696,.051,KIT,AX)
			tube(slab,reel+Vector3.RIGHT*(side*.268),.157,.063,TIN,AX)
		solid(slab,reel,Vector3(.521,.701,.68))
		line(slab,reel+Vector3(.0,.068,-sg*.242),Vector3(3.468*sg,.024,sg*1.894),.022,BLACK,.053)
		for i in 3:
			var q:=Vector3((2.752+.238*(i%2))*sg,.123+i*.244,sg*2.718)
			plate(slab,q,Vector3(1.085,.226,.566),MARL,.242,Vector3(.0,.019*i*sg,.0))
			for j:float in [-1.,1.]:plate(slab,q+Vector3(j*.304,.0,.0),Vector3(.027,.243,.59),SMOKE,.498)
		solid(slab,Vector3(2.844*sg,.339,2.718*sg),Vector3(1.192,.697,.593))

func tool_cone(slab:StaticBody3D,p:Vector3)->void:
	plate(slab,p+Vector3.UP*.032,Vector3(.417,.064,.417),BLACK,.381)
	for i in 10:
		tube(slab,p+Vector3.UP*(.087+.057*i),.322-.024*i,.058,ECRU if i in [3,4,7] else FIRE,Vector3.ZERO,.646)
	solid(slab,p+Vector3.UP*.29,Vector3(.339,.586,.339))

func index_board()->void:
	var m:=R.HINGE
	var body:=R.FRAME+Vector3.FORWARD*.262
	# The plumb assembly is a single object in the shaft, never parented to the camera.
	block(root,body,Vector3(2.719,2.787,.128),BLACK,.532)
	plate(root,body+Vector3.BACK*.071,Vector3(2.586,2.632,.046),MARL,.177)
	# Stand the face off the existing backing plate. Otherwise the edge of
	# the service louvre hides the stationary weight from the B landing.
	var dial:=body+Vector3.BACK*(.117+R.STANDOFF)
	for x:float in [-.761,.761]:
		for y:float in [-.761,.761]:
			var v:=body+Vector3(x,y,.104)
			tube(root,v+Vector3.BACK*R.STANDOFF*.5,.085,R.STANDOFF,TIN,AZ)
	tube(root,dial,2.457,.039,KIT,AZ,.376)
	tube(root,dial+Vector3.BACK*.023,2.302,.018,BLACK,AZ,.338)
	for n in 48:
		var a:=TAU*n/48.
		var offset:=Vector3.DOWN.rotated(Vector3.BACK,a)
		var b:=.221 if n%12==0 else (.123 if n%3==0 else .047)
		plate(root,dial+offset*(1.211-b*.5)+Vector3.BACK*.043,Vector3(.04 if n%3==0 else .017,b,.014),CHALK if n%12==0 else TIN,.749,Vector3(.0,.0,a))
	for n in 2:
		var unit:=Vector3.DOWN if n==0 else Vector3.LEFT
		var col:=AQUA if n==0 else MUSTARD
		plate(root,dial+unit*.716+Vector3.BACK*.047,Vector3(.077,.974,.013) if n==0 else Vector3(.974,.077,.013),col,.847)
		tube(root,dial-unit*.847+Vector3.BACK*.052,.193,.013,col,AZ,.797)
		tube(root,dial-unit*.847+Vector3.BACK*.064,.108,.016,BLACK,AZ,.349)
	for side:float in [-1.,1.]:
		rod(root,body+Vector3(side*1.194,1.248,.0),Vector3(body.x+side*1.194,7.354,body.z),.053,TIN)
		plate(root,body+Vector3(side*1.284,.0,.09),Vector3(.067,2.697,.041),TIN,.451)
		for sign0:float in [-1.,1.]:
			tube(root,body+Vector3(side*1.262,sign0*1.286,.132),.069,.056,DARK,AZ)
	tube(root,m+Vector3.FORWARD*.047,.255,.131,TIN,AZ)
	var arm:=part(root,"Plumb",m)
	tube(arm,Vector3(.0,-.503,.0),.041,1.009,YELLOW,Vector3.ZERO,.822)
	for side:float in [-1.,1.]:
		tube(arm,Vector3(side*.023,-.43,.0),.012,.817,WARM,Vector3.ZERO,.861)
	tube(arm,Vector3(.0,-.925,.0),.128,.126,TIN)
	tube(arm,Vector3(.0,-1.019,.0),.257,.149,FIRE,Vector3.ZERO,.842)
	for i in 5:
		tube(arm,Vector3(.0,-1.105-.023*i,.0),.238-.046*i,.024,CORAL,Vector3.ZERO,.724)
	tube(arm,Vector3(.0,-1.073,.0),.266,.039,CHALK,Vector3.ZERO,.849)
	tube(root,m+Vector3.BACK*.052,.146,.094,BRASS,AZ)
	plaque(root,body+Vector3(.0,1.663,.0),Vector2(2.554,.415),"铅垂　校线","PLUMB CHECK",.00573,.0,WARM)
	ambient(root,m+Vector3(.228,.395,.914),.899,3.982,WARM)

func outlet()->void:
	var slab:=planes[1]
	var y:=R.RISE
	var z:=R.SHUTTER_Z
	var x:=R.LATCH.x
	var base:=Vector3(x,y,z)
	for side:float in [-1.,1.]:
		var w:=x-1.379 if side<.0 else R.WIDTH-x-1.379
		var post:=base+Vector3(side*(1.379+.5*w),1.944,.0)
		block(slab,post,Vector3(w,4.028,.723),TILE,.174)
		plate(slab,base+Vector3(side*1.402,1.391,.442),Vector3(.136,2.782,.101),TIN,.453)
		plate(slab,base+Vector3(side*1.413,1.711,.51),Vector3(.073,1.303,.056),EXIT,.895)
	var mask:=base+Vector3(.0,3.242,.124)
	block(slab,mask,Vector3(2.806,1.052,.503),BLACK,.31)
	plaque(slab,mask+Vector3(.0,-.164,.298),Vector2(2.62,.531),"出口　乙梯","EXIT   /   B",.00618,.0,EXIT)
	var door:=part(slab,"Shutter",base,1) as AnimatableBody3D
	solid(door,Vector3(.0,1.37,.0),Vector3(2.784,2.754,.159))
	for i in 19:
		var p:=Vector3(.0,i*.147+.077,.0)
		plate(door,p,Vector3(2.781,.139,.161),SMOKE,.494)
		plate(door,p+Vector3(.0,-.023,.087),Vector3(2.778,.026,.041),TIN,.525)
	caution(door,Vector3(.0,.249,.112),2.678,MUSTARD)
	var h:=part(door,"Pull",Vector3(.0,1.079,.163))
	tube(h,Vector3(.0,.0,.126),.073,.794,WARM,AX,.796)
	for side:float in [-1.,1.]:tube(h,Vector3(side*.364,.0,.012),.068,.296,BRASS,AZ)
	plaque(door,Vector3(.0,1.445,.165),Vector2(1.567,.397),"E　提起卷门","E   LIFT",.00433)
	door.get_child(-1).set_meta("live_key",true)
	light_group(slab,base+Vector3(.0,3.249,-1.674),1.696,AQUA,5.733,1.677)
	plate(slab,base+Vector3(.0,1.26,-2.86),Vector3(3.272,2.645,.041),JADE,.183)
	plaque(slab,base+Vector3(.0,1.629,-2.78),Vector2(2.43,.568),"通　行","OPEN",.00534)
