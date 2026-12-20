extends RefCounted
## Airwell-only host state. Authoritative positions/floor samples come from the
## current room body; callers never pass a remote client's position as a fact.
## Sender IDs and envelope retransmission are owned by the existing Round.
enum Casualty { ON_DUTY, ADRIFT, THROWN, TETHERED, WINCHING, ON_BANK }
enum Reply { OK, INVALID, WRONG_SEAT, STALE, FLOODED, REACH, BUSY, BLOCKED, NEED_ROPE, NEED_BANK }
enum Aid { THROW, HELP, RELEASE }
const UNITS := 4
const WATER_Y := -.88
const DRIFT_SPEED := .13
const THROW_SECONDS := .35
const RESUME_WINDOW := .55
const OUTAGE_SLACK := 4.75
const STEP_MAX := 1.0/30.0
const REEL_FLAT := 2.75
const REEL_UP := 2.08
const ROPE_MAX := 10
const HELP_RADIUS := 1.76
var anchors:Array[Dictionary]=[]
var seats:Array[Dictionary]=[]
var epoch:=0
var running:=false
var now:=0.0
var revision:=0
var rope_revision:=0
var stale_events:=0
var throw_events:=0
var draw_events:=0
var revive_events:=0
var failed_rope_events:=0

func _new_seat() -> Dictionary:
	return {present=false, connected=false, phase=Casualty.ON_DUTY, at=Vector3.ZERO,
		body=Vector3.ZERO, yaw=0.0, dry=false, held=false, tick=-5.0, seq=-1,
		rope=-1, generation=0, revive_at=-5.0, last_use=-5.0}

func configure(pins:Array[Dictionary], active_seats:Array[int], id:int) -> bool:
	if id<=0 or active_seats.is_empty() or active_seats.size()>UNITS or pins.is_empty() or pins.size()>ROPE_MAX:
		return false
	var loaded:Array[Dictionary]=[]
	for p in pins:
		for shape in ["stand","boom","water","bank"]:
			if not (p.get(shape) is Vector3 and p[shape].is_finite()):
				return false
		var range_m:float=float(p.get("range",0.0))
		if range_m<3.0 or range_m>16.0 or not (p.get("basin") is int):
			return false
		if absf(p.water.y-WATER_Y)>.18 or p.bank.y<.0 or p.boom.y<p.bank.y:
			return false
		loaded.append({stand=p.stand,boom=p.boom,water=p.water,bank=p.bank,range=range_m,basin=p.basin,
			operator=-1,target=-1,step=0,accepted=-5.0,slack_at=-5.0,generation=-1})
	var unique:=0
	for seat in active_seats:
		if seat<0 or seat>=UNITS or (unique&(1<<seat))!=0: return false
		unique|=1<<seat
	anchors=loaded
	seats.clear()
	for i in UNITS:
		var row:=_new_seat()
		row.present=bool(unique&(1<<i))
		row.connected=row.present
		seats.append(row)
	epoch=id
	now=0.0
	revision=0
	running=true
	return true

func seated(i:int) -> bool:
	return i>=0 and i<seats.size() and bool(seats[i].present)

func live(i:int) -> bool:
	return seated(i) and bool(seats[i].connected) and int(seats[i].phase)==Casualty.ON_DUTY

func host_register_empty(i:int) -> bool:
	if not running or i<0 or i>=seats.size() or seated(i):
		return false
	var next:=_new_seat()
	next.present=true
	next.connected=true
	next.generation=int(seats[i].generation)+1
	seats[i]=next
	revision+=1
	return true

func host_sample(i:int, world_pos:Vector3,yaw:float,on_safe_ground:bool,pull_now:bool) -> void:
	if not running or not seated(i) or not world_pos.is_finite() or not is_finite(yaw):
		return
	var row:=seats[i]
	row.at=world_pos
	row.yaw=wrapf(yaw,-PI,PI)
	row.dry=on_safe_ground
	row.held=pull_now
	row.tick=now

func connected(i:int,on:bool,retain_seat:=true) -> void:
	if not seated(i): return
	var row:=seats[i]
	row.connected=on
	if not on:
		row.held=false
		row.tick=-5.0
		for a in anchors.size():
			if anchors[a].operator==i:
				var target:int=anchors[a].target
				var tied:bool=seated(target) and int(seats[target].phase)>=Casualty.TETHERED
				if retain_seat and tied:
					anchors[a].slack_at=now
				else:
					_clear(a)
		if not retain_seat:
			var old:int=row.rope
			if old>=0: _clear(old)
			row.present=false
			row.phase=Casualty.ON_DUTY
			row.body=Vector3.ZERO
			row.generation+=1
	revision+=1

