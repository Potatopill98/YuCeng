extends "res://expansionjoint/forms.gd"
## Offline stock. Both hall decks, the inspection ledges, each leaf,
## and each safety gate carry the same geometry their solids describe.
const HALF:=10.238
const EDGE:=1.128
const LOOK:=4.712
const OPENING:=2.143
const PLINTH:=.643

func layout()->void:
	block(root,Vector3(.0,2.37,14.66),Vector3(20.87,9.061,.492),LIME,.196)
	block(root,Vector3(.0,2.37,-38.115),Vector3(20.87,9.061,.438),LIME,.196)
	concourse(R.ACCESS,14.64,0)
	concourse(R.AXIS[1].z+R.ACCESS,-R.ACCESS,1)
	concourse(-38.03,R.AXIS[1].z-R.ACCESS,2)
	for side:float in [-1.,1.]:
		block(root,Vector3(HALF*side,1.3,-11.76),Vector3(.55,12.991,52.131),Color("#828878"),.172)
		for j in 12:
			var z:=11.948-j*4.298
			var area:=Vector3(side*(HALF-.312),3.87,z)
			plate(root,area,Vector3(.319,8.581,.541),SMOKE,.156)
			plate(root,area+Vector3(.0,-2.98,-1.918),Vector3(.109,2.214,3.761),TILE,.185)
			for level in 3:
				var frame:=area+Vector3(-side*.062,.39+level*.652,-2.11)
				plate(root,frame,Vector3(.111,.578,3.417),DARK,.469)
				for pane in 7:
					var c:=Color("#4c5c5c") if (pane+2*j+level)%7==0 else Color("#657e80")
					if j in [3,7,10]:c=Color("#94aba3")
					plate(root,frame+Vector3(-side*.072,.0,(pane-3)*.475),Vector3(.041,.486,.435),c,.811)
			if j%2==0 and side>0.:
				plate(root,Vector3(.0,6.965,z),Vector3(20.66,1.071,.639),Color("#878e81"),.19)
				for k:float in [-1.,1.]:
					var col:=Vector3(k*6.12,3.316,z)
					plate(root,col,Vector3(.814,7.41,.834),Color("#959383"),.185)
					plate(root,col+Vector3.UP*2.784,Vector3(1.461,.597,1.252),Color("#797c72"),.167)
					plate(root,col-Vector3.UP*2.558,Vector3(.853,1.568,.881),MOSS,.302)
					solid(root,col,Vector3(.857,7.41,.888))
	plate(root,Vector3(.0,H,-11.703),Vector3(20.67,.302,52.477),Color("#696e65"),.206)
	for k in 10:
		plate(root,Vector3((k-4.5)*1.992,H-.174,-11.7),Vector3(.141,.412,52.51),SMOKE,.16)
	# A single black cable descends off rhythm at the second joint.
	for k in 4:
		var x:=-4.28+.172*k
		for m in 6:
			var a:=Vector3(x,5.791-k*.11,11.948-8.596*m)
			line(root,a,a+Vector3.FORWARD*8.596,.041+.009*k,ANCHOR,.434+.096*k+(1.386 if k==2 and m==4 else .0))
			plate(root,a+Vector3.UP*.51,Vector3(.063,1.156,.061),KIT,.481)
	for i in 2:
		span(i)
	inspection()
	destination()

