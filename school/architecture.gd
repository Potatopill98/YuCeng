extends RefCounted
# OFFLINE ONLY. Rebuild with school/bake.gd after changing the architecture.
# All dimensions in metres. +Z is south / school gate. Both stairs are
# walkable ramps underneath independent visible risers, not teleport zones.
const S=preload("res://school/service.gd")
const Floor=preload("res://school/campus_data.gd")
const Y=S.UPPER
const PAINT=0
const TILE=1
const GLAZE=2
const IRON=3
const WOOD=4
const BLACKBOARD=5
const TRACK=6
const GLASS=7
const LIGHT=8
const PAPER=9
const FOLIAGE=10
const SIGNAL=11
const CONCRETE="b3b2a0"
const TOP="d7d3bd"
const GREEN="386e68"
const SEA="244e4d"
const MOSS="648f7b"
const BAR="414a4b"
const PLANK="ac7240"
const MAPLE="ca9963"
const LEG="344c47"
const NIGHT="191d23"
const BRASS="c89c5b"
const GLOW="eaf6da"
const CREAM="f3e6be"
const INK="183334"
const SKY="6a8da5"
const CLAY="984834"
const BLUE="345763"
const DARK="242b2f"
const ROOT="岭川市第七中学"
const JS=PI*.5
var d=Floor.new()
var batches={}
var group="Shell"
var fine=false
var seedgen=RandomNumberGenerator.new()
var amount=0
var geom=0
var colliders=0

func generate():
	seedgen.seed=7052357
	shell()
	for n in 2:
		for i in 5:
			classroom(n,i)
		corridor(n)
	for side in [-1,1]: stairs(side)
	playground()
	for side in [-1,1]:
		surround(side)
		skyline(side)
	var keys=batches.keys()
	keys.sort()
	for key in keys:
		var pair=batches[key]
		var buffer:PackedFloat32Array=pair[1]
		d.cells.append([key,pair[0],buffer,pair[2],pair[3]])
	d.totals={instances=amount,triangles=geom,cells=d.cells.size(),bodies=colliders,signs=d.lettering.size(),lights=d.fixtures.size()}
	return d

func section(tag,detail=false):
	group=tag
	fine=detail

func stamp(kind,pos,dim,c,skin,glow=0.,axes=Basis.IDENTITY):
	assert(dim.x>0. and dim.y>0. and dim.z>0.)
	var tint=Color(c).srgb_to_linear()
	var a=axes.scaled_local(dim)
	var key=group+"_"+str(kind)
	if not batches.has(key):
		batches[key]=[kind,PackedFloat32Array(),fine,AABB(pos,Vector3.ZERO)]
	var batch=batches[key]
	var block:PackedFloat32Array=batch[1]
	# Vulkan/Godot MultiMesh transform 3x4 rows, then COLOR and CUSTOM.
	block.append_array(PackedFloat32Array([
		a.x.x,a.y.x,a.z.x,pos.x,
		a.x.y,a.y.y,a.z.y,pos.y,
		a.x.z,a.y.z,a.z.z,pos.z,
		tint.r,tint.g,tint.b,1.,
		float(skin)/16.,glow*.25,seedgen.randf(),0.
	]))
	var reach=(a.x.abs()+a.y.abs()+a.z.abs())*.5
	batch[3]=batch[3].expand(pos-reach).expand(pos+reach)
	amount+=1
	geom+=[12,48,96][kind]

func solid(at,dim,rot=Vector3.ZERO):
	d.bounds.append([at,dim,rot])
	colliders+=1

func box(x,y,z,w,h,l,c,k=0,collide=false,glow=0.,yaw=0.,roll=0.,pitch=0.):
	var rot=Vector3(pitch,yaw,roll)
	var size=Vector3(w,h,l)
	var pos=Vector3(x,y,z)
	stamp(0,pos,size,c,k,glow,Basis.from_euler(rot))
	if collide: solid(pos,size,rot)

func rod(a,b,r,c,k=IRON,glow=0.):
	var delta=b-a
	stamp(1,(a+b)*.5,Vector3(r*2,delta.length(),r*2),c,k,glow,Basis(Quaternion(Vector3.UP,delta.normalized())))

func oval(x,y,z,w,h,l,c,k=0,glow=0.):
	stamp(2,Vector3(x,y,z),Vector3(w,h,l),c,k,glow)

func words(x,y,z,txt,h,col=CREAM,yaw=0.,limit=30.,bold=true):
	d.lettering.append([Vector3(x,y,z),txt,h/80.,col,yaw,limit,bold])

func bulb(x,y,z,col,energy,reach,fade=19.):
	d.fixtures.append([Vector3(x,y,z),col,energy,reach,fade])

func wall(x,z,w,l,y=0.):
	box(x,y+1.58,z,w,3.16,l,TOP,PAINT,true)
	var sx=.032 if w<l else .003
	var sz=.032 if l<=w else .003
	box(x,y+.647,z,w+sx,1.294,l+sz,GREEN,GLAZE)
	for m in [.075,1.296]:
		box(x,y+m,z,w+sx*1.7,.070 if m>1. else .15,l+sz*1.7,SEA,GLAZE)

