extends "res://turnbay/station.gd"
## Compact card rooms outside the rotor. Only the work shelves include
## individual files. Secondary bays use cabinet doors and painted numerals.
func cadence(x:float,z:float,sense:float,n:int)->void:
	var p:=Vector3(x,1.661,z)
	var bay:=part(site,p)
	if sense<0.:bay.rotation.y=PI
	solid(site,p,Vector3(.92,3.454,3.22))
	panel(bay,Vector3.ZERO,Vector3(.831,3.3,3.21),TEAL,.406)
	for k in 4:
		var shell:=Vector3(.413,.0,-1.209+.805*k)
		panel(bay,shell,Vector3(.057,3.009,.77),MOSS if (n+k)%5 else STEEL,.437)
		for y:float in [-1.398,-.437,.518,1.498]:
			panel(bay,shell+Vector3(.035,y,.0),Vector3(.076,.041,.754),STEEL,.48)
		for y:float in [-1.003,-.052,.912]:
			var p0:=shell+Vector3(.049,y,.0)
			panel(bay,p0+Vector3.UP*.188,Vector3(.028,.176,.276),BRASS,.513)
			panel(bay,p0+Vector3(.021,.188,.0),Vector3(.017,.119,.237),BONE,.625)
			for j in 3:panel(bay,p0+Vector3(.035,.223-.034*j,.013),Vector3(.009,.014,.152 if j!=2 else .099),INK,.62)
			for s:float in [-1.,1.]:pipe(bay,p0+Vector3(.051,-.139,.128*s),.028,.116,METAL,AZ)
			pipe(bay,p0+Vector3(.111,-.139,.0),.037,.292,METAL,AX)
	for s:float in [1.,-1.]:
		var end:=Vector3(.0,.0,1.631*s)
		panel(bay,end,Vector3(.893,3.362,.071),TEAL,.439)
		for x0:float in [-.393,.393]:panel(bay,end+Vector3(x0,.0,.0),Vector3(.045,3.327,.119),STEEL,.46)
		label3(bay,end+Vector3(.0,.477,.051*s),"%02d"%n,"",.007,.0 if s>0. else PI,PALE)
		for j in 5:panel(bay,end+Vector3(.0,-.849+.088*j,.052*s),Vector3(.642,.046,.047),INK,.538,Vector3(.191,.0,.0))

func clockwork(z:float,angle:=.0)->void:
	var screen0:=part(site,Vector3(0.,2.8,z))
	screen0.rotation.y=angle
	panel(screen0,Vector3.ZERO,Vector3(2.7,.865,.198),TEAL,.489)
	panel(screen0,Vector3(.0,.0,.113),Vector3(2.47,.701,.061),INK,.471)
	label3(screen0,Vector3(.0,.13,.177),"岭川市档案库","LINGCHUAN ARCHIVE",.00534,.0,PALE)
	label3(screen0,Vector3(.0,-.161,.178),"23:57","",.0048,.0,GILT)
	for s:float in [-1.,1.]:
		panel(screen0,Vector3(.719*s,-.162,.163),Vector3(.618,.028,.037),BRASS,.679)
		pipe(screen0,Vector3(1.04*s,.697,.0),.079,1.3,STEEL)