func concourse(lo:float,hi:float,id:int)->void:
	var z:=(lo+hi)*.5
	var depth:=hi-lo
	var slab:=Vector3(.0,-.479,z)
	block(root,slab,Vector3(20.41,.958,depth),Color("#929386"),.089)
	for side:float in [-1.,1.]:
		var x:=side*8.731
		var p:=Vector3(x,1.891,z)
		if id!=1 or side>0.:
			# Numbered service cabinets are fixed outside playable paths.
			block(root,p,Vector3(1.268,3.781,3.867),Color("#44534c"),.285)
			for i in 5:
				var door:=p+Vector3(-side*.656,.0,(i-2)*.734)
				plate(root,door,Vector3(.064,3.44,.707),Color("#727865"),.326)
				for m in 4:
					plate(root,door+Vector3(-side*.035,1.054+m*.072,.0),Vector3(.027,.036,.522),DARK,.332)
				plate(root,door+Vector3(-side*.061,-.499,-.303),Vector3(.051,.291,.04),BRASS,.565)
				plate(root,door+Vector3(-side*.037,.39,.0),Vector3(.019,.092,.209),PAPER,.666)
		for k in 3:
			var near:=Vector3(side*(5.183+k*.119),.002,z)
			plate(root,near,Vector3(.026,.004,depth-.196),TIN,.571)
	lamps(root,Vector3([-1.62,2.68,-3.27][id],4.541,z),3.88,id==1,8.381,1.088 if id!=1 else 1.289)
	if id==0:
		plaque(root,Vector3(-1.83,3.513,6.348),Vector2(5.199,.882),"市政副楼　·　甲缝","ANNEX   /   A",.00947)
		# Riveted to the first span's side rail; never follows the screen.
		plaque(root,Vector3(2.135,.955,7.202),Vector2(2.897,.497),"等板直过　/　沿墙绕行","WAIT FOR DECK   /   WALL PATH",.00567)
		plaque(root,Vector3(5.137,1.452,7.184),Vector2(2.544,.61),"绕行　→","WALKWAY   →",.00729)
		lamps(root,Vector3(6.91,3.827,6.611),2.366,true,6.012,.93)
	elif id==1:
		plaque(root,Vector3(1.83,3.509,-16.872),Vector2(5.23,.882),"连廊　·　乙缝","LINK   /   B",.00947)
		plaque(root,Vector3(-4.523,1.486,-16.158),Vector2(2.482,.61),"←　绕行","←   WALKWAY",.00732)
		lamps(root,Vector3(-6.775,3.572,-15.126),2.771,false,6.971,1.146)
		var low:=Vector3(.058,.519,-11.457)
		# Low baffle and a motor spool give the middle landing a dogleg.
		block(root,low,Vector3(4.608,1.038,1.087),Color("#6e786f"),.183)
		plate(root,low+Vector3.UP*.511,Vector3(4.724,.089,1.173),LIME,.551)
		for k in 3:
			var reel:=Vector3(-1.41+1.429*k,1.572,-11.453)
			for s:float in [-1.,1.]:
				tube(root,reel+Vector3.RIGHT*s*.357,1.024,.073,SIENNA,AX,.389)
				tube(root,reel+Vector3.RIGHT*s*.397,.292,.054,BRASS,AX)
			tube(root,reel,.773,.712,ANCHOR,AX,.319)
			for j in 10:tube(root,reel+Vector3.RIGHT*(j-4.5)*.062,.792,.027,DARK,AX)
		solid(root,Vector3(.0,1.55,-11.46),Vector3(3.69,1.018,.927))
	else:
		plaque(root,Vector3(-3.165,1.411,-30.692),Vector2(2.605,.618),"量缝口","SURVEY BAY",.00678,PI)
		lamps(root,Vector3(3.771,4.123,-32.977),3.311,false,6.3,.837)