func tube(x,y,z,width=1.58,tint=GLOW,live=true):
	box(x,y-.064,z,width+.12,.12,.23,BAR,IRON)
	box(x,y-.127,z,width+.068,.028,.221,CONCRETE,IRON)
	for delta in [-.062,.062]:
		box(x,y-.157,z+delta,width,.035,.035,tint if live else "9fa59b",LIGHT if live else PAINT,false,1.58 if live else 0.)

func shell():
	section("SouthSlab")
	box(0,-.14,9.875,57.2,.28,15.59,"87463e",TRACK,true)
	box(0,-.14,-4.17,57.2,.28,12.5,"999e91",TILE,true)
	# Continuous centre floor spans; ground extends underneath the ramps but
	# cannot be entered from behind. Every catwalk has its own solid rail.
	for y in [Y,2.*Y]:
		box(0,y-.085,-4.155,45.22,.17,13.18,"bcb8a5",TILE,true)
		box(0,y-.18,2.375,45.22,.36,.18,CONCRETE,GLAZE)
	for n in 2:
		var y=n*Y
		section("BackWing"+str(n))
		for i in 6: wall(-22.5+i*9.,-6.35,.19,8.87,y)
		for i in 5:
			var x=S.ROW[i]
			# North classroom windows: a row of shuttered louvres against
			# the distant block. Never a crawl-through to the void.
			solid(Vector3(x,y+1.55,-10.6),Vector3(9,3.1,.22))
			box(x,y+.438,-10.58,8.91,.876,.27,SEA,GLAZE)
			box(x,y+2.887,-10.58,8.91,.444,.27,TOP)
			box(x,y+1.75,-10.688,8.87,1.842,.071,SKY,GLASS,false,.075)
			for j in 13:
				box(x-4.32+j*.72,y+1.76,-10.53,.053,1.87,.08,BAR,IRON)
			for m in [.86,1.59,2.68]:
				box(x,y+m,-10.52,8.88,.063,.096,BAR,IRON)
	# Roof letterbox, rust eaves and broken transliteration of the clock.
	section("SchoolName")
	box(0,Y*2+.32,2.04,56.94,.76,.32,CONCRETE,GLAZE)
	box(0,Y*2+.733,2.04,57.42,.099,.52,SEA,IRON)
	box(0,Y*2+.352,2.276,14.26,1.22,.17,"dfc9a1",GLAZE)
	box(0,Y*2+.984,2.28,14.51,.094,.34,BAR,IRON)
	for i in ROOT.length():
		words((i-3)*1.8,Y*2+.355,2.368,ROOT[i],.746,"dc6950",0.,70.)
	for i in [-1,1]:
		box(i*16.24,4.47,2.424,10.41,.78,.068,"923d30")
		words(i*16.24,4.47,2.466,"遵 守 纪 律    按 时 到 校" if i<0 else "铃 声 停 止    保 持 原 位",.379,"ffdb94",0.,52.)
	for x in [-18.,0.,18.]:
		rod(Vector3(x,6.67,-4),Vector3(x,8.96,-4),.04,BAR)
		rod(Vector3(x-.55,8.82,-4),Vector3(x+.55,8.82,-4),.03,BAR)
		box(x,9.002,-4,.09,.104,.09,"ff5e3a",LIGHT,false,.65)

func portal(x,y,tag,locked=false):
	for side in [-1,1]:
		var door=x+side*3.07
		wall(x+side*4.232,-2.,.534,.215,y)
		box(door,y+2.734,-2.,1.91,.705,.211,TOP,PAINT,true)
		for s in [-1,1]:
			box(door+s*.84,y+1.19,-2.,.102,2.38,.296,BLUE,IRON)
			box(door+s*.80,y+1.18,-1.846,.04,2.36,.046,SEA,IRON)
		box(door,y+2.366,-2.,1.783,.101,.305,BLUE,IRON)
		box(door,y+.006,-2.,1.653,.012,.264,CONCRETE,IRON)
		box(door,y+2.721,-1.855,1.35,.373,.079,INK,PAINT)
		box(door,y+2.906,-1.807,1.28,.018,.02,BRASS,IRON)
		words(door,y+2.715,-1.807,tag,.212,"fbdaa3",0.,22.)
		if locked:
			box(door,y+1.14,-2.,1.56,2.277,.09,SEA,WOOD,true)
			for delta in [-.38,.38]:
				box(door+delta,y+1.65,-1.94,.575,.689,.031,"517985",GLASS,false,.11)
				box(door+delta,y+.64,-1.94,.577,.94,.032,GREEN,WOOD)
			box(door,y+1.12,-1.914,.413,.066,.062,BRASS,IRON)
		else:
			# Sliding steel-and-timber panels are pulled back along the wall.
			box(door-side*.913,y+1.157,-2.931,.077,2.306,1.65,GREEN,WOOD)
			box(door-side*.951,y+1.492,-2.93,.029,1.06,1.26,BLUE,GLASS)
			box(door-side*.868,y+1.07,-3.56,.072,.063,.2,BRASS,IRON)
	box(x,y+.456,-2.,4.39,.912,.221,GREEN,GLAZE)
	box(x,y+.933,-2.,4.46,.079,.373,CONCRETE,TILE)
	box(x,y+2.759,-2.,4.39,.685,.22,TOP)
	solid(Vector3(x,y+1.561,-2.),Vector3(4.412,3.122,.225))
	for j in 6:
		box(x+(j-2.5)*.865,y+1.686,-2.,.047,1.512,.117,BLUE,IRON)
	for h in [1.,2.028,2.39]:
		box(x,y+h,-2.,4.368,.065,.122,BLUE,IRON)
	for side in [-1,1]:
		box(x+side*1.89,y+1.68,-2.086,.40,1.391,.064,"45625d",PAINT)
		for k in 5: box(x+side*(1.72+k*.08),y+1.68,-2.047,.026,1.375,.032,"617d6a")


