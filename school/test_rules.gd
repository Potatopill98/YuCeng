extends SceneTree
# Isolated simulation checks with synthetic frames. They are NOT walkthroughs.
# test_route.gd is the entry-point / movement / E / ENet verification.
const S=preload("res://school/service.gd")
const Campus=preload("res://school/campus.res")
var checks=0
var fails=0

class Body:
	extends RefCounted
	var position=Vector3.ZERO
	var last_press=0
	func reset(a,_press):
		position=a.p
		a.alt=0.
		a.air=false
		a.crouch=0.

class Round:
	extends RefCounted
	const WON=2
	var outcome=0
	var time_passed=0.
	var peers={}
	var bodies={}
	var code=0
	var emitted=0
	var synced=0
	func notify(_line,_sound): emitted+=1
	func sync_progress(): synced+=1
	func add(id,pos):
		peers[id]={p=Vector3(pos.x,0,pos.z),slot=id-1,alt=pos.y,air=false,down=false,crouch=0.,fast=false}
		bodies[id]=Body.new()

func check(ok,what):
	checks+=1
	if not ok:
		fails+=1
		printerr("FAIL school rules ",what)

func _initialize():
	run.call_deferred()

func network_fields():
	var patterns=0
	var reject=0
	for m in [0,1,2,3,7]:
		for phase in [S.WAIT,S.ROLL,S.REPLAY,S.LEAVE,S.DONE]:
			if (phase==S.WAIT and m!=0) or (phase==S.ROLL and m==7) or (phase>S.ROLL and m!=7): continue
			for v in 2:
				var b=S.new()
				b.phase=phase
				b.marks=m
				b.duplicate=v
				if phase not in [S.WAIT,S.DONE]:
					b.started=10.25
					b.fault_cycle=9
					b.fault_bits=13
					b.released=[10.25,-1.,10.25,10.25]
				var state=b.pack()
				var mirror=S.new()
				var web=Array(PackedFloat32Array(state))
				mirror.unpack(web)
				check(mirror.pack()==state and S.valid(web) and S.valid(state),"state pair "+str(state))
				patterns+=1
				for i in S.SIZE:
					for f in [NAN,INF,-INF,"bad",null]:
						var bad=state.duplicate()
						bad[i]=f
						check(not S.valid(bad),"corrupt "+str(i))
						reject+=1
					if i==3 or i>=6: continue
					var fraction=state.duplicate()
					fraction[i]=.75
					check(not S.valid(fraction),"noninteger "+str(i))
					reject+=1
	for bad in [[],[0,0,0,1,-1,0],[4,0,0,1,0,1],[1,4,1,1,0,0],[1,3,0,-1.,0,0],[1,3,0,1,-2,0],[1,3,2,1,-1,0],[1,7,0,1,-1,0],[1,3,0,1,1,34],[1,3,0,1,-1,2],[2,3,0,1,-1,2]]:
		check(not S.valid(bad),"out-of-domain snapshot "+str(bad))
		reject+=1
	print("SCHOOL state pairs=",patterns," malformed rejected=",reject)

func timings():
	var b=S.new()
	b.phase=S.ROLL
	b.started=1.2
	var old=-1
	var interruptions=0
	for j in 12001:
		var t=b.started+j*.005
		var sig=b.signal_at(t)
		if sig!=old:
			check((old==-1 and sig==1) or old%4+1==sig,"phase order "+str(sig))
			old=sig
			interruptions+=1
		if sig==3: check(b.remains(t)<=1.818,"warning length")
	check(interruptions>=32,"repeating variable tempo")
	var pass_cases=0
	var punish_cases=0
	for rate in [30,60,90,120]:
		for rush in [1.34,2.68,4.92]:
			for delay in [0.,.075,.136,.20,.32,.38,.416,.63,.87]:
				var sim=S.new()
				var r=Round.new()
				r.add(1,Vector3(3,0,0))
				var a=r.peers[1]
				sim.phase=S.ROLL
				var start=S.WALK[0]
				for j in range(-6,rate+1):
					r.time_passed=start+j/float(rate)
					a.p.x+=rush/rate if j/float(rate)<=delay else 0.
					sim.simulate(r,1./rate)
				var predicted=delay>.55
				check(sim.fault(a,r.time_passed)==predicted,"jitter "+str([rate,rush,delay]))
				if predicted: punish_cases+=1
				else: pass_cases+=1
	print("SCHOOL stop jitter clean=",pass_cases," deliberate overshoots=",punish_cases)