func span(i:int)->void:
	var at:Vector3=R.AXIS[i]
	var side_x:float=R.LEDGE[i]
	var mid:=at.x
	var lo:=minf(mid-R.WIDTH,side_x-EDGE)
	var hi:=maxf(mid+R.WIDTH,side_x+EDGE)
	var first:=minf(mid+R.WIDTH,side_x+EDGE)
	var second:=maxf(mid-R.WIDTH,side_x-EDGE)
	var c:=Vector3(side_x,.0,at.z)
	# This deck is continuous. No controller can retract it.
	block(root,c-Vector3.UP*.231,Vector3(EDGE*2.,.462,R.ACCESS*2.),Color("#707b75"),.069)
	for side:float in [-1.,1.]:
		var root_y:=side*R.ACCESS
		var pos:=at+Vector3.BACK*root_y
		rail(Vector3(-9.995,.0,pos.z),Vector3(lo,.0,pos.z))
		rail(Vector3(hi,.0,pos.z),Vector3(9.995,.0,pos.z))
		rail(Vector3(first,.0,pos.z),Vector3(second,.0,pos.z))
		# Cover the socket by 17 cm. The higher lip is the translating slab.
		var end:=R.LEAF-.173
		var apr:=(end+R.ACCESS)*.5
		block(root,at+Vector3(.0,-.337,apr*side),Vector3(R.WIDTH*2.,.668,R.ACCESS-end),Color("#858879"),.077)
		var x:=R.WIDTH*side
		rail(at+Vector3(x,.0,-R.ACCESS),at+Vector3(x,.0,R.ACCESS))
		var gutter:=x-signf(x)*.177
		plate(root,at+Vector3(gutter,.004,apr*side),Vector3(.105,.012,R.ACCESS-end-.049),ORANGE,.661)
		for k in 2:
			var guide:=at+Vector3(x,-.692,.0)
			plate(root,guide+Vector3.UP*(-.19*k),Vector3(.057+.081*k,.178-.104*k,13.961),SMOKE,.563)
		for u in 7:
			var support:=at+Vector3(x+side*.08,-1.128,(u-3)*2.1)
			surface(root,support,support+Vector3(side*.517,-1.728,-.611),Vector2(.134,.166),KIT)
		var edge_x:=side_x+side*EDGE
		if i==0 or side<0.:
			rail(Vector3(edge_x,.0,at.z-R.ACCESS),Vector3(edge_x,.0,at.z+R.ACCESS),true)
		else:
			for t:float in [-1.,1.]:
				rail(Vector3(edge_x,.0,at.z+t*R.ACCESS),Vector3(edge_x,.0,at.z+t*OPENING),true)
				rail(Vector3(edge_x,.0,at.z+t*OPENING),Vector3(-LOOK,.0,at.z+t*OPENING),true)
			rail(Vector3(-LOOK,.0,at.z-OPENING),Vector3(-LOOK,.0,at.z+OPENING))
			block(root,Vector3((edge_x-LOOK)*.5,-.224,at.z),Vector3(-LOOK-edge_x,.448,OPENING*2.),Color("#869689"),.085)
		var line_pos:=Vector3(edge_x-side*.212,.005,at.z)
		plate(root,line_pos,Vector3(.047,.01,14.178),PAPER,.651)
		for d in 8:
			plate(root,line_pos+Vector3(-side*.09,.001,(d-3.5)*1.769),Vector3(.071,.011,.61),PAPER,.652)
		leaf(i,side)
		beacon(i,side)
	# Open shaft. A distant grille and a few angled struts give parallax.
	plate(root,at+Vector3(-mid,-6.27,.0),Vector3(20.32,.681,14.231),Color("#1d2424"),.19)
	for k in 12:
		plate(root,at+Vector3(-8.27+1.473*k,-5.779,.0),Vector3(.157,.482,13.681),KIT,.396)
	for q:float in [-1.,1.]:
		var z:=at.z+q*3.616
		var anchor:=Vector3(mid+q*3.107,4.78,z)
		plate(root,anchor,Vector3(.133,4.016,.143),DARK,.411)
		plate(root,Vector3(mid,3.94,z),Vector3(6.372,.201,.176),KIT,.449)
		plate(root,Vector3(mid,3.171,z),Vector3(6.372,.123,.132),SMOKE,.419)
		for j in 10:
			var from:=Vector3(mid-3.081+j*.613,3.216 if j%2==0 else 3.916,z)
			surface(root,from,from+Vector3(.613,.701 if j%2==0 else -.701,.0),Vector2(.076,.051),KIT)
	lamps(root,at+Vector3(.0,4.114,.371),3.28,i==0,7.104,1.218)
	lamps(root,c+Vector3(.0,3.871,.361),1.93,i==1,6.118,1.056)
	ambient(root,at+Vector3(.1,-1.831,.014),.795,5.721,Color("#ffa562") if i==1 else Color("#8398ad"))
	var o:=at+Vector3(-3.58,-1.012,.0)
	ambient(root,o,.657,6.43,Color("#b6d9de"))
	for j in 5:
		var mast:=Vector3(-3.891+.182*j,-1.012,(2*j-4)*.687)
		line(root,at+mast+Vector3(.0,.0,4.021),at+mast-Vector3(.0,.0,4.021),.071,DARK,2.174-.136*j)
	for k:float in [-1.,1.]:
		var pair:=at+Vector3(k*3.11,3.94,.0)
		plate(root,pair,Vector3(.103,.176,7.46),SMOKE,.381)
		for j in 2:
			line(root,pair+Vector3(.132*j,.0,-3.67),pair+Vector3(.132*j,.0,3.67),.044,ANCHOR,.648+j*.457)