func classroom(n,i):
	var x=S.ROW[i]
	var y=n*Y
	var taskid=0 if n==0 and i==0 else 1 if n==0 and i==4 else 2 if n==1 and i==2 else -1
	var studio=n==1 and i==4
	var watch=n==0 and i==2
	var title=["101","阅览室","值班室","卫生室","105"][i] if n==0 else ["201","202","203","204","205 广播"][i]
	section("Room"+str(n)+str(i))
	portal(x,y,title,watch)
	for z in [-4.03,-8.20]:
		for side in [-1,1]: tube(x+side*1.98,y+3.06,z,1.88,GLOW,side*(1 if i%2==0 else -1)>0 or z< -6.9)
	bulb(x,y+2.74,-7.94,"d3ecd7" if i%2==0 else "e3c697",1.32 if taskid>=0 or watch or studio else .72,6.45,22.)
	bulb(x-1.75,y+2.76,-4.32,"8ababe",.74,5.4,13.)
	# Chalkboard and chalk trough, flanked by two cream curtains.
	box(x,y+1.746,-10.29,6.39,1.958,.28,BAR,IRON)
	box(x,y+1.738,-10.133,6.27,1.839,.081,"14443e",BLACKBOARD)
	box(x,y+.79,-10.073,6.489,.055,.273,MAPLE,WOOD)
	for side in [-1,1]:
		box(x+side*3.68,y+1.792,-10.342,.82,1.89,.269,"4f7475",PAINT)
		for j in 9:
			box(x+side*(3.36+.079*j),y+1.805,-10.181,.035,1.915,.084,GREEN if j%2==0 else "688a87",PAINT)
	var chalk="课间纪律   /   排队下楼"
	if taskid>=0:
		chalk="点名站   "+str(taskid+1)+"     请在圆圈内答到"
	elif watch: chalk="值班记录     23 : 57"
	elif studio: chalk="播  音  注  意     /     只  退  重  号"
	elif n==0 and i==1: chalk="图书归还处     /     周五值日"
	elif n==0 and i==3: chalk="校医室     /     器材登记"
	words(x,y+(2.435 if studio else 2.249),-10.086,chalk,.237 if studio else .28,"cee5c8",0.,18.,false)
	if taskid>=0:
		words(x,y+1.437,-10.085,"一   二   三     木 头 人",.399,"f8d795",0.,22.)
		for j in 42:
			var t=TAU*j/42.
			box(x+sin(t)*S.RADIUS,y+.009,-7.86+cos(t)*S.RADIUS,.175,.014,.071,CREAM,LIGHT,false,.44,t)
		for side in [-1,1]:
			box(x+side*.175,y+.011,-7.86,.163,.014,.34,CREAM,LIGHT,false,.31,-side*.127)
			box(x+side*.159,y+.011,-7.586,.132,.015,.121,CREAM,LIGHT,false,.31,-side*.127)
		box(x,y+.462,-9.659,1.993,.923,.631,PLANK,WOOD,true)
		box(x,y+.946,-9.656,2.099,.062,.685,MAPLE,WOOD)
		for s in [-1,1]: box(x+s*.834,y+.483,-9.318,.073,.833,.069,BRASS,IRON)
		rod(Vector3(x+.54,y+.977,-9.623),Vector3(x+.42,y+1.193,-9.576),.017,BAR)
		rod(Vector3(x+.42,y+1.193,-9.576),Vector3(x+.36,y+1.22,-9.516),.047,NIGHT)
	elif studio:
		for side in [-1,1]: reel_box(x+.8*side,y,-8.98,0 if side<0 else 1)
		for side in [-1,1]:
			for c in 2: cabinet(x+side*4.057,y,-7.5-c*1.74,.478)
		# Two monitors on a shallow control bench.
		box(x,y+.475,-4.12,3.7,.95,1.22,SEA,IRON,true)
		for j in 3:
			box(x+(j-1)*1.11,y+1.37,-4.09,.993,.769,.762,BAR,IRON)
			box(x+(j-1)*1.11,y+1.392,-4.485,.86,.609,.047,"589986",GLASS,false,.21)
		return
	else:
		words(x,y+1.52,-10.086,"应到   01      实到   02" if watch else "周  一        大  扫  除",.284,"bad1b7",0.,15.,false)
		box(x,y+.434,-9.22,2.254,.86,.853,PLANK,WOOD,true)
		box(x,y+.91,-9.21,2.36,.091,.969,MAPLE,WOOD)
	if watch:
		box(x,y+.483,-3.198,3.86,.968,.733,PLANK,WOOD,true)
		box(x,y+.997,-3.213,3.96,.068,.811,MAPLE,WOOD)

		for t in [-1,1]:
			for j in 3: cabinet(x+3.49*t,y,-4.82-j*1.789)
		rod(Vector3(x-1.06,y+1.06,-3.17),Vector3(x-1.06,y+1.573,-3.17),.028,BRASS)
		rod(Vector3(x-1.06,y+1.571,-3.17),Vector3(x-.77,y+1.487,-3.17),.034,BRASS)
		box(x-.786,y+1.448,-3.178,.42,.128,.29,"dfac5f",LIGHT,false,.78)
		bulb(x-.778,y+1.31,-3.133,"ffc179",1.24,2.43,10.)
		return
	if n==0 and i in [1,3]:
		# Library / infirmary alcoves are optional but explorable, not locked
		# duplicates with the same counter or the same puzzle.
		for side in [-1,1]:
			for j in 3: cabinet(x+side*3.777,y,-5.161-j*1.769)
		if i==1:
			for j in 3:
				var zz=-3.83-j*1.681
				box(x,y+.628,zz,3.55,1.246,.68,PLANK,WOOD,true)
				for t in 3:
					box(x,y+.26+.474*t,zz+.364,3.51,.033,.114,MAPLE,WOOD)
					for k in 21:
						box(x+(k-10)*.154,y+.437+.474*t,zz+.353,.119,.317,.114,["734137","c38e51","536752","87695c","474d63"][k%5],PAPER)
		else:
			for j in 2:
				var zz=-4.77-j*2.23
				box(x,y+.4,zz,3.526,.805,1.21,BLUE,IRON,true)
				box(x,y+.834,zz,3.491,.153,1.166,"babba9")
				box(x-1.148,y+.978,zz,.71,.212,.896,TOP)
				for k in 5: box(x+.68,y+.978+.022*k,zz,1.492,.027,1.08,"79918f" if k%2==0 else MOSS)
		return
	section("Desks"+str(n)+str(i),true)
	for j in 3:
		for k in 4:
			var xx=x+(k-1.5)*1.098
			var zz=-3.455-j*1.276
			var h=seedgen.randf_range(-.04,.04)
			box(xx,y+.72,zz,.951,.07,.58,MAPLE if (k+j)%3!=1 else "ba8851",WOOD,false,0.,h)
			box(xx,y+.586,zz,.819,.186,.47,PLANK,WOOD)
			box(xx,y+.59,zz+.248,.773,.138,.042,DARK)
			for s in [-1,1]:
				box(xx+s*.349,y+.316,zz,.042,.648,.094,LEG,IRON)
				box(xx+s*.349,y+.052,zz,.087,.047,.512,LEG,IRON)
			var skew=seedgen.randf_range(-.041,.047)
			box(xx+skew,y+.412,zz+.468,.464,.064,.397,PLANK,WOOD)
			box(xx+skew,y+.753,zz+.659,.456,.193,.055,MAPLE,WOOD)
			for s in [-1,1]:
				box(xx+s*.179+skew,y+.4,zz+.647,.04,.802,.046,LEG,IRON)
				box(xx+s*.179+skew,y+.182,zz+.278,.04,.4,.046,LEG,IRON)
			if seedgen.randf()<.61:
				box(xx+.115,y+.765,zz,.354,.025,.255,TOP,PAPER,false,0.,skew*8.)
				box(xx+.098,y+.784,zz,.351,.016,.253,["476373","6f403a","a79e7c"][(j+k)%3],PAPER,false,0.,skew*8.)
		# Low obstacle with a generous flat collision top, never a waist-high
		# phantom wall. Wide aisles on either side support sprint and co-op.
		solid(Vector3(x,y+.403,-3.241-j*1.276),Vector3(4.252,.806,.986))

