extends RefCounted
## Mechanical relay. The only trace is a pull and a release on this particular
## grounded lever. There is no input log, ghost transform, file or rewind.
const START:=Vector3(-1.52,.044,7.38)
const FOOT:=3.79
const MIN_TIME:=2.4
const MAX_TIME:=6.0
const TRAVEL:=.23
const RETURN:=.363
const HIGH:=3.048
const PILOT:=.709
const SOLE:=.173
const STAMP:=Vector3(-1.68,1.718,-21.733)
const EXIT:=Vector3(2.22,.0,-26.764)
const PORT:=[Vector3(1.68,0.,0.),Vector3(-1.68,0.,-17.)]
const DESK:=[Vector3(-1.52,.0,2.45),Vector3(1.52,.0,-14.55)]
const MARK:=5.18
const RUNNER:=1.722
const MARGIN:=.000001

enum Cue {PULL, RECORD, FAIL, TEST, START_TAPE, PLATE, OPEN, RETURNING, RELEASE, CATCH, STAMPED, PADLOCK}
var sounds:Array[Array]=[]
var stage:=0
var tape:=[.0,.0]
var lift:=[.0,.0]
var depth:=[.0,.0]
var sole:=[.0,.0]
var spent:=[.0,.0]
var struck:=[false,false]
var playing:=false
var elapsed:=.0
var press_time:=.0
var recording:=false
var pointer:=.0
var preview:=.0
var armed:=false
var trial_time:=-1.
var plate_time:=.0
var trust:=.0
var tail_release:=0.
var on_plate:=false
var caught:=false
var hold_open:=false
var stamped:=.0
var printing:=.0
var piston:=.0
var tail:=.0
var saw_stamp:=false
var sight_time:=.0
var failed:=false
var notice:=""
var notice_for:=.0
var finished:=false
var trials:=0
var misses:=0
var accepted:=0


static func marker(i:int)->Vector3:return PORT[i]+Vector3.BACK*MARK
static func weight(i:int)->Vector3:return PORT[i]+Vector3.BACK*RUNNER
static func insole(i:int,p:Vector3)->bool:
	var u:=p-weight(i)
	return absf(u.x)<=.921 and absf(u.z)<=.92

static func duration(t:float)->String:return "%.2f"%t
static func stroke(now:float,seconds:float)->float:
	return smoothstep(.0,TRAVEL,now)*(1.-smoothstep(seconds,seconds+RETURN,now))

func say(s:String,t:=1.46)->void:
	notice=s
	notice_for=t

func sound(c:Cue,p:Vector3)->void:sounds.append([c,p])

func at_board(p:Vector3)->bool:
	if stage>=2:return false
	var u:Vector3=p-DESK[stage]
	return absf(u.x)<=1.069 and u.z>.478 and u.z<=2.073

func at_mark(p:Vector3)->bool:
	if stage>=2:return false
	var u:=p-marker(stage)
	return Vector2(u.x,u.z).length()<=1.177

func ready(p:Vector3,ground:bool)->bool:
	return ground and stage<2 and not recording and not playing and not held() and at_mark(p) and tape[stage]>0.

func held()->bool:return caught or hold_open or trust>0.

func begin(p:Vector3,ground:bool)->bool:
	if finished or stage>=2 or not ground or recording or playing or held():return false
	if at_board(p):
		recording=true
		tail_release=.0
		press_time=.0
		trial_time=-1.
		preview=.0
		notice_for=.0
		failed=false
		sound(Cue.PULL,DESK[stage]+Vector3.UP)
		return true
	if at_mark(p):
		if tape[stage]==0.:
			say("blank")
			return false
		playing=true
		elapsed=.0
		plate_time=.0
		armed=false
		failed=false
		notice_for=.0
		trial_time=-1.
		preview=.0
		trials+=1
		sound(Cue.START_TAPE,marker(stage))
		return true
	return false

func cancel(quiet:=false)->void:
	if not recording:return
	recording=false
	if not quiet:
		say("lost")
		sound(Cue.FAIL,DESK[stage]+Vector3.UP)
	press_time=.0

func release(p:Vector3,ground:bool)->void:
	if not recording:return
	if not ground or not at_board(p):
		cancel()
		return
	recording=false
	if press_time+MARGIN<MIN_TIME:
		say("short")
		sound(Cue.FAIL,DESK[stage]+Vector3.UP)
		return
	tape[stage]=clampf(press_time,MIN_TIME,MAX_TIME)
	trial_time=.0
	tail_release=RETURN
	accepted+=1
	say("recorded")
	sound(Cue.RECORD,DESK[stage]+Vector3.UP)

func _lever(dt:float,p:Vector3,ground:bool)->void:
	if recording:
		if not ground or not at_board(p):
			cancel()
		else:
			press_time=minf(MAX_TIME,press_time+dt)
			depth[stage]=smoothstep(.0,TRAVEL,press_time)
			# The detent releases the physical lever at the end of the tape.
			if press_time+MARGIN>=MAX_TIME:release(p,ground)
	for i in 2:
		if (playing or recording) and stage==i:continue
		if i==stage and tail_release>.0:
			tail_release=maxf(.0,tail_release-dt)
			depth[i]=stroke(tape[i]+RETURN-tail_release,tape[i])
			continue
		depth[i]=move_toward(depth[i],.0,dt/RETURN)
	if trial_time>=.0:
		var previous:=trial_time
		trial_time+=dt
		if previous<.282 and trial_time>=.282:sound(Cue.TEST,DESK[stage]+Vector3.UP)
		preview=stroke(trial_time-.282,tape[stage])
		if trial_time>=tape[stage]+.282+RETURN:trial_time=-1.
	if stage<2:
		var target:float=press_time if recording else tape[stage]
		pointer=move_toward(pointer,target,dt*8.)

