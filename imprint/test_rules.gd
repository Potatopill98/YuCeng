extends SceneTree
const R=preload("res://imprint/negative.gd")
var checks:=0
var fails:=0

func expect(ok:bool,msg:String)->void:
	checks+=1
	if not ok:
		fails+=1
		if fails<16:printerr("FAIL ",msg)

func _initialize()->void:
	for hz in [15,30,60,120]:
		exercise(hz)
	var art:=load("res://imprint/developed.res") as Texture2D
	expect(art.get_width()==512 and art.get_height()==288,"real baked contact print")
	for clip in preload("res://imprint/foley.gd").FILES:
		var abs_max:=0
		var nonzero:=0
		var buf:PackedByteArray=clip.data
		for i in range(0,buf.size(),2):
			var v:=absi(buf.decode_s16(i))
			abs_max=maxi(abs_max,v)
			if v>0:nonzero+=1
		expect(abs_max>2800 and abs_max<32766 and nonzero>1000,"audible, no PCM peak clipping")
	print("IMPRINT_RULES ",checks," checks, ",fails," failures")
	quit(1 if fails else 0)

func exercise(hz:int)->void:
	var step:=1./hz
	var r:=R.new()
	var image:=r.image()
	for index in 2:
		for x in 8:
			for y in 5:
				var lit:=image.get_pixel(x+8*index,4-y).r>.5
				expect(lit==(R.NEGATIVES[index][y][x]=="."),"same hole under mask")
	expect(not r.immerse(),"cannot expose from A")
	r.grab()
	for i in hz*2:r.register(-1.,step,true)
	expect(r.slide==0 and not r.developing,"stopped at end of slide A")
	for i in hz*2:r.register(1.,step,true)
	expect(r.slide==1. and not r.developing,"held is not released")
	r.register(0.,step,false)
	expect(r.slide==0. and not r.engaged and not r.developing,"displaced operator cancels")
	r.grab()
	r.grab()
	for i in hz*3:
		r.register(0.,step,true)
		if r.developing:break
	expect(r.developing,"second press seats slide")
	r.register(0.,step,false)
	expect(not r.developing and r.plate==0 and r.slide==0.,"cancel during exposure safely")
	for k in 13:
		var old:=r.plate
		r.grab()
		if k%2:r.grab()
		for i in 5*hz:
			var turn:=float(1-2*old) if i<roundi(hz*.946) and k%2==0 else 0.
			r.register(turn,step,true)
			expect(r.slide>=0. and r.slide<=1.,"slide travel")
			if r.plate!=old:break
		expect(r.plate==1-old and r.exposures==k+1 and not r.engaged,"swap once")
	expect(r.immerse() and not r.immerse(),"one sheet")
	for i in 6*hz:
		r.advance(Vector3(-1,0,-13.7),step)
		expect(r.soak>=R.WET or is_zero_approx(r.rail),"print before entry")
	expect(r.rail==1.,"reached room")
	for z in [-16.4,-17.0,-18.94,-19.27,-17.42,-14.0,-18.0,-17.92,-19.59]:
		r.advance(Vector3(3,0,z),step)
		expect(not r.latched and absf(r.moved-smoothstep(0.,3.23,-16.45-z))<.0001,"distance, not a timer")
		var stopped:=r.moved
		for i in hz*2:
			r.advance(Vector3(3,0,z),step)
			expect(r.moved==stopped and not r.finished and r.door==0.,"stationary worker")
	r.advance(Vector3(3,0,-19.74),step)
	r.advance(Vector3(3,0,-13),step)
	expect(r.moved==1. and r.latched and absf(r.chair_x()-4.57)<.001,"cannot crush on retreat after stripe")
	for i in hz*2:r.advance(Vector3(-3.78,0,-25.11),step)
	expect(r.door==1. and not r.finished,"opening door is not exit")
	r.advance(Vector3(-3.78,.0,-29.7),step)
	expect(not r.finished and r.receipt==1.0,"printed at counter but turn not yet walked")
	r.advance(Vector3(-7.51,.037,-29.7),step,false)
	expect(not r.finished,"airborne posture is not safe exit")
	r.advance(Vector3(-7.51,.0,-29.7),step)
	expect(r.finished,"feet on landing")