func cabinet(x,y,z,width=.968):
	box(x,y+1.13,z,width,2.26,1.428,BLUE,IRON,true)
	for j in 6:
		box(x,y+.2+j*.36,z+.724,width-.078,.299,.039,"57807b",IRON)
		box(x,y+.2+j*.36,z+.755,.19,.047,.038,BRASS,IRON)

func reel_box(x,y,z,j):
	box(x,y+.589,z-.207,1.53,1.168,.86,SEA,IRON,true)
	box(x,y+1.371,z-.161,1.495,.463,.64,BAR,IRON)
	box(x,y+1.371,z+.161,1.395,.382,.018,"251f1c",PAINT)
	for s in [-1,1]:
		rod(Vector3(x+s*.396,y+1.356,z+.178),Vector3(x+s*.396,y+1.356,z+.216),.143,"afa27c")
		rod(Vector3(x+s*.396,y+1.356,z+.213),Vector3(x+s*.396,y+1.356,z+.223),.078,NIGHT)
	box(x,y+1.31,z+.192,.297,.197,.059,"e3aa4d",LIGHT,false,.827)
	box(x,y+1.88,z-.282,1.485,.513,.114,NIGHT)
	for dy in [-.266,.266]: box(x,y+1.88+dy,z-.272,1.535,.03,.136,BRASS,IRON)
	for dx in [-.756,.756]: box(x+dx,y+1.88,z-.272,.03,.562,.136,BRASS,IRON)
	words(x,y+1.885,z-.212,"047" if j==0 else "048",.331,"ffd587",0.,18.)
	box(x,y+.819,z+.225,1.217,.164,.032,MAPLE,WOOD)
	for i in 7: box(x+(.11*(i-3)),y+.843,z+.252,.055,.074,.039,"f2ce9c",IRON)


