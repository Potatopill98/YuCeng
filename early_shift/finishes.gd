extends "res://office/site_finishes.gd"
## Switchboard working face and continuous-feed printer. Never cover the moving slips.
func booth():
	fine_hardware()
	for x in [-1.29,1.29]:
		origin(Vector3(x,.934,.332))
		# Recessed task strip below the steel header, independent of the stop/go lamps.
		box(Vector3(0,1.694,-.202),Vector3(1.73,.059,.25),INK,METAL)
		box(Vector3(0,1.656,-.164),Vector3(1.586,.024,.113),"e6ce94",Color(.38,.13,1.22))
		var task:=SpotLight3D.new()
		task.position=pose*Vector3(0,1.563,-.12)
		task.rotation.x=-1.398
		task.spot_angle=32.
		task.spot_angle_attenuation=.78
		task.spot_range=2.38
		task.light_color=Color("ffdfa6")
		task.light_energy=1.72
		anchor.add_child(task)
		# Moulded shell seam, perforated grille, number window and handset cuffs.
		box(Vector3(0,.026,0),Vector3(.5,.022,.401),INK,ENAMEL,Vector3.ZERO,true)
		box(Vector3(0,.09,.199),Vector3(.175,.054,.009),"41281c")
		box(Vector3(0,.09,.205),Vector3(.159,.041,.005),PAPER,MATTE)
		for s in [-1,1]:
			for i in 6:
				box(Vector3(s*(.119+i*.016),.087,.195),Vector3(.006,.061,.005),INK)
			rod(Vector3(s*.113,.204,-.14),Vector3(s*.127,.204,-.14),.051,"4c281f")
			for k in 5:
				box(Vector3(s*.166,.143,k*.018+.019),Vector3(.064,.009,.007),"49231e")
		# Sliding brass extension rail carries the patch lead behind the keypad.
		rod(Vector3(-.287,.016,-.208),Vector3(.285,.016,-.208),.012,BRASS)
		for k in 3:
			rod(Vector3(.121+.04*k,.141,.131),Vector3(.121+.04*k,.15,.131),.011,BRASS)
	# Two fan-cooled relay chassis at the ends of the observation pane.
	for s in [-1,1]:
		origin(Vector3(3.602*s,.926,.11))
		box(Vector3(0,.122,.105),Vector3(.416,.246,.203),PAINT,ENAMEL,Vector3.ZERO,true)
		box(Vector3(0,.13,.215),Vector3(.367,.179,.017),INK)
		for k in 9:box(Vector3(-.12,.06+k*.018,.229),Vector3(.086,.006,.015),EDGE,METAL)
		for k in 3:
			var x:float=-.016+.067*k
			rod(Vector3(x,.15,.224),Vector3(x,.15,.246),.026,BRASS)
			rod(Vector3(x,.15,.246),Vector3(x,.15,.267),.019,INK)
			box(Vector3(x,.158,.266),Vector3(.003,.014,.004),PAPER,MATTE)
		for h in [.05,.21]:bolt(Vector3(.165,h,.225),.009)
		for i in 2:
			var x:float=-s*(.05+.088*i)
			cable([Vector3(x,.02,.087),Vector3(x,.021,.23),Vector3(x-s*.1,.014,.33),Vector3(-.43*s,.014,.363+i*.015),Vector3(-.67*s,.013,.29),Vector3(-.91*s,.014,.21),Vector3(-.96*s,.019,-.07)],.008,INK if i==0 else OXIDE)
		rod(Vector3(.057*s,.224,-.016),Vector3(.057*s,1.7,-.016),.018,BRASS)
		for h in [.29,.83,1.48]:box(Vector3(.02*s,h,-.016),Vector3(.114,.027,.045),INK)
	# Vents and foot rail on operator side of the counter.
	origin(Vector3.ZERO)
	for i in 8:
		var x:float=(i-3.5)*1.81
		for j in 6:box(Vector3(x+.28,.28+j*.038,.654),Vector3(.342,.014,.018),INK,METAL)
		for y in [.091,.724]:bolt(Vector3(x,y,.652))
	rod(Vector3(-7.17,.114,.676),Vector3(7.17,.114,.676),.025,EDGE)
	for x in [-2.44,2.44]:
		origin(Vector3(x,.93,.45),-.084*x)
		binder(Vector3.ZERO+Vector3.UP*.046,.39,.077,.282,PAINT)
		binder(Vector3(.021,.124,.013),.395,.065,.3,"875834")
	bake(21.)

