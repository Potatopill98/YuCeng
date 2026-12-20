extends SceneTree
## Pure controls, reach, safety and meeting tests at multiple tick sizes.
const R:=preload("res://ajar/latch.gd")
const AUDIO:=preload("res://ajar/foley.gd")
const STEPS:=[15,30,60,120]
var count:=0
var err:=0
var worst:=0.
var clips:=0

func check(ok:bool,desc:String)->void:
	count+=1
	if not ok:
		if err<10:printerr("FAIL ",desc)
		err+=1

func elapse(r:R,p:Vector3,hz:int,n:float)->void:
	for i in ceili(hz*n):r.tick(p,1./hz,true,Vector3.ZERO)

func test_path(hz:int)->void:
	var r:=R.new()
	var from_room:=Vector3(0.,0.,1.42)
	var from_hall:=Vector3(.46,0.,-2.245)
	var clerk:=R.RACK+Vector3(.0,0.,1.32)
	check(r.use(R.START,true)==R.NONE,"no remote pull")
	check(r.use(from_room,false)==R.NONE,"no airborne control")
	check(r.use(from_room,true)==R.PULL,"pull")
	elapse(r,from_room,hz,1.23)
	check(r.leaf==R.FULL and not r.visited and r.screen==0.,"no visit by merely opening")
	elapse(r,R.START,hz,2.3)
	check(r.leaf==0. and r.closures==1 and not r.visited,"a click before leaving cannot release the repeat")
	check(r.use(from_room,true)==R.PULL,"try again")
	elapse(r,from_room,hz,1.41)
	var mid:=Vector3(.0,.0,-1.327)
	elapse(r,mid,hz,2.41)
	check(r.stalled and r.closures==1 and not r.visited,"standing in the arc is safe")
	check(r.clearance(mid,R.ORIGIN,r.leaf)>.293,"swing safety margin")
	elapse(r,from_hall,hz,2.34)
	check(r.leaf==0. and r.closures==2 and r.visited and r.screen==R.FULL,"first satisfactory latch")
	check(r.use(clerk,true)==R.TAKE,"pick up")
	check(r.use(clerk,false)==R.NONE and r.stop==R.IN_HAND,"cannot place while jumping")
	check(r.use(R.RACK,true)==R.SHIFT and r.stop==R.IN_HAND,"no clipping into misplaced wood")
	check(r.use(Vector3(1.83,.0,-4.5),true)==R.NONE and r.stop==R.IN_HAND,"no arbitrary drop")
	check(r.use(from_hall,true)==R.PULL,"operate door with object")
	elapse(r,from_hall,hz,1.54)
	check(r.target(R.mark(),true)==R.SHIFT,"cannot brace inside your own body")
	check(r.target(Vector3(-1.373,0.,-1.47),true)==R.NONE,"cannot install across a solid leaf")
	check(r.use(from_hall,true)==R.PROP,"brace on mark")
	elapse(r,from_hall,hz,3.26)
	check(r.seated and r.leaf==R.HELD and r.other==0.,"steady brace independent of timer")
	check(r.target(Vector3(-1.253,0.,-1.55),true)==R.NONE,"cannot retrieve through metal")
	check(r.use(from_hall,true)==R.LIFT,"remove")
	elapse(r,from_hall,hz,1.43)
	check(r.leaf==0. and r.stop==R.IN_HAND and not r.seated,"retract no warp")
	r.use(from_hall,true)
	elapse(r,from_hall,hz,1.64)
	r.use(from_hall,true)
	elapse(r,from_hall,hz,.82)
	var plane:=Vector3(.0,.0,R.REPEAT-.63)
	for i in hz*5:
		r.tick(plane,1./hz,true,Vector3.ZERO)
		check(not r.finished and r.leaf==R.HELD,"fixed first leaf during reveal")
		check(r.other>=0. and r.other<=R.FULL and r.stir>=.0 and r.stir<=1.,"physical reveal bounds")
		if r.far_step==2:check(r.other==R.FULL,"the block only slides when the door has cleared it")
		if r.met:check(r.other==R.HELD and r.other_stop.is_equal_approx(R.mark(true)),"latch requires real contact")
	check(r.met and r.seated and not r.finished,"cannot exit by waiting")
	r.use(from_hall,true)
	elapse(r,mid,hz,1.7)
	check(r.stalled and r.leaf>0. and r.met and r.other==R.HELD,"taking wood back is not a false latch; the far stop waits for full closure")
	elapse(r,from_hall,hz,4.74)
	check(r.stop==R.IN_HAND and r.other==0. and not r.met and r.other_stop==R.RAIL,"late return")
	check(r.use(clerk,true)==R.PUT_BACK and r.stop==R.ON_MARK,"restock without reset")

func test_sweep()->void:
	var r:=R.new()
	for mirrored in [true,false]:
		var hinge:Vector3=R.BACK if mirrored else R.ORIGIN
		for sx in range(-4,25):
			for sz in range(-24,5):
				var p:=hinge+Vector3(float(sx)*(-.1 if mirrored else .1),.0,float(sz)*.1)
				for opening in [true,false]:
					var start:=0. if opening else R.FULL
					if R.clearance(p,hinge,start,mirrored)<R.RADIUS:continue
					var stop:=r.sweep(p,hinge,start,R.FULL if opening else .0,mirrored)
					var distance:=R.clearance(p,hinge,stop,mirrored)
					worst=maxf(worst,R.RADIUS-distance)
					check(distance>=R.RADIUS-.0001,"even one whole gesture must not intersect a stationary capsule")
					for sub in 7:
						var t:=lerpf(start,stop,float(sub+1)/7.)
						check(R.clearance(p,hinge,t,mirrored)>=R.RADIUS-.0001,"no tunnelling under low frame rate")
		var p:=R.mark(mirrored)
		var a:float=-R.HELD if mirrored else R.HELD
		var offset:=(p-hinge).rotated(Vector3.UP,-a)
		check(absf(offset.z-(R.HALF_THICK+R.STOP_D))<.00001,"visible stop face meets the door")
		check(absf(offset.x)+R.STOP_W<R.LENGTH,"contact is within free leaf range")

func _initialize()->void:
	for hz in STEPS:test_path(hz)
	test_sweep()
	for clip:AudioStreamWAV in AUDIO.SONG:
		check(clip.mix_rate==22050 and clip.data.size()>0 and clip.format==AudioStreamWAV.FORMAT_16_BITS and not clip.stereo,"bounded mono resource")
		for i in clip.data.size()/2:
			if absi(clip.data.decode_s16(i*2))>=32767:clips+=1
		check(clips==0,"no clipped source sample")
	check(AUDIO.SONG[0].loop_end*2==AUDIO.SONG[0].data.size(),"seamless ballast extents")
	print("AJAR_RULES ",count," checks, ",err," failures, worst overlap=",worst," clipped samples=",clips)
	quit(1 if err else 0)