func corridor(n):
	var y=Y*n
	section("Gallery"+str(n))
	solid(Vector3(9. if n else -9.,y+.811,-1.267),Vector3(.495,1.622,.393))
	for i in 6:
		var x=-22.5+i*9.
		box(x,y+1.566,2.125,.476,3.136,.552,TOP,PAINT,true)
		box(x,y+.689,2.125,.523,1.378,.599,GREEN,GLAZE)
		box(x,y+1.405,2.125,.532,.058,.617,SEA,GLAZE)
		box(x,y+2.974,2.114,.798,.196,.773,CONCRETE)
		box(x,y+2.997,.023,.254,.171,3.96,CONCRETE)
		box(x+.262,y+2.386,2.003,.091,.401,.246,BRASS,IRON)
		if i in [0,2,3,5]:
			box(x,y+2.383,1.807,.43,.399,.116,BAR,IRON)
			for j in 7: box(x,y+2.246+j*.042,1.739,.342,.018,.029,NIGHT)
	for x in S.LINES:
		if n==1 and absf(x)>23.: continue
		# Individual recovery lines are painted across the corridor and
		# physically crossed in both directions; not global checkpoints.
		box(x,y+.006,.053,.071,.011,3.445,CREAM,LIGHT,false,.21)
		for side in [-1,1]:
			box(x,y+.007,.053+side*1.691,.46,.012,.054,CREAM,LIGHT,false,.21)
	for i in 5:
		var x=S.ROW[i]
		for side in [-1,1]:
			tube(x+side*2.53,y+3.079,.139,1.89,"e3f8e8",i%2==0 or side<0)
		box(x,y+2.67,-1.828,1.574,.399,.137,NIGHT)
		box(x,y+2.882,-1.822,1.616,.028,.154,BRASS,IRON)
		box(x,y+2.437,-1.759,1.479,.042,.038,"ffffff",SIGNAL,false,.92)
		bulb(x,y+2.603,.74,"a7d8ce" if i%2==0 else "e8c987",1.158 if n==0 else 1.354,7.2,25.)
		if i==2 and n==0:
			box(x,y+2.072,2.122,7.517,.102,.091,BAR,IRON)
			box(x,y+2.582,2.291,7.394,.831,.181,INK,PAINT)
			for dy in [-.428,.428]: box(x,y+2.582+dy,2.30,7.48,.044,.206,BRASS,IRON)
			for dx in [-3.72,3.72]: box(x+dx,y+2.582,2.30,.044,.90,.206,BRASS,IRON)
			words(x,y+2.575,2.39,"←   101      值 班 室      105   →",.35,"ffdba3",0.,36.)
		if n==1:
			box(x,y+.293,2.267,9.,.594,.203,GREEN,GLAZE)
			box(x,y+.597,2.267,9.,.051,.24,TOP,TILE)
			box(x,y+1.148,2.267,9.,.068,.103,BAR,IRON)
			for j in 36: box(x+(j-17.5)*.25,y+.871,2.267,.028,.539,.039,BAR,IRON)
	# Conduits, bracket clips and class-timing encoder along the inner wall.
	for delta in [-.036,.036]: box(0,y+2.991+delta,-1.819,44.93,.025,.036,SEA,IRON)
	for k in 19: box((k-9)*2.43,y+2.991,-1.81,.031,.166,.107,BAR,IRON)
	if n==1: solid(Vector3(0,y+.8,2.275),Vector3(51.2,1.6,.182))