func printer():
	fine_hardware()
	origin(Vector3(-.411,.948,6.291),PI)
	# Rubber levelling feet and chassis split, below the actual paper return.
	box(Vector3(0,.029,0),Vector3(.8,.016,.529),INK)
	for s in [-1,1]:
		rod(Vector3(s*.38,.222,-.032),Vector3(s*.457,.222,-.032),.062,INK)
		rod(Vector3(s*.45,.222,-.032),Vector3(s*.462,.222,-.032),.035,EDGE)
		for k in 16:
			box(Vector3(.398*s,.144,k*.013-.079),Vector3(.005,.072,.006),"5d5545")
		for y in [.064,.267]:bolt(Vector3(.365*s,y,.261),.01)
		box(Vector3(.211*s,.437,-.147),Vector3(.019,.244,.032),EDGE,METAL)
	rod(Vector3(-.228,.541,-.146),Vector3(.228,.541,-.146),.023,INK)
	# Oil-stained fanfold paper loaded from the back. Tears and sprocket holes.
	box(Vector3(0,.422,-.155),Vector3(.392,.252,.008),PAPER,MATTE,Vector3(-.053,0,0))
	for i in 13:
		var y:float=.328+.017*i
		for s in [-1,1]:
			box(Vector3(.179*s,y,-.146-(y-.422)*.053),Vector3(.008,.008,.003),"75634a",MATTE)
		if i%3==0:
			box(Vector3(0,y,-.148-(y-.422)*.053),Vector3(.284,.003,.002),"a3926e",MATTE)
	for i in 17:box(Vector3(-.257+.024*i,.101,.263),Vector3(.009,.061,.006),"665941",MATTE)
	box(Vector3(.26,.097,.263),Vector3(.169,.053,.011),INK)
	for j in 3:box(Vector3(.216+.041*j,.099,.27),Vector3(.021,.012,.003),["bf8751","81ad92","302e29"][j],INLAY)
	origin(Vector3(0,0,6.72),PI)
	for s in [-1,1]:
		for k in 13:box(Vector3((1.033+k*.084)*s,.435,.644),Vector3(.03,.69,.022),"533522",MATTE)
		for k in 3:
			binder(Vector3(s*1.371,.99+k*.1,.49),.555,.091,.294,["72503a","425750","bf925f"][k])
	bake(16.)

func field():
	fine_hardware()
	# Small relay boxes and outgoing cable looms at the desk backs. Nothing
	# extends above the divider where it could obscure the patrol or worker.
	for s in [-1,1]:
		for col in 2:
			for j in 3:
				origin(Vector3(s*(2.66+2.65*col),0,-8.78-j*1.82))
				for x in [-.962,.962]:
					box(Vector3(x,.327,-.369),Vector3(.046,.595,.046),INK,METAL)
				rod(Vector3(-1.067,.166,-.386),Vector3(1.067,.166,-.386),.015,EDGE)
				box(Vector3(.419,.886,-.389),Vector3(.553,.257,.045),PAINT)
				for k in 8:box(Vector3(.527,.806+.021*k,-.416),Vector3(.211,.008,.012),INK)
				for k in 3:
					var x:float=.196+.072*k
					rod(Vector3(x,.928,-.405),Vector3(x,.928,-.431),.026,BRASS)
					cable([Vector3(x,.926,-.437),Vector3(x-.012,.79,-.445),Vector3(-.064,.695,-.453),Vector3(-.43,.61-.04*k,-.44),Vector3(-.637,.62,-.429),Vector3(-.767,.766,-.417),Vector3(-.78,.907,-.369)],.009,OXIDE if k==1 else INK)
				if (col+j)%2==0:
					binder(Vector3(.814,.78,.054),.293,.113,.305,PAINT)
				box(Vector3(-.357,.75,.124),Vector3(.377,.038,.141),INK)
				for k in 9:box(Vector3(-.493+k*.034,.774,.124),Vector3(.026,.013,.074),PAPER,MATTE)
	bake(22.)