func _play(dt:float,p:Vector3,ground:bool)->void:
	var i:=stage
	var foot:=ground and insole(i,p)
	if foot and not on_plate:sound(Cue.PLATE,weight(i))
	on_plate=foot
	sole[i]=move_toward(sole[i],1. if foot else .0,dt*6.94)
	plate_time=plate_time+dt if foot else .0
	trust=maxf(.0,trust-dt)
	if not playing:return
	var before:=elapsed
	elapsed+=dt
	var limit:float=tape[i]
	depth[i]=stroke(elapsed,limit)
	if before<limit and elapsed>=limit:
		sound(Cue.RELEASE,DESK[i]+Vector3.UP)
	if elapsed+MARGIN>=TRAVEL and elapsed<=limit+MARGIN and foot and plate_time+MARGIN>=SOLE:
		if not armed:
			sound(Cue.CATCH,weight(i)+Vector3.UP*.15)
			armed=true
		if i==0:trust=.99
	# A lifts only under both pressures. B is a return-weight: a short
	# tolerance around the actual release, not a single frame or QTE.
	if i==1 and not caught and armed and foot and plate_time+MARGIN>=SOLE and elapsed>=limit and before<=limit+.217:
		caught=true
		armed=false
		sound(Cue.PADLOCK,PORT[i]+Vector3.UP*1.1)
	if i==1 and not caught and not foot:armed=false
	if elapsed>=limit+RETURN:
		playing=false
		if not held():
			failed=true
			misses+=1
			say("miss")
			sound(Cue.FAIL,PORT[i]+Vector3.UP*.74)

func _door(dt:float,p:Vector3)->void:
	var i:=stage
	var delta:Vector3=p-PORT[i]
	# The optical sill includes the whole capsule plus more than a tick
	# of full-speed motion at 15 Hz. Only a genuinely lifting leaf can catch.
	hold_open=absf(delta.x)<1.554 and delta.z<1.046 and delta.z>-.996 and (hold_open or caught or trust>.0 or lift[i]>1.171)
	var target:=HIGH if held() else .0
	if i==1 and not caught and not hold_open:target=PILOT*depth[1] if playing else .0
	if target>=HIGH and not struck[i]:
		struck[i]=true
		sound(Cue.OPEN,PORT[i]+Vector3.UP*1.91)
	elif target<HIGH and struck[i]:
		struck[i]=false
		sound(Cue.RETURNING,PORT[i]+Vector3.UP*1.91)
		if not playing and not failed:
			failed=true
			misses+=1
			say("late")
	lift[i]=move_toward(lift[i],target,dt*(4.456 if target>lift[i] else 2.161))
	if delta.z<-.823 and lift[i]>1.807 and absf(delta.x)<1.579:
		spent[i]=elapsed if playing else tape[i]+RETURN
		stage+=1
		recording=false
		trial_time=-1.
		preview=.0
		armed=false
		playing=false
		elapsed=.0
		press_time=.0
		trust=.0
		caught=false
		hold_open=false
		on_plate=false
		failed=false
		notice_for=.0
		plate_time=.0
		pointer=.0

func _finish(dt:float,p:Vector3,previous:int)->void:
	# Keep completed actuators moving to their REAL release even if a
	# fast walker has already crossed, then leave the anti-return catches set.
	for i in previous:
		lift[i]=move_toward(lift[i],HIGH,dt*4.456)
		sole[i]=move_toward(sole[i],.0,6.94*dt)
		if spent[i]<tape[i]+RETURN:
			var old:float=spent[i]
			spent[i]+=dt
			depth[i]=stroke(spent[i],tape[i])
			if old<tape[i] and spent[i]>=tape[i]:sound(Cue.RELEASE,DESK[i]+Vector3.UP)
	# Printer is not part of the interlock: it tracks B's movement. It
	# cannot put an uncompleted, older or fictitious time on the record.
	if stamped<=.0 and printing<=.0:
		piston=depth[1] if stage==1 and playing else .0
		if stage==1 and caught:printing=dt
	elif printing>0.:
		printing+=dt
	if printing>.0:
		piston=1.-smoothstep(.411,.411+RETURN,printing)
		if printing>=.466 and stamped<=.0:
			stamped=tape[1]
			sound(Cue.STAMPED,STAMP)
		tail=smoothstep(.548,1.483,printing)
		if printing>2.7:printing=.0
	if stage==2 and p.z<EXIT.z and absf(p.x-EXIT.x)<1.372:finished=true

func step(dt:float,p:Vector3,ground:bool)->void:
	if finished:return
	notice_for=maxf(.0,notice_for-dt)
	var previous:=stage
	_lever(dt,p,ground)
	if stage<2:
		_play(dt,p,ground)
		_door(dt,p)
	_finish(dt,p,previous)

func witness(dt:float,visible:bool)->void:
	if saw_stamp:return
	if stamped>.0 and visible:sight_time+=dt
	else:sight_time=.0
	if sight_time>.235:saw_stamp=true