func stairs(s):
	section("Stair"+str(s))
	var x=s*26.95
	var side="西" if s<0 else "东"
	for n in 2:
		var y=n*Y
		wall(s*28.516,-4.184,.212,13.225,y)
		wall(s*25.515,-10.604,6.02,.218,y)
		box(s*25.5,y+2.835,1.968,5.956,.422,.301,CONCRETE,GLAZE)
	box(25.5*s,2*Y-.086,-4.181,6.072,.172,13.269,TOP,TILE,true)
	# Upper walkway beside each stair, then a full-width turning landing.
	box(s*24.002,Y-.086,-2.902,3.005,.172,10.704,"b6b7a1",TILE,true)
	box(s*25.503,Y-.086,-9.469,6.017,.172,2.44,"b6b7a1",TILE,true)
	box(s*25.507,Y+.008,-9.26,5.78,.013,.063,CREAM,LIGHT,false,.22)
	wall(s*23.996,-1.607,2.928,.189)
	box(s*24.012,1.739,-1.492,2.554,1.081,.071,"214e46",PAINT)
	for dy in [-.552,.552]: box(s*24.012,1.739+dy,-1.484,2.62,.038,.094,BRASS,IRON)
	for dx in [-1.292,1.292]: box(s*24.012+dx,1.739,-1.484,.038,1.142,.094,BRASS,IRON)
	words(s*24.003,1.89,-1.445,side+" 梯    /    二楼",.288,"fff2c8")
	words(s*24.005,1.501,-1.445,"←  203    205" if s<0 else "203    205  →",.248,"eec682")
	box(s*25.487,2.028,-4.879,.179,4.062,6.755,GREEN,GLAZE,true)
	box(s*25.487,4.111,-4.879,.218,.105,6.764,TOP,TILE)
	box(s*25.487,Y+1.168,-4.879,.084,.083,6.741,BAR,IRON)
	for j in 22: box(s*25.487,Y+.968,-8.093+j*.304,.043,.51,.041,BAR,IRON)
	solid(Vector3(s*25.487,Y+1.119,-4.83),Vector3(.174,1.014,6.638))
	box(s*24.009,Y+.49,2.268,2.999,.98,.196,GREEN,GLAZE)
	box(s*24.01,Y+1.096,2.268,3.018,.064,.124,BAR,IRON)
	# Two floors have different widths at the stair opening. Only the top
	# portion is capped; the ground route is open into the playground.
	box(s*25.50,Y+.624,.416,.19,1.248,3.934,GREEN,GLAZE,true)
	box(s*25.50,Y+1.296,.416,.22,.084,3.934,TOP,TILE)
	# Underlying ramp top line goes from (z=-1.65, y=0) to (-8.25, Y).
	var run=6.60
	var theta=atan2(Y,run)
	var up=Vector3(0,cos(theta),sin(theta))
	var center=Vector3(x,Y*.5,-4.95)-up*.102
	solid(center,Vector3(2.816,.204,sqrt(Y*Y+run*run)),Vector3(theta,0,0))
	for j in 20:
		var h=Y/20.*(j+.5)
		var z=-1.65-run/20.*(j+.5)
		box(x,h-.132,z,2.814,.264,.331,"8c968c",TILE)
		box(x,h+.004,z+.127,2.819,.018,.058,BRASS if j in [0,1,9,18,19] else BAR,IRON)
		if j%2==0:
			rod(Vector3(x+s*1.22,h+.37,z),Vector3(x+s*1.397,h+.37,z),.024,BAR)
	rod(Vector3(x+s*1.222,.91,-1.65),Vector3(x+s*1.222,Y+.91,-8.25),.042,"95744e",WOOD)
	for a in [0.,1.]:
		var z=-1.08-8.50*a
		tube(x,3.052+Y*a,z,1.81,"ffe2aa",true)
		bulb(x,2.67+Y*a,z,"f5c28d",1.45,6.16,20.)
	# Lamp suspended above the open flight, high enough for jumping.
	tube(x,2.*Y-.19,-4.64,1.56,GLOW,true)
	bulb(x,4.53,-4.628,"e6e7bd",1.29,5.726,19.)
	bulb(s*23.848,5.947,-3.28,"a5dad6",1.045,6.57,18.)
	# Split upper landing signage cleanly across stair shaft (visible while ascending) & turn walkway.
	box(26.95*s,Y+1.923,-10.465,2.52,.92,.103,SEA)
	for dy in [-.472,.472]: box(26.95*s,Y+1.923+dy,-10.456,2.58,.038,.124,BRASS,IRON)
	for dx in [-1.275,1.275]: box(26.95*s+dx,Y+1.923,-10.456,.038,.984,.124,BRASS,IRON)
	words(26.95*s,Y+2.095,-10.401,"二楼  ·  "+side+"梯",.248,CREAM)
	words(26.95*s,Y+1.735,-10.401,"→  203 · 广播室" if s<0 else "203 · 广播室  ←",.188,"eec682")
	box(24.0*s,Y+1.923,-10.465,2.46,.92,.103,SEA)
	for dy in [-.472,.472]: box(24.0*s,Y+1.923+dy,-10.456,2.52,.038,.124,BRASS,IRON)
	for dx in [-1.245,1.245]: box(24.0*s+dx,Y+1.923,-10.456,.038,.984,.124,BRASS,IRON)
	words(24.0*s,Y+2.085,-10.401,"二楼连廊",.225,CREAM)
	words(24.0*s,Y+1.74,-10.401,"203 · 广播室",.192,"eec682")
	for j in 3:
		var z=-2.77-2.28*j
		var h=Y*(.284+j*.313)+1.172
		box(s*28.384,h,z,.078,1.014,1.307,"70473a",WOOD)
		box(s*28.337,h,z,.038,.951,1.217,"d6cda8",PAPER)
		words(s*28.307,h,z,["一","二","三"][j],.572,"9f4032",-s*JS,14.)