func leaf(i:int,side:float)->void:
	var id:="Leaf%d%s"%[i,"F" if side<0. else "N"]
	var n:=part(root,id,R.AXIS[i],1) as AnimatableBody3D
	var p:=Vector3(.0,-.285,R.LEAF*side*.5)
	block(n,p,Vector3(R.WIDTH*2.,.57,R.LEAF),Color("#949381"),.26)
	for k:float in [-1.,1.]:
		var r:=p+Vector3(k*(R.WIDTH-.152),-.077,.0)
		plate(n,r,Vector3(.168,.724,R.LEAF-.019),SMOKE,.56)
		for d in 7:
			var bolt:=r+Vector3(.0,.369,(d-3)*.513)
			tube(n,bolt,.081,.034,TIN)
		plate(n,Vector3(k*1.933,.008,side*1.811),Vector3(.064,.016,3.54),Color("#e5aa56"),.799)
		plate(n,Vector3(k*1.786,.006,side*1.811),Vector3(.039,.012,3.54),PAPER,.687)
	for k in 3:
		var x:=(k-1)*1.372
		surface(n,p+Vector3(x,-.285,-1.722),p+Vector3(x,-.285,1.722),Vector2(.203,.231),DARK)
	plate(n,Vector3(.0,-.125,.083*side),Vector3(4.946,.259,.165),DARK,.554)
	plate(n,Vector3(.0,.005,.383*side),Vector3(4.45,.021,.301),DARK,.466)
	for k in 16:
		var x:=(k-7.5)*.26
		plate(n,Vector3(x,.021,.382*side),Vector3(.122,.012,.337),ORANGE,.893,Vector3(.0,side*.551,.0))
	for k in 6:
		plate(n,Vector3((k-2.5)*.455,.007,.798*side),Vector3(.365,.014,.058),TIN,.59)
	# Each side has a separate white chalk mark on its exposed vertical face.
	# It is deliberately below the walk surface, never another luminous bridge.
	var ink:=Vector3(-R.WIDTH-.018,R.LINE_Y,R.LEAF*side*.5)
	chalk(n,ink,R.LEAF,side*1.309)
	for k in 2:
		plate(n,Vector3(ink.x-.008,ink.y+.023,side*(.151+.054*k)),Vector3(.009,.171-.018*k,.016),CHALK,.926,Vector3(.352-.107*k,.0,.0))
	# A heavy tooth descends to the nearby fixed ruler rather than
	# overlapping the chalk or implying the ruler is being carried.
	plate(n,Vector3(-R.WIDTH-.026,-.463,side*.071),Vector3(.103,.361,.095),ORANGE,.77)
	plate(n,Vector3(-R.WIDTH-.211,-.611,side*.071),Vector3(.386,.051,.095),ORANGE,.763)

