extends "res://office/site_finishes.gd"
## The same public address hardware runs from the gallery to the three listening
## desks. Keep the existing white circles, room numbers and alarm faces clear.
func classroom(center:Vector3,variant:int):
	fine_hardware()
	origin(center)
	# The desk was retrofitted as a recording station.
	box(Vector3(0,.474,-9.328),Vector3(1.924,.774,.024),"422e21",MATTE)
	box(Vector3(0,.483,-9.312),Vector3(1.624,.365,.012),INK,MATTE)
	for j in 19:
		var x:float=(j-9)*.081
		box(Vector3(x,.209,-9.296),Vector3(.054,.163,.032),"815938",MATTE)
		box(Vector3(x,.834,-9.296),Vector3(.054,.062,.032),"815938",MATTE)
	rod(Vector3(-.976,.116,-9.282),Vector3(.976,.116,-9.282),.021,BRASS)
	for s in [-1,1]:
		box(Vector3(.93*s,.462,-9.288),Vector3(.065,.839,.053),EDGE,METAL)
		for y in [.138,.79]:bolt(Vector3(.93*s,y,-9.255))
	# Creased paper and lined exercise sheets on the front row, held under the blotter.
	for col in 4:
		var q:=Vector3((col-1.5)*1.098,.758,-6.007)
		if (variant+col)%3==0:
			var left:=q+Vector3(-.261,.002,-.012)
			box(left,Vector3(.298,.006,.344),"dfcfa7",MATTE,Vector3(0,-.12,0))
			for line in 9:
				box(left+Vector3(-.012+.003*line,.0038,-.095+.024*line),Vector3(.226,.001,.0025),"645f57",MATTE,Vector3(0,-.12,0))
			rod(left+Vector3(-.11,.009,.129),left+Vector3(.115,.009,.101),.005,OXIDE,MATTE)
	# Felt eraser, chalk stubs, teacher's marking ledger and pencil cup.
	var side:float=1. if variant==1 else -1.
	var eraser:=Vector3(1.61*side,.84,-10.012)
	box(eraser,Vector3(.265,.039,.094),INK,MATTE)
	box(eraser+Vector3.UP*.034,Vector3(.253,.034,.09),"96643a",MATTE,Vector3.ZERO,true)
	for j in 4:
		var a:=Vector3(.8+j*.14,.83,-10.013+.027*sin(7.*j))
		rod(a,a+Vector3(.078+j*.008,0,.011),.012,"e8dbc5" if j!=variant else "bf694f",MATTE)
	for j in (variant+1):
		binder(Vector3(-.445+.025*j,1.01+j*.069,-9.615),.409,.058,.275,["7d4c34","374646","856542"][j])
	var cup:=Vector3(-.822,.979,-9.665)
	rod(cup,cup+Vector3.UP*.137,.056,PAINT)
	rod(cup+Vector3.UP*.128,cup+Vector3.UP*.139,.058,BRASS)
	for j in 5:
		rod(cup+Vector3.UP*.131,cup+Vector3((j-2)*.029,.211+.037*sin(j*5.),.024*cos(j)),.006,OXIDE if j%2 else PAPER)
	# Black cloth microphone cable, with a slack loop over the oak edge.
	cable([Vector3(.54,.985,-9.623),Vector3(.704,.99,-9.54),Vector3(.743,.99,-9.316),Vector3(.754,.954,-9.298),Vector3(.742,.793,-9.251),Vector3(.793,.673,-9.244),Vector3(.845,.669,-9.251),Vector3(.878,.74,-9.257),Vector3(.865,.813,-9.323)],.012)
	# A different abandoned satchel hangs from a chair in each class.
	var seat:=Vector3((float([1,3,0][variant])-1.5)*1.098,0,-4.731+.66)
	box(seat+Vector3(0,.585,.127),Vector3(.401,.362,.182),["535849","71382f","344754"][variant],MATTE,Vector3.ZERO,true)
	box(seat+Vector3(0,.626,.219),Vector3(.391,.18,.043),"645846",MATTE,Vector3.ZERO,true)
	for s in [-1,1]:
		var p:=seat+Vector3(.116*s,0,0)
		cable([p+Vector3(0,.576,.248),p+Vector3(0,.802,.138),p+Vector3(0,.861,.001),p+Vector3(0,.761,-.053)],.016,"4a3323",MATTE)
		box(p+Vector3(0,.553,.252),Vector3(.059,.061,.013),BRASS,METAL)
	# Chalkboard conduit, speaker and enamel grille.
	var speaker:=Vector3(3.556*side,2.52,-10.002)
	box(speaker,Vector3(.464,.526,.18),"664b35",MATTE,Vector3.ZERO,true)
	box(speaker+Vector3.BACK*.098,Vector3(.385,.455,.027),INK)
	for k in 13:box(speaker+Vector3(0,(k-6)*.032,.121),Vector3(.363,.013,.017),EDGE,METAL)
	rod(speaker+Vector3.UP*.24,speaker+Vector3.UP*.553,.017,EDGE)
	bake(14.)

