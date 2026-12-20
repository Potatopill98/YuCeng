extends "res://turnbay/rack.gd"
## All four grilles share two rigid yokes. The rack and the screens use
## independent AnimatableBody3D objects, moving meshes and shapes together.
func lockscreen(idx:int)->void:
	var s:=1. if idx==0 else -1.
	var z:=s*C.SCREEN
	var yoke:=joint(site,"Lock"+str(idx),Vector3(0.,C.TOP,z),true) as AnimatableBody3D
	for d:float in [-1.,1.]:
		var c:=Vector3(C.BAY*d,0.,.0)
		solid(yoke,c+Vector3.UP*1.43,Vector3(2.339,2.866,.11))
		for y:float in [.052,2.78]:
			panel(yoke,c+Vector3.UP*y,Vector3(2.262,.098,.126),VELVET,.455)
			for j in 14:
				var p:=c+Vector3(-1.051+.162*j,y,.0)
				panel(yoke,p,Vector3(.097,.091,.145),GILT if j%2 else RED,.839,Vector3(.0,.0,-.192))
		for k in 17:
			var p:=c+Vector3(-1.088+.136*k,1.414,.0)
			panel(yoke,p,Vector3(.018,2.742,.022),STEEL,.556)
		for j in 10:panel(yoke,c+Vector3.UP*(.198+j*.267),Vector3(2.21,.014,.018),METAL,.451)
		for f:float in [-1.,1.]:
			var x:=c.x+f*1.149
			var post:=Vector3(x,1.411,z)
			block(site,post,Vector3(.092,2.832,.364),STEEL,.445)
			for yy:float in [.159,.651,2.017,2.615]:
				panel(site,Vector3(x,yy,z),Vector3(.101,.094,.417),COPPER,.499)
			panel(site,Vector3(x,1.386,z+.211*s),Vector3(.041,2.383,.047),PALE,.908 if d<0. else .928)
			for y:float in [.32,1.14,2.518]:
				pipe(site,Vector3(x,y,z+.245*s),.045,.04,BRASS,AX)
		var deck0:=Vector3(c.x,3.086,z)
		panel(site,deck0,Vector3(2.44,.534,.673),TEAL,.438)
		for f:float in [-1.,1.]:
			panel(site,deck0+Vector3(.0,-.178,f*.347),Vector3(2.072,.041,.026),LAMP,.908 if d<0. else .928)
		var a:=.0 if s>0. else PI
		var message:=["入  库","STACKS"] if d<0. else ["交  班","EXIT"]
		if idx==1:message=["来  路","BACK"] if d<0. else ["交  班","EXIT"]
		label3(site,deck0+Vector3(.0,.032,s*.349),message[0],message[1],.00631,a,PALE)
		for k in 6:
			var plate:=Vector3(c.x-.883+.353*k,.008,z+.366*s)
			panel(site,plate,Vector3(.237,.017,.19),RED if k%2 else VELVET,.772,Vector3(.0,-.32,.0))
		keys+=1
	var latch:=joint(site,"Bolt"+str(idx),Vector3(.0,2.759,z))
	pipe(latch,Vector3.ZERO,.162,.544,BRASS)
	pipe(latch,Vector3(.0,-.214,.0),.192,.146,GILT)
	for y:float in [2.991,3.341]:
		pipe(site,Vector3(.0,y,z),.301,.073,STEEL)
	rod(site,Vector3(-2.932,3.386,z),Vector3(2.932,3.386,z),.102,METAL)
	# Centre fence terminates outside the envelope. At south it runs all the
	# way to the rear wall, so the exit cannot be reached around the drum.
	block(site,Vector3(.0,1.672,s*5.34),Vector3(.973,3.364,1.266),TEAL,.455)
	for side:float in [-1.,1.]:
		block(site,Vector3(4.442*side,1.86,s*5.08),Vector3(3.278,3.754,1.063),TEAL,.342)
		block(site,Vector3(3.636*side,1.517,s*4.269),Vector3(1.634,3.082,.637),TEAL,.415)
		panel(site,Vector3(3.697*side,1.411,s*5.632),Vector3(1.196,2.695,.071),MOSS,.422)
		for j in 14:
			panel(site,Vector3(3.697*side,.701+.101*j,s*5.688),Vector3(.926,.066,.109),STEEL,.454,Vector3(.24*s,.0,.0))
		for k in 3:
			pipe(site,Vector3((4.711+k*.162)*side,1.846,s*5.703),.091,3.598,METAL)
	band(site,Vector3(.0,.008,.0),5.89,.041,RED,.836,20,false,(PI*.5 if s>0. else PI*1.5)-.496,.992)