func drown(i:int,from_basin:int,wet_foot:Vector3,water_contains:Callable) -> bool:
	if not running or not live(i) or not wet_foot.is_finite() or wet_foot.y>WATER_Y-.09:
		return false
	var surface:=Vector3(wet_foot.x,WATER_Y+.025,wet_foot.z)
	if not bool(water_contains.call(from_basin,surface)):
		return false
	var row:=seats[i]
	row.phase=Casualty.ADRIFT
	row.body=surface
	row.basin=from_basin
	row.generation+=1
	row.held=false
	row.rope=-1
	for a in anchors.size():
		if anchors[a].operator==i: _clear(a)
	revision+=1
	return true

func _fresh_request(i:int,number:int,token:int) -> bool:
	if not running or not live(i) or token!=epoch or number<0 or number>65535:
		return false
	if number==seats[i].seq:
		stale_events+=1
		return false
	if seats[i].seq>=0:
		var shift:int=(number-int(seats[i].seq))&65535
		if shift>32767:
			stale_events+=1
			return false
	if now-float(seats[i].last_use)<.10: return false
	seats[i].last_use=now
	seats[i].seq=number
	return true

func _near_help(id:int,a:Dictionary) -> bool:
	if not live(id): return false
	var h:=seats[id]
	return h.dry and now-float(h.tick)<=.40 and at_winch(h.at,float(h.yaw),a)

# Pure geometry: the same checks are safe to use on the existing client
# snapshot. The host alone decides floor, freshness, ownership and state.
static func at_winch(at:Vector3,yaw:float,pin:Dictionary) -> bool:
	var stand:Vector3=pin.stand
	if absf(at.y-stand.y)>.24 or at.distance_to(stand)>.94:return false
	var target:Vector3=pin.boom
	var forward:=Vector3.FORWARD.rotated(Vector3.UP,yaw)
	var horizontal:=Vector3(target.x-at.x,0,target.z-at.z)
	return horizontal.length_squared()<.25 or forward.dot(horizontal.normalized())>.15

static func rope_clear(a:Dictionary,target:Vector3,ray:Callable) -> bool:
	return a.boom.distance_to(target)<=float(a.range) and bool(ray.call(a.boom,target+Vector3.UP*.14))

static func at_casualty(at:Vector3,yaw:float,bank:Vector3) -> bool:
	if absf(at.y-bank.y)>.52 or at.distance_to(bank)>HELP_RADIUS:return false
	var forward:=Vector3.FORWARD.rotated(Vector3.UP,yaw)
	var planar:=Vector3(bank.x-at.x,0,bank.z-at.z)
	return planar.length()<=.57 or forward.dot(planar.normalized())>=.28

static func help_clear(at:Vector3,bank:Vector3,ray:Callable) -> bool:
	return bool(ray.call(at+Vector3.UP*1.07,bank+Vector3.UP*.26))

func action(sender:int,which:int,anchor_index:int,target:int,sequence:int,token:int,has_ray:Callable) -> Reply:
	if not seated(sender) or not live(sender): return Reply.WRONG_SEAT
	if not _fresh_request(sender,sequence,token): return Reply.STALE
	if not seated(target) or target==sender or anchor_index<0 or anchor_index>=anchors.size(): return Reply.INVALID
	var pin:=anchors[anchor_index]
	var victim:=seats[target]
	if which==Aid.THROW:
		if not _near_help(sender,pin): return Reply.FLOODED
		if victim.phase!=Casualty.ADRIFT or pin.target>=0 or victim.rope>=0: return Reply.BUSY
		if victim.get("basin",-1)!=pin.basin or pin.boom.distance_to(victim.body)>float(pin.range):
			return Reply.REACH
		if not rope_clear(pin,victim.body,has_ray): return Reply.BLOCKED
		for existing in anchors:
			if existing.operator==sender: return Reply.BUSY
		pin.operator=sender
		pin.target=target
		pin.accepted=now
		pin.generation=victim.generation
		pin.slack_at=-5.0
		pin.step=0
		victim.rope=anchor_index
		victim.phase=Casualty.THROWN
		throw_events+=1
		revision+=1
		return Reply.OK
	if which==Aid.RELEASE:
		if pin.operator!=sender or pin.target!=target: return Reply.NEED_ROPE
		_clear(anchor_index)
		return Reply.OK
	if which==Aid.HELP:
		if victim.phase!=Casualty.ON_BANK or victim.rope!=anchor_index or pin.target!=target:
			return Reply.NEED_BANK
		var helper:=seats[sender]
		var at:Vector3=helper.at
		var bank:Vector3=victim.body
		if not helper.dry or now-float(helper.tick)>.40 or not at_casualty(at,float(helper.yaw),bank):
			return Reply.REACH
		if not help_clear(at,bank,has_ray):
			return Reply.BLOCKED
		victim.phase=Casualty.ON_DUTY
		victim.at=bank
		victim.revive_at=now
		victim.held=false
		_clear(anchor_index)
		revive_events+=1
		revision+=1
		return Reply.OK
	return Reply.INVALID