func beacon(i:int,side:float)->void:
	var suffix:="%d%s"%[i,"F" if side<0. else "N"]
	var gate:=part(root,"Gate"+suffix,R.AXIS[i]+Vector3(.0,R.HEIGHT,R.GATE*side),1) as AnimatableBody3D
	solid(gate,Vector3(.0,-R.HEIGHT*.5,.0),Vector3(4.936,R.HEIGHT,.139))
	plate(gate,Vector3(.0,-.637,.0),Vector3(4.928,.128,.136),DARK,.423)
	plate(gate,Vector3(.0,-.071,.0),Vector3(4.928,.151,.133),Color("#d8a263"),.613)
	plate(gate,Vector3(.0,-1.151,.0),Vector3(4.928,.229,.126),SMOKE,.368)
	for k in 17:
		var x:=(k-8)*.279
		plate(gate,Vector3(x,-.693,.0),Vector3(.047,1.278,.043),TILE,.49)
		plate(gate,Vector3(x,-.068,.0),Vector3(.136,.153,.141),DARK,.43,Vector3(0.,.0,-.475))
	var ang:=PI if side<0. else .0
	plaque(gate,Vector3(.0,-.629,.103*side),Vector2(1.77,.328),"缝开　止步","OPEN GAP",.00467,ang,Color("#ffda8d"))
	# Guide lights move with the gate slots, not with the user's gaze.
	for end:float in [-1.,1.]:
		var p:Vector3=R.AXIS[i]+Vector3(end*(R.WIDTH+.047),.732,R.GATE*side)
		block(root,p,Vector3(.188,1.471,.343),SMOKE,.338)
		plate(root,p+Vector3.UP*.784,Vector3(.235,.119,.376),KIT,.486)
		var lamp:=p+Vector3(.0,.867,.0)
		plate(root,lamp,Vector3(.143,.044,.261),PAPER,.989)
		var pin:=Vector3(.0,-.641,.211*side)
		plate(root,p+pin,Vector3(.191,.116,.041),ORANGE,.76)
	var lamp_group:=part(root,"Clear"+suffix,Vector3(R.AXIS[i].x,1.551,R.AXIS[i].z+side*R.GATE))
	for q:float in [-1.,1.]:
		for m in 2:
			plate(lamp_group,Vector3(q*2.539,.082+m*.168,.0),Vector3(.124,.127,.169),GLOW,.998)
	var ref:=part(root,"Cap"+suffix,Vector3(R.AXIS[i].x,.0,R.AXIS[i].z+side*R.GATE))
	for q:float in [-1.,1.]:
		plate(ref,Vector3(q*2.265,.051,.0),Vector3(.231,.113,.271),BRASS,.548)
		plate(ref,Vector3(q*2.265,.128,.0),Vector3(.151,.069,.141),GLOW,.991)
	# Keep this detail below toe height, within the solid rail margin.

# Bake broken-edge deposits into the existing mesh batch. The dry centre
# always joins; powder, pressure and the pitch of the hand vary independently.
# No mesh rebuild at runtime, no transparent overlay, no shadow or collision.
func chalk(host:Node3D,at:Vector3,length:float,seed0:float)->void:
	var steps:=29
	var dz:=length/steps
	var y0:=.0
	for j in steps:
		var t:=j+seed0
		var z0:=(-.5*length)+(j+.5)*dz
		var y1:=(.009*sin(t*.907)+.004*cos(t*2.426)) if j+1<steps else .0
		var h:=.033+.007*cos(t*1.638)+.004*sin(2.961*t)
		var shade:=CHALK.lerp(Color("#cbbf9d"),.27+.27*cos(t*2.319))
		var y:=(y0+y1)*.5
		var tilt:=-atan2(y1-y0,dz)
		var pos:=at+Vector3(.00073*float(j%2),y,z0)
		plate(host,pos,Vector3(.007,h,dz+.004),shade,.929,Vector3(tilt,.0,.0))
		var d:=1. if sin(t*4.037)>.0 else -1.
		var drag:=Vector3(-.002,h*d*.61,dz*.14*cos(t*3.11))
		plate(host,pos+drag,Vector3(.006,.011+.009*absf(sin(t*2.367)),dz*(.56+.33*cos(t*1.098))),CHALK,.935,Vector3(tilt*.91+.084*sin(t),.0,.0))
		if j%3!=1:
			var dust:=Vector3(-.002,d*(.038+.029*absf(sin(t*4.417))),dz*.21*sin(t*.73))
			plate(host,pos+dust,Vector3(.005,.017+.006*cos(t*5.691),dz*(.193+.091*sin(t*2.27))),shade,.911,Vector3(.331*sin(t*.92),.0,.0))
		y0=y1

