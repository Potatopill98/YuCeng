extends SceneTree
var errors=0
var count=0
var i=0
func _initialize(): call_deferred("run")
func frames(n):
	for j in n: await physics_frame
func check(ok,label):
	count+=1
	if not ok:
		errors+=1
		print("FAIL ",i," ",label)
func run():
	var speed=preload("res://school/pursuit.gd").SPEED
	var pace=preload("res://office/motion.gd").SPRINT
	check(speed>=pace*.96 and speed<pace,"doll nearly matches player sprint")
	for idx in 8:
		i=idx
		var g=preload("res://office.tscn").instantiate()
		root.add_child(g)
		g.testing=true
		await frames(3)
		g.chapter=i
		g.cotton=false
		g.apply_settings()
		g.begin(0)
		await frames(9)
		var r=g.game
		var s=g.score
		print(i," room ",s.chapter," loop ",s.room.playing)
		check(s.chapter==i and s.room.playing and s.room.stream.loop,"chapter stem")
		g.paused=true
		await frames(6)
		await process_frame
		check(s.room.stream_paused,"solo pause")
		g.paused=false
		await frames(6)
		await process_frame
		check(not s.room.stream_paused,"resume")
		g.cotton=true
		g.apply_settings()
		await frames(4)
		check(not s.room.playing and not s.chase.playing and not s.strike.playing,"cotton")
		g.cotton=false
		g.apply_settings()
		await frames(5)
		check(s.room.playing,"horror resumes")
		if i==6:
			var sc=r.school
			g.set_physics_process(false)
			sc.fault_bits=1
			await frames(20)
			check(s.chase.playing and s.chase.volume_db>-15.,"chase")
			sc.fault_bits=0
			await frames(65)
			check(not s.chase.playing,"white line")
			g.set_physics_process(true)
		if i!=5 and i!=7:
			r.add_player(2)
			r.knock_down(r.peers[2])
			await frames(4)
			check(s.witnesses[1].playing,"spatial catch")
			r.knock_down(r.peers[1])
			await frames(4)
			check(s.strike.playing,"strike")
			await frames(26)
			check(not s.room.playing and not s.chase.playing,"duck")
			g.cotton=true
			g.apply_settings()
			await frames(6)
			await process_frame
			check(not s.strike.playing,"mute strike")
		if i==7:
			var rig=g.level.dread
			check(rig.warning(12.24,true,false,false)>.95 and rig.warning(12.84,true,false,false)<.01,"red lamp on and off")
			check(rig.warning(12.24,false,false,false)>.35 and rig.warning(12.84,false,false,false)<.01,"foyer signal")
			check(rig.warning(12.24,true,true,false)==rig.warning(12.84,true,true,false),"soft steady")
			check(rig.warning(12.24,true,true,true)==rig.warning(12.84,true,true,true),"cotton steady")
			check(rig.power_drop(3.2,true,true)>.8 and rig.power_drop(3.2,false,true)==0.,"relay")
			r.outcome=r.LOST
			r.runout.end_at=r.time_passed
			r.runout.phase=3
			r.sync_progress()
			await frames(5)
			check(s.strike.playing and s.failed,"047")
		g.stop_audio()
		r.shutdown()
		g.queue_free()
		await frames(5)
	print("SOUND CHECKS ",count," ERRORS ",errors)
	await create_timer(.45).timeout
	quit(errors)