func playground():
	section("RollCall")
	# PA control and chalked assembly areas leave a clear path toward campus.
	box(0,.489,10.118,2.27,.978,.848,SEA,IRON,true)
	box(0,.999,10.144,2.414,.094,.913,MAPLE,WOOD)
	box(0,1.17,10.128,1.68,.246,.671,BAR,IRON)
	box(0,1.195,10.47,1.563,.148,.033,DARK)
	box(0,1.20,10.494,.261,.082,.022,"a7edb0",LIGHT,false,.68)
	for s in [-1,1]:
		for j in 4: box(s*(.258+.119*j),1.194,10.504,.048,.066,.028,BRASS,IRON)
		box(s*.71,1.332,10.129,.093,.083,.097,BRASS,IRON)
		for j in 4: box(s*(.314+.086*j),1.329,10.158,.032,.074,.169,TOP,IRON)
	rod(Vector3(-.384,1.296,9.971),Vector3(-.246,1.607,10.177),.023,DARK)
	rod(Vector3(-.246,1.607,10.177),Vector3(-.184,1.658,10.298),.055,BAR)
	box(0,.646,10.556,2.01,.459,.054,INK)
	for dy in [-.242,.242]: box(0,.646+dy,10.564,2.07,.03,.072,BRASS,IRON)
	for dx in [-1.02,1.02]: box(dx,.646,10.564,.03,.514,.072,BRASS,IRON)
	words(0,.646,10.59,"课 间 操    /    播 音 台",.154,"ffde9f",0.,17.)
	bulb(0,2.48,11.18,"ffe0a0",1.87,5.81,17.)
	for z in [8.42,13.5]:
		box(0,.007,z,7.93,.013,.074,CREAM,LIGHT,false,.23)
	for z in [14.84,17.08]: box(0,.009,z,6.,.015,.081,CREAM,LIGHT,false,.39)
	for s in [-1,1]: box(3.*s,.009,15.96,.076,.015,2.241,CREAM,LIGHT,false,.39)
	for x in [-3.,3.]:
		for i in 5: box(x,.005,3.17+i*1.1,.065,.009,.764,"ddbc8f",TRACK)
	# Drain channel between covered gallery and the rain-dark rubber track.
	box(0,.007,2.658,56.91,.011,.32,"384d4b",IRON)
	for j in 279: box((j-139)*.204,.016,2.658,.124,.013,.253,"162324",IRON)
	for i in 9: box(0,.009,3.48+i*1.287,47.62,.01,.028,"c9916e",TRACK)
	section("SouthGate")
	solid(Vector3(0,2.,17.496),Vector3(57.27,4.,.198))
	box(0,3.42,17.25,7.86,.652,.755,"bac3b2",GLAZE)
	box(0,3.828,17.25,8.564,.164,.941,SEA,TILE)
	box(0,3.42,16.827,5.553,.552,.139,SEA)
	for dy in [-.29,.29]: box(0,3.42+dy,16.818,5.64,.044,.164,BRASS,IRON)
	for dx in [-2.80,2.80]: box(dx,3.42,16.818,.044,.624,.164,BRASS,IRON)
	words(0,3.417,16.748,"南 校 门      /      全 员 点 名",.286,"ffe8a9",PI)
	for s in [-1,1]:
		box(3.44*s,1.754,17.26,.655,3.508,.813,GREEN,GLAZE,true)
		box(3.44*s,1.622,16.824,.436,2.035,.085,"243334",IRON)
		for dy in [-1.032,1.032]: box(3.44*s,1.622+dy,16.816,.48,.04,.106,BRASS,IRON)
		words(3.44*s,1.63,16.77,"放\n学\n铃" if s>0 else "校\n门\n口",.302,"ffd99b",PI)
		box(s*1.58,1.313,17.463,3.143,2.628,.078,"384342",IRON)
		for i in 18:
			box(s*(.088+i*.174),1.485,17.389,.07,2.73,.091,"65716a",IRON)
		box(s*1.58,2.59,17.338,3.10,.108,.072,BRASS,IRON)
		for z in [16.77,17.75]: box(s*2.86,3.08,z,.261,.188,.082,"ffe8bf",LIGHT,false,1.31)
		bulb(s*2.73,2.81,16.33,"ffd4a1",1.01,5.7,17.)
	box(0,2.03,17.306,3.171,.698,.085,NIGHT)
	for dy in [-.362,.362]: box(0,2.03+dy,17.298,3.25,.038,.108,BRASS,IRON)
	for dx in [-1.608,1.608]: box(dx,2.03,17.298,.038,.762,.108,BRASS,IRON)
	words(0,2.03,17.251,"请站在白框内等候",.227,CREAM,PI,21.)