func broadcast(center:Vector3):
	fine_hardware()
	origin(center)
	for j in 2:
		var x:float=(j-.5)*1.6
		for s in [-1,1]:
			var p:=Vector3(x+s*.396,1.356,-8.754)
			rod(p,p+Vector3.BACK*.012,.134,"b6ac8c")
			for i in 3:
				var a:=TAU*i/3.+.19+j*.38
				var z:=p+Vector3(.082*cos(a),.082*sin(a),.012)
				rod(z,z+Vector3.BACK*.005,.036,INK,MATTE)
			rod(p,p+Vector3.BACK*.026,.041,EDGE)
			bolt(p+Vector3.BACK*.026,.018)
		for k in 14:box(Vector3(x,.226+k*.027,-8.739),Vector3(1.142,.012,.027),INK,METAL)
		for k in 7:
			var a:=Vector3(x+(k-3)*.151,1.044,-8.746)
			rod(a,a+Vector3.BACK*.042,.045,INK)
			rod(a+Vector3.BACK*.041,a+Vector3.BACK*.047,.035,BRASS)
			box(a+Vector3(0,.017,.048),Vector3(.005,.026,.003),INK)
	bake(13.)

func gallery(y:float):
	fine_hardware()
	# Rain pipes are clamped to the actual columns, outside the chase lane.
	origin(Vector3.UP*y)
	for x in [-22.5,-13.5,-4.5,4.5,13.5,22.5]:
		var p:=Vector3(x-.164,0,1.761)
		rod(p,p+Vector3.UP*2.998,.056,"465959")
		for h in [.198,1.303,2.614]:
			rod(p+Vector3.UP*h,p+Vector3.UP*(h+.068),.069,EDGE)
			box(p+Vector3(.06,h+.031,.041),Vector3(.212,.039,.086),PAINT)
			bolt(p+Vector3(.141,h+.032,.086))
		# Conduit running along the soffit towards the alarm boards.
		rod(Vector3(x-4.5,2.817,1.519),Vector3(x+4.5,2.817,1.519),.031,"696651")
		rod(p+Vector3(0,2.8,0),p+Vector3(0,2.8,-.247),.024,BRASS)
		box(p+Vector3(0,2.818,-.247),Vector3(.191,.131,.102),PAINT)
	bake(33.)

func assembly():
	fine_hardware()
	origin(Vector3(0,0,10.118))
	for s in [-1,1]:
		box(Vector3(s*1.086,.503,.429),Vector3(.068,.947,.065),"394344",METAL)
		for h in [.083,.894]:bolt(Vector3(s*1.086,h,.462),.017)
		var x:float=s*.677
		box(Vector3(x,1.19,.398),Vector3(.186,.121,.016),INK)
		rod(Vector3(x,1.19,.412),Vector3(x,1.19,.449),.047,BRASS)
		rod(Vector3(x,1.19,.449),Vector3(x,1.19,.464),.039,INK)
		box(Vector3(x,1.207,.465),Vector3(.006,.027,.003),PAPER)
		# Carry handle and jack routed around the face of the PA amp.
		rod(Vector3(.86*s,1.099,-.21),Vector3(.86*s,1.099,.247),.016,BRASS)
		for z in [-.21,.247]:
			rod(Vector3(.831*s,1.099,z),Vector3(.86*s,1.099,z),.017,BRASS)
		for k in 4:
			box(Vector3(.33*s,1.294,.129-k*.046),Vector3(.368,.007,.016),INK)
		for j in 6:
			box(Vector3(.63*s,.09+.036*j,.434),Vector3(.756,.017,.02),INK,METAL)
	# Cardioid grille and flexible strain relief.
	for j in 5:
		var u:=float(j)/4.
		var v:=Vector3(-.238,1.614,.059).lerp(Vector3(-.187,1.656,.168),u)
		rod(v,v+Vector3(.003,.003,.015),.056,EDGE if j==4 else INK)
	cable([Vector3(-.38,1.305,-.15),Vector3(-.54,1.329,-.26),Vector3(-.813,1.324,-.197),Vector3(-.902,1.13,-.13),Vector3(-.919,1.066,.367),Vector3(-.935,1.038,.51),Vector3(-1.04,.741,.517),Vector3(-1.039,.29,.474),Vector3(-.924,.097,.457)],.012)
	bake(19.)