func gatehouse()->void:
	block(site,Vector3(.0,2.,11.949),Vector3(1.037,4.05,14.316),TEAL,.387)
	for sign0:float in [-1.,1.]:
		var x:=sign0*.527
		panel(site,Vector3(x,.088,12.106),Vector3(.066,.174,13.52),INK,.422)
		for h:float in [1.084,1.227,2.974]:panel(site,Vector3(x,h,12.106),Vector3(.061,.048,13.45),STEEL,.465)
		for k in 9:
			var p:=Vector3(x,2.12,7.306+1.241*k)
			panel(site,p,Vector3(.074,1.572,1.157),MOSS,.466)
			for h:float in [-.542,.0,.543]:
				panel(site,p+Vector3(.042*sign0,h,.0),Vector3(.026,.47,1.029),INK2,.49)
				for j in 4:panel(site,p+Vector3(.072*sign0,h+.113-.085*j,.0),Vector3(.047,.063,.989),STEEL,.449,Vector3(.0,.0,.369*sign0))
	plaque(site,Vector3(-1.782,3.337,6.313),Vector2(2.334,.486),"岭川　档案库","ARCHIVES",.0061,.0,WHITE)
	plaque(site,Vector3(2.169,2.801,15.237),Vector2(2.706,.515),"夜班交接","HANDOVER",.00722,PI,AZURE)
	for s:float in [-1.,1.]:
		var x:=C.EXIT.x+1.289*s
		block(site,Vector3(x,1.523,15.396),Vector3(.198,3.046,.441),MOSS,.47)
		panel(site,Vector3(x,1.276,15.138),Vector3(.083,2.459,.051),AZURE,.983)
		panel(site,Vector3(x,1.276,15.634),Vector3(.066,2.448,.051),WHITE,.897)
	block(site,Vector3(4.816,1.662,15.424),Vector3(2.721,3.324,.49),MOSS,.328)
	for j in 3:panel(site,Vector3(C.EXIT.x,.011,15.937+j*.206),Vector3(2.402,.02,.074),PALE,.879)
	lamp(site,Vector3(2.03,2.268,16.436),1.07,4.911,Color("#83dccc"))
	var b:=part(site,Vector3(2.118,.0,18.123))
	b.rotation.y=PI
	solid(site,Vector3(2.118,1.728,18.123),Vector3(2.671,3.456,.843))
	panel(b,Vector3(.0,1.731,.0),Vector3(2.582,3.471,.454),TEAL,.437)
	for d:float in [-1.,1.]:
		var p:=Vector3(.514*d,1.241,.252)
		panel(b,p,Vector3(.976,2.473,.068),MOSS,.457)
		panel(b,p+Vector3(.0,.432,.063),Vector3(.673,.737,.073),INK2,.47)
		for n in 7:panel(b,p+Vector3(.0,.719-.094*n,.109),Vector3(.633,.062,.029),STEEL,.471)
		pipe(b,p+Vector3(-.373*d,-.07,.109),.044,.466,METAL)
	label3(b,Vector3(.0,2.758,.262),"人事科","PERSONNEL",.0063,.0,PALE)
	# An abandoned return cart, with one empty band left on the top shelf.
	var cart:=part(site,Vector3(-4.203,.0,-10.47))
	solid(site,Vector3(-4.203,.62,-10.47),Vector3(1.612,1.24,.861))
	for d:float in [-1.,1.]:
		for side:float in [-1.,1.]:
			var p:=Vector3(.673*d,.14,.329*side)
			pipe(cart,p,.259,.129,INK,AX)
			pipe(cart,p,.131,.154,BRASS,AX)
			pipe(cart,p+Vector3.UP*.538,.05,1.112,METAL)
		pipe(cart,Vector3(d*.671,1.233,.0),.058,.682,STEEL,AX)
	for h:float in [.267,.961]:
		panel(cart,Vector3(.0,h,.0),Vector3(1.461,.069,.756),STEEL,.44)
		for d:float in [-1.,1.]:panel(cart,Vector3(.0,h+.048,d*.383),Vector3(1.41,.069,.039),MOSS,.454)
	for k in 3:
		var p:=Vector3(-.52+.484*k,.482,.0)
		panel(cart,p,Vector3(.43,.359,.621),SHEETS[k],.64)
		panel(cart,p+Vector3(.0,.0,.317),Vector3(.193,.157,.016),PALE,.728)
	band(cart,Vector3(.164,1.016,.013),.231,.021,COPPER,.407,23)
	panel(cart,Vector3(-.379,1.082,-.039),Vector3(.423,.169,.31),PALE,.732,Vector3(.0,.186,.0))
	panel(cart,Vector3(-.379,1.084,-.039),Vector3(.041,.183,.319),VELVET,.641,Vector3(.0,.186,.0))

func layout()->void:
	slab(.0,2.952,12.588,32.122,STONE)
	panel(site,Vector3(.0,4.137,2.96),Vector3(12.846,.199,32.104),INK2,.322)
	for side:float in [-1.,1.]:
		block(site,Vector3(side*6.097,1.963,2.964),Vector3(.317,4.166,31.878),STONE,.356)
		for y:float in [.172,1.14,3.224]:
			panel(site,Vector3(side*5.943,y,2.963),Vector3(.073,.151,31.899),TEAL,.444)
		for j in 3:
			pipe(site,Vector3(side*(2.33+j*.153),3.814,2.91),.099,31.891,BRASS if j==1 else TEAL,AX)
		for k in 3:cadence(side*5.303,7.624+3.432*k,-side,k+1 if side<.0 else k+8)
		cadence(side*5.285,-7.842,-side,4 if side<.0 else 7)
		for j in 2:
			var x:float=(1.118+j*2.007)*side
			var stack:=part(site,Vector3(x,.0,-12.327))
			stack.rotation.y=-HALF
			solid(site,stack.position+Vector3.UP*1.628,Vector3(1.994,3.374,.799))
			panel(stack,Vector3(.0,1.625,.0),Vector3(.476,3.241,1.983),TEAL,.457)
			files(stack,Vector3(.179,.0,.0),1.934,1.,6+j)
		block(site,Vector3(.0,1.981,-12.892 if side<0. else 18.784),Vector3(12.262,4.274,.216),STONE,.362)
	for k in 9:
		var z:=-11.67+3.61*k
		panel(site,Vector3(.0,3.956,z),Vector3(12.118,.17,.298),STEEL,.436)
		for d:float in [-1.,1.]:panel(site,Vector3(3.235*d,3.823,z),Vector3(.44,.152,.457),TEAL,.436)
	for s:float in [1.,-1.]:
		for n in 3:
			var p:=Vector3(s*2.392,3.396,7.287+n*4.387)
			housing(p,2.147,Color("#cedbd0") if n==0 else (Color("#d9c5a2") if n==1 else Color("#8fbab8")),1.332 if n!=1 else .618,5.929)
	for x:float in [-3.1,.0,3.1]:
		housing(Vector3(x,3.387,-8.963),2.173,Color("#94b8b8") if x!=.0 else Color("#f4d3a6"),1.177,5.346)
	clockwork(-11.394)
	for i in 2:
		counter(i)
		lockscreen(i)
	gatehouse()
	drum()