func _clear(i:int) -> void:
	var a:=anchors[i]
	var target:int=a.target
	if seated(target):
		var row:=seats[target]
		if row.rope==i:
			row.rope=-1
			if row.phase!=Casualty.ON_DUTY and row.phase!=Casualty.ON_BANK:
				# Never lose the casualty at a halfway-hoisted height when a rope slips.
				row.body=Vector3(row.body.x,WATER_Y+.025,row.body.z)
				row.phase=Casualty.ADRIFT
			# Once banked, allow another actual helper to use this unchanged physical bank.
			elif row.phase==Casualty.ON_BANK:
				a.operator=-1
				a.slack_at=-5.0
				row.rope=i
				revision+=1
				return
	a.operator=-1
	a.target=-1
	a.step=0
	a.accepted=-5.0
	a.slack_at=-5.0
	a.generation=-1
	revision+=1

func _drop(i:int) -> void:
	failed_rope_events+=1
	_clear(i)

func host_tick(dt:float, has_ray:Callable, water_contains:Callable, physical_drag:Callable) -> void:
	if not running or not is_finite(dt) or dt<=0.0: return
	var elapsed:=minf(dt,STEP_MAX)
	now+=elapsed
	for i in seats.size():
		var row:=seats[i]
		if not row.present or row.phase!=Casualty.ADRIFT: continue
		var at:Vector3=row.body
		var slide:=Vector3(sin(now*.72+i),.0,signf(cos(now*.39+i)))*DRIFT_SPEED*elapsed
		var target:=at+slide
		if bool(water_contains.call(int(row.get("basin",-1)),target)):
			row.body=physical_drag.call(i,at,target,false)
	for i in anchors.size():
		var pin:=anchors[i]
		var id:int=pin.target
		if not seated(id): continue
		var row:=seats[id]
		if row.phase==Casualty.ON_BANK: continue
		if row.generation!=pin.generation or row.rope!=i:
			_drop(i)
			continue
		var helper:int=pin.operator
		if not _near_help(helper,pin):
			if pin.slack_at<.0: pin.slack_at=now
			if row.phase==Casualty.THROWN or now-float(pin.slack_at)>OUTAGE_SLACK:
				_drop(i)
			continue
		pin.slack_at=-5.0
		if row.phase==Casualty.THROWN:
			if now-float(pin.accepted)<THROW_SECONDS: continue
			if not rope_clear(pin,row.body,has_ray):
				_drop(i)
				continue
			row.phase=Casualty.TETHERED
			revision+=1
		if not seats[helper].held or now-float(seats[helper].tick)>RESUME_WINDOW:
			continue
		row.phase=Casualty.WINCHING
		var end:Vector3=pin.water
		if pin.step==1: end=Vector3(pin.water.x,pin.bank.y+.19,pin.water.z)
		elif pin.step==2: end=pin.bank
		var pos:Vector3=row.body
		var proposed:=pos.move_toward(end,elapsed*(REEL_FLAT if pin.step==0 else REEL_UP))
		var moved:Vector3=physical_drag.call(id,pos,proposed,int(pin.step)>0)
		if moved.is_finite() and moved.distance_to(pos)<=.18:
			row.body=moved
		if (row.body as Vector3).distance_to(end)<.055:
			pin.step+=1
			revision+=1
			if pin.step>=3:
				row.phase=Casualty.ON_BANK
				row.body=end
				pin.operator=-1
				draw_events+=1
				rope_revision+=1

func all_down() -> bool:
	var count:=0
	for row in seats:
		if not row.present or not row.connected: continue
		count+=1
		if row.phase==Casualty.ON_DUTY: return false
	# A room that loses a connection is still an online room, not solo.
	return count>=1

func public_row() -> Array:
	# Numeric only; same seat/anchor IDs as the present room roster.
	var out:=[epoch,revision,rope_revision]
	for i in UNITS:
		var row:=seats[i]
		var at:Vector3=row.body
		out.append([row.present,row.connected,row.phase,row.rope,row.generation,roundi(at.x*100.),roundi(at.y*100.),roundi(at.z*100.)])
	for a in anchors:
		out.append([a.operator,a.target,a.step])
	return out