func surround(s):
	section("Playfield"+str(s))
	box(s*28.48,1.292,9.799,.25,2.584,15.413,CONCRETE,PAINT,true)
	box(s*28.48,2.627,9.799,.406,.097,15.413,SEA,TILE)
	box(s*16.16,1.292,17.494,24.76,2.584,.255,CONCRETE,PAINT)
	box(s*16.16,2.641,17.494,24.76,.137,.467,SEA,TILE)
	for j in 6:
		box(s*(4.9+4.389*j),1.511,17.464,.435,3.022,.378,GREEN,GLAZE)
		box(s*(4.9+4.389*j),3.1,17.464,.513,.157,.489,SEA,TILE)
	for i in 3:
		var x=s*(7.15+i*8.675)
		box(x,.266,15.483,2.496,.532,2.127,"7d5e49",GLAZE,true)
		box(x,.553,15.483,2.614,.082,2.241,"af8b69",TILE)
		box(x,.609,15.483,2.388,.043,1.957,"4b4137")
		rod(Vector3(x,.622,15.483),Vector3(x+.112,4.236,15.421),.171,"574339",WOOD)
		for j in 9:
			var t=j*2.38
			var tip=Vector3(x+cos(t)*1.27,3.42+j*.327,15.322+sin(t)*1.487)
			rod(Vector3(x,1.88+j*.237,15.483),tip,.074,"554737",WOOD)
			oval(tip.x,tip.y+.357,tip.z,2.56,2.174,2.816,"254a39" if j%2 else "365c4f",FOLIAGE)
	# Basketball hoops at the ends of a painted half court. Hollow backboards
	# and a simple rope basket stay identifiable from the upper floor.
	var px=s*24.647
	box(px,.349,8.026,1.111,.698,2.286,GREEN,IRON,true)
	box(px,1.88,8.026,.215,3.163,.228,SEA,IRON)
	rod(Vector3(px,2.421,8.026),Vector3(px-s*1.296,3.323,8.026),.073,SEA)
	box(px-s*.67,3.519,8.026,1.512,.103,.996,SEA,IRON)
	box(px-s*1.35,3.494,8.026,.082,1.182,1.88,"bac1b0",PAINT)
	for z in [-.308,.308]: box(px-s*1.397,3.309,8.026+z,.024,.511,.045,"914832")
	for h in [3.069,3.56]: box(px-s*1.397,h,8.026,.024,.044,.659,"914832")
	var base=Vector3(px-s*1.662,3.047,8.026)
	for i in 15:
		var a=Vector3(cos(TAU*i/15.),0,sin(TAU*i/15.))
		var b=Vector3(cos(TAU*(i+1)/15.),0,sin(TAU*(i+1)/15.))
		rod(base+.228*a,base+.228*b,.018,"c85b32",IRON)
		if i%2==0:
			rod(base+.228*a,base+Vector3(0,-.352,0)+b*.133,.008,"d7d4bd")
	var lane=s*19.71
	for sign_z in [-1,1]: box(lane,.02,8.026+2.393*sign_z,7.212,.007,.049,"dfc6a4",PAINT)
	box(s*16.111,.02,8.026,.057,.007,4.811,"dfc6a4",PAINT)
	for i in 33:
		var t=PI*i/32.
		box(s*(16.112-2.406*sin(t)),.017,8.026+2.406*cos(t),.245,.009,.055,"dfc6a4",PAINT,false,0.,-s*t)
	for z in [4.95,12.81]:
		box(s*27.849,1.97,z,.115,3.924,.115,BLUE,IRON)
		box(s*27.643,3.941,z,.559,.193,.322,"ffde9f",LIGHT,false,.99)
		bulb(s*27.265,3.736,z,"f3b678",1.26,7.43,24.)

func skyline(s):
	section("NightBlock"+str(s))
	for i in 8:
		var x=(i-3.5)*10.8
		var z=s*(29.+seedgen.randf_range(0.,15.))
		var floors=seedgen.randi_range(3,10)
		box(x,floors*1.45-2.,z,9.942,floors*2.9+4.,8.34,"2b3a43")
		box(x,floors*2.9,z,10.21,.441,8.614,"202b36")
		for j in floors:
			for k in 4:
				var bright=seedgen.randf()
				if bright<.64: continue
				box(x+(k-1.5)*2.231,1.612+j*2.86,z-s*4.214,1.226,1.396,.059,"e2b67b" if bright>.86 else "638599",LIGHT,false,.368 if bright>.86 else .136)
				box(x+(k-1.5)*2.231,1.612+j*2.86,z-s*4.266,.039,1.401,.07,BAR,IRON)

