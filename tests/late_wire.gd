extends SceneTree

const R=preload("res://office/round.gd")
const W=preload("res://office/wire.gd")
var cases=0
var errors=0

func _initialize():
	call_deferred("run")

func verify(ok, text):
	cases+=1
	if not ok:
		errors+=1
		push_error(text)
	else: print("OK ",text)

func run():
	for people in [2,4]:
		for extension in [1,2,3,4]:
			var sender=R.new()
			var guest=R.new()
			var wire=W.new()
			# Public room 6 deliberately uses the legacy row on both ends.
			sender.internet=R.Internet.new()
			guest.internet=R.Internet.new()
			sender.set_late_floor(extension)
			sender.time_passed=12.5
			for id in range(1,people+1):
				sender.peers[id]={"slot":id-1,"p":sender.spawn_point(id-1),"yaw":0.,"pitch":0.,"lit":false,"down":false,"fast":false,"stamina":1.,"marked":false,"air":false,"alt":0.,"crouch":0.}
			guest.host=false
			var target={"stamp":0,"ack":0,"id":2,"notes":[]}
			var frame=wire.state(sender,target)
			verify(wire.accept_state(guest,frame) and guest.late_floor()==extension and guest.late_snapshot()==sender.late_snapshot(),"WAN codec floor %d with %d peers"%[extension,people])
			verify(guest.peers.size()==people and guest.me==2 and is_equal_approx(guest.time_passed,12.5),"peer roster and shared time")
			var bad=frame.duplicate()
			bad[36]=(bad[36]&31)|224
			verify(not wire.accept_state(guest,bad),"invalid floor id")
			bad=frame.duplicate()
			bad.encode_float(37,NAN)
			verify(not wire.accept_state(guest,bad),"reject invalid phase before state mutation")
			verify(not wire.accept_state(guest,frame.slice(0,frame.size()-3)),"reject truncated floor packet")
			if extension==3:
				for intended in [[1,3,1,2.5,1,2,0,0,0,0],[2,7,1,2.5,1,2,0,0,0,0],[3,7,1,2.5,1,0,0,0,0,0],[4,7,1,2.5,1,0,0,0,0,0]]:
					intended=intended.slice(0,6)
					if not intended[5]: intended[4]=-1
					for slot in 4:
						intended.append_array([1.,0.,-5.,.5,5. if int(intended[5])&(1<<slot) else -1.])
					sender.school.unpack(intended)
					var update=wire.state(sender,target)
					verify(wire.accept_state(guest,update) and guest.late_snapshot()==intended,"school stable phase %d / %d peers"%[intended[0],people])
					update.encode_float(41,2.25)
					verify(not wire.accept_state(guest,update) and guest.late_snapshot()==intended,"school rejects invalid progress atomically")
			guest.free()
			sender.free()
	print("LATE WIRE ",cases," CASES / ",errors," ERRORS")
	quit(errors)