func counter(idx:int)->void:
	var side:=1. if idx==0 else -1.
	var p:=Vector3(C.PAD[idx].x,.0,6.02*side)
	var a:=part(site,p)
	if idx==1:a.rotation.y=PI
	solid(site,p+Vector3(.0,1.483,.135*side),Vector3(1.394,2.965,.868))
	panel(a,Vector3(.0,1.491,.0),Vector3(1.296,2.997,.477),MOSS,.453)
	panel(a,Vector3(.0,.572,.227),Vector3(1.297,1.142,.313),TEAL,.444)
	for x:float in [-.614,.614]:
		panel(a,Vector3(x,1.462,.261),Vector3(.049,2.872,.074),METAL,.461)
		for y:float in [.152,1.19,2.318,2.782]:
			pipe(a,Vector3(x,y,.341),.044,.156,BRASS,AX)
	for y:float in [.182,1.251,2.177,2.702]:
		panel(a,Vector3(.0,y,.266),Vector3(1.298,.056,.234),STEEL,.46)
	panel(a,Vector3(.0,2.17,.323),Vector3(.993,.031,.142),PALE,.964)
	var title:=["正面　入库","FRONT · IN"] if idx==0 else ["背面　交班","BACK · OUT"]
	label3(a,Vector3(.0,2.455,.271),title[0],title[1],.00462,.0,WHITE)
	if idx==0:
		panel(a,Vector3(.0,1.705,.253),Vector3(1.12,.798,.062),INK2,.46)
		label3(a,Vector3(0.,1.946,.311),"偏心回转架","OFFSET STACK",.00382,.0,PALE)
		label3(a,Vector3(0.,1.426,.313),"留在凹位内","STAY IN BAY",.00362,.0,GILT)
		for s:float in [-1.,1.]:
			var q:=Vector3(s*.264,1.696,.327)
			band(a,q,.179,.012,METAL,.88,32,true)
			for x:float in [.031,.138]:
				panel(a,q+Vector3(-s*x,.0,.0),Vector3(.014,.242,.026),LAMP,.956)
			for x:float in [.178,-.178]:
				panel(a,q+Vector3(-s*.083,x,.0),Vector3(.106,.028,.021),AZURE,.984)
	else:
		# Frosted, sealed book-return panel. No back-buffer copy; fixed
		# stock behind wired glass is sampled in a dedicated small quad.
		panel(a,Vector3(0.,1.644,.239),Vector3(1.12,.652,.033),INK2,.452)
		var frosted:=MeshInstance3D.new()
		var glass:=QuadMesh.new()
		glass.size=Vector2(1.057,.553)
		frosted.mesh=glass
		a.add_child(frosted)
		frosted.name="WiredGlass"
		names.append("WiredGlass")
		frosted.position=Vector3(0.,1.643,.274)
		frosted.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for x:float in [-.538,.538]:
			panel(a,Vector3(x,1.644,.283),Vector3(.033,.601,.057),BRASS,.573)
		for h:float in [1.349,1.939]:
			panel(a,Vector3(.0,h,.282),Vector3(1.098,.033,.061),METAL,.473)
		label3(a,Vector3(0.,2.049,.312),"退件窗　已封","RETURN · SEALED",.00371,.0,WHITE)
		for d:float in [-1.,1.]:
			var tape:=Vector3(.472*d,1.461,.313)
			panel(a,tape,Vector3(.079,.308,.019),PALE,.716,Vector3(0.,.0,.38*d))
			panel(a,tape+Vector3.BACK*.012,Vector3(.069,.073,.013),RED,.78,Vector3(.0,.0,.38*d))
	var wheel:=joint(a,"Wheel"+str(idx),Vector3(.0,.831,.514))
	pipe(a,Vector3(.0,.832,.411),.231,.229,STEEL,AX)
	pipe(wheel,Vector3.ZERO,.142,.212,BRASS,AX)
	pipe(wheel,Vector3.BACK*.094,.098,.042,TEAL,AX)
	band(wheel,Vector3.ZERO,.347,.049,RED,.823,40,true)
	band(wheel,Vector3.FORWARD*.014,.311,.017,VELVET,.772,32,true)
	for k in 5:
		var tip:=Vector3(sin(TAU*k/5.),cos(TAU*k/5.),.0)*.349
		rod(wheel,Vector3.ZERO,tip,.043,RED,.717)
		pipe(wheel,tip,.062,.079,BRASS,AX)
	pipe(wheel,Vector3(.0,.346,.068),.089,.163,GILT,AX,.833)
	for k in 3:pipe(wheel,Vector3(.0,.346,.053+.039*k),.092,.011,INK,AX,.644)
	for x:float in [-.504,.504]:
		pipe(a,Vector3(x,.769,.404),.126,.053,INK,AX)
		pipe(a,Vector3(x,.769,.439),.097,.041,GILT,AX,.908 if x*side<0. else .928)
	# Pilot repeats the very same permission channel as the relevant door.
	# A player checking the closed lane still sees the live one at the wheel.
	var hand:=1. if idx==0 else -1.
	var grade:=.908 if idx==0 else .928
	panel(a,Vector3(.251*hand,1.252,.410),Vector3(.544,.151,.037),INK,.344)
	panel(a,Vector3(.249*hand,1.316,.443),Vector3(.537,.024,.019),AZURE,grade)
	panel(a,Vector3(.503*hand,1.252,.443),Vector3(.028,.147,.019),AZURE,grade)
	for v:float in [-1.,1.]:
		panel(a,Vector3(.384*hand,1.241+.022*v,.444),Vector3(.104,.023,.014),AZURE,grade,Vector3(.0,.0,-.519*v*hand))
	label3(a,Vector3(.168*hand,1.239,.437),"入库" if idx==0 else "交班","IN" if idx==0 else "EXIT",.00223,.0,WHITE)
	# Non-slip inset, red outer arc beyond it and a pair of boot outlines.
	var pad:=part(site,C.PAD[idx])
	if idx==1:pad.rotation.y=PI
	panel(pad,Vector3(.0,.005,.0),Vector3(1.646,.009,1.514),INK,.385)
	for j in 21:panel(pad,Vector3(.0,.014,-.721+.072*j),Vector3(1.594,.018,.022),STEEL,.478)
	for s:float in [-1.,1.]:
		panel(pad,Vector3(.796*s,.018,.0),Vector3(.051,.021,1.522),GILT,.827)
		panel(pad,Vector3(.0,.018,.733*s),Vector3(1.633,.021,.048),GILT,.827)
		# The painted line climbs the plinth, so its last few centimetres
		# remain legible even at arm's length and a level viewing angle.
		panel(a,Vector3(.609*s,.578,.406),Vector3(.051,1.148,.027),GILT,.838)
		panel(a,Vector3(.544*s,1.131,.406),Vector3(.161,.044,.027),GILT,.838)
		panel(a,Vector3(.609*s,.022,.782),Vector3(.051,.027,.786),GILT,.838)
		var heel:=Vector3(.187*s,.028,.079)
		panel(pad,heel,Vector3(.132,.013,.109),PALE,.85)
		panel(pad,heel+Vector3(.017*s,.0,-.199),Vector3(.141,.014,.177),PALE,.85,Vector3(.0,-.14*s,.0))
		for n in 3:panel(pad,heel+Vector3(.018*s,.009,-.247+.05*n),Vector3(.137,.005,.009),INK,.42)
	lamp(a,Vector3(.0,2.541,.823),1.371,3.67,Color("#f6dcaf"))
	hinges+=1