func inspection()->void:
	var p:=Vector3(R.RULER_X,R.RULER_Y,R.AXIS[1].z)
	plate(root,p,Vector3(.113,.276,5.978),Color("#3e4b49"),.469)
	for n in range(-27,28):
		var cut:=(n%5)==0
		var h:=.171 if cut else .076
		plate(root,p+Vector3(-.063,.109-h*.5,n*.099),Vector3(.025,h,.038 if cut else .023),ORANGE if n==0 else PAPER,.849)
	for s:float in [-1.,1.]:
		plate(root,p+Vector3(.0,.27,s*2.906),Vector3(.135,.859,.106),KIT,.533)
		plate(root,p+Vector3(.0,-.085,s*3.14),Vector3(.142,.119,.587),SMOKE,.569)
	# The line is one irregular stroke; table and scale remain independent.
	var pin:=part(root,"Unbroken",Vector3(R.LINE_X,R.LINE_Y,p.z))
	chalk(pin,Vector3.ZERO,2.,.326)
	for t:float in [-1.,1.]:
		var a:=Vector3(-4.72,.674,p.z+t*1.798)
		plate(root,a,Vector3(.141,1.322,.156),BRASS,.56)
		plate(root,a+Vector3.UP*.624,Vector3(.162,.112,.177),AQUA,.991)
	plaque(root,Vector3(-4.709,.852,p.z-1.184),Vector2(.9,.262),"乙　/　尺","B   /   GAUGE",.0029,-PI*.5)
	# Isolated copper service line high above the empty edge, with missing clips.
	for k in 4:
		var a:=p+Vector3(-.971+k*.107,5.245,-4.868)
		line(root,a,a+Vector3.BACK*9.799,.056,BRASS,1.0+.267*k,15)

func destination()->void:
	var z:=R.END_Z+.819
	for sign_x:float in [-1.,1.]:
		var outer:=sign_x*10.201
		var inner:=R.END_X+sign_x*1.419
		var width:=absf(outer-inner)
		block(root,Vector3(.5*(outer+inner),2.826,z),Vector3(width,6.7,.479),Color("#757e70"),.161)
		block(root,Vector3(inner+sign_x*.098,1.473,z),Vector3(.201,2.945,.847),TILE,.389)
		plate(root,Vector3(inner+sign_x*.098,1.531,z+.427),Vector3(.111,2.678,.027),ORANGE,.657)
	block(root,Vector3(R.END_X,4.016,z),Vector3(2.841,2.422,.667),Color("#929685"),.164)
	plate(root,Vector3(R.END_X,.012,z),Vector3(2.715,.019,.121),PAPER,.875)
	plaque(root,Vector3(R.END_X,2.503,z+.41),Vector2(2.762,.51),"西厅　·　出口","WEST EXIT",.0056,.0,GLOW)
	lamps(root,Vector3(R.END_X,2.817,z-.86),1.762,true,3.8,1.31)
	# Glimpses of desks below the disused public gallery.
	for j in 6:
		var x:=2.009+j*1.248
		plate(root,Vector3(x,.867,z+.387),Vector3(1.024,1.729,.163),MOSS,.327)
		plate(root,Vector3(x,1.211,z+.496),Vector3(.916,.217,.119),DARK,.462)
		plate(root,Vector3(x,.995,z+.533),Vector3(.881,.086,.373),SMOKE,.568)