func authority():
	var r=Round.new()
	var b=S.new()
	r.add(1,Vector3(0.,0.,11.81))
	r.add(2,Vector3(0.,0.,11.81))
	r.add(3,Vector3(0.,0.,11.81))
	r.add(4,Vector3(0.,0.,11.81))
	r.code=1
	b.action(r,1,0)
	check(b.phase==S.ROLL and b.duplicate==1,"start at PA")
	# Sleeping in 203 early, or standing on its XZ below the upper floor,
	# cannot satisfy the third recording.
	r.add(1,S.CIRCLES[0])
	r.add(2,S.CIRCLES[1])
	r.add(3,S.CIRCLES[2])
	r.add(4,Vector3(0,0,-7.86))
	for t in [5.46,5.96,7.90]:
		r.time_passed=t
		b.simulate(r,.016)
	check(b.marks==3,"two lower rooms one call")
	r.add(3,Vector3(0,0,-7.86))
	for t in [12.61,13.01,14.94]:
		r.time_passed=t
		b.simulate(r,.016)
	check(b.marks==3,"no cross-floor mark")
	r.add(3,S.CIRCLES[2])
	for t in [18.92,19.35,20.90]:
		r.time_passed=t
		b.simulate(r,.016)
	check(b.marks==7 and b.phase==S.REPLAY,"upper report")
	r.add(2,Vector3(18.8,0,-7.53))
	b.action(r,2,S.TRACK_B)
	check(b.phase==S.REPLAY,"same XZ below controls rejected")
	r.add(2,Vector3(18.8,S.UPPER,-7.53))
	b.action(r,2,32)
	b.action(r,2,S.TRACK_A)
	check(b.phase==S.REPLAY,"wrong reel")
	b.action(r,2,S.TRACK_B)
	check(b.phase==S.LEAVE,"correct reel")
	for id in 4: r.add(id+1,Vector3(id*.35,0,16))
	for t in [26.53,27.01]:
		r.time_passed=t
		b.simulate(r,.016)
	r.time_passed=27.35
	r.peers[3].alt=.23
	r.peers[3].air=true
	b.simulate(r,.016)
	check(b.fault_bits==4 and b.fault(r.peers[3],r.time_passed),"jump triggers only P3")
	check(r.peers[1].p.z==16 and r.peers[2].p.z==16 and r.peers[4].p.z==16,"teammates not moved")
	r.time_passed=28.91
	b.simulate(r,.016)
	check(r.outcome==0,"incomplete party stays")
	r.peers.erase(3)
	r.bodies.erase(3)
	for t in [33.64,39.7,41.55]:
		r.time_passed=t
		b.simulate(r,.016)
	check(r.outcome==r.WON and b.phase==S.DONE,"dropped teammate does not deadlock")

func audio_checks():
	var crcs={}
	for stream in Campus.cues:
		var bytes=stream.data
		var energy=0.
		var max_abs=0
		for j in bytes.size()/2:
			var val=bytes.decode_s16(2*j)
			energy+=float(val)*val
			max_abs=maxi(max_abs,absi(val))
		var rms=sqrt(energy/(bytes.size()/2))
		check(max_abs<31500 and rms>1100. and rms<10000. and stream.get_length()>.3,"cue dynamics")
		crcs[bytes.hex_encode().sha256_text()]=true
	check(crcs.size()==5,"five distinct cues")

func run():
	network_fields()
	timings()
	authority()
	audio_checks()
	print("SCHOOL RULES ",checks," checks ",fails," failures")
	quit(0 if not fails else 1)

