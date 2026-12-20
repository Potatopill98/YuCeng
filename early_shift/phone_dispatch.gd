extends RefCounted
## Chapter 6 authoring candidate. Host-only actions, physics and lease identity.
## Rendering may read pack(), never feed positions into this object.
enum { BOARD, RIDING, SWITCH, CALL, APPROACH, WARNING, SWEEP, CLEAR, PASS, FIRST_DONE, BROKEN, REPAIRED, RETURNING, RETURN_READY, RIDING_HOME, SIGNING, SIGNED }
enum { BOARD_LIFT=21, LIGHT_SWITCH=22, SAY_STOP=23, SAY_GO=24, CHECKPOINT=25, PLUG=26, OLD_PORT=27, SIGN=29 }
const CUE_NONE=0
const CUE_GO=1
const CUE_STOP=2
const CUE_CLEAR=3
const CUE_LINK=4
const CUE_MIMIC=5
const CUE_HOME=6
const VERSION=107
const SIZE=11
const CAB=Vector3(3.85,1.18,7.31)
const SWITCH_AT=Vector3(-1.58,1.04,-11.55)
const DESK_STOP=Vector3(-1.29,1.12,.52)
const DESK_GO=Vector3(1.29,1.12,.52)
const FIELD_START=Vector3(0.,0.,-12.70)
const FIELD_WAIT=Vector3(0.,0.,-10.40)
const FIELD_MARK=Vector3(.78,.8,-8.05)
const MARK_FEET=Vector3(0.,0.,-8.05)
const FRONT_LANDING=Vector3(3.85,0.,6.26)
const WIRE_AT=Vector3(4.52,1.11,.87)
const CLOCK_AT=Vector3(5.68,1.11,.87)
const PRINTER=Vector3(-.41,1.17,6.03)
const CAB_WAIT_Z=-12.03
const LINE_GAP_SECONDS=1.30
const EXTERIOR_RECOVERY=Vector3(0.,0.,3.76)
const NO_ROOM=-2
const VIRTUAL=-1
const INSIDE_Z=-.64
const RIDING_SECONDS=1.22
const WARN_SECONDS=2.25
const SWEEP_SECONDS=.94
const SAFE_CROSSING_Z=-10.11
const NPC_LIGHT_START=Vector3(-1.17,0.,-11.62)
const NPC_STEP=1.78

var phase=BOARD
var occupant=-1 # replicated seat only, never peer id
var stamp=0.
var blackout=false
var cue=CUE_NONE
var cue_at=-1.
var npc=FIELD_START
var completed=0 # stable committed traversal; seating does not grant it
var repaired=false # only one repair; survives a participant leaving in this round
var signed=false
var active_warning=false
var retries=0
var _peer=0 # host-only
var _body=0 # host-only; seat reuse never transfers the lease
var _virtual=false # chosen only in actual offline solo
var _stop_called=false

static func valid(row):
	if not row is Array or row.size()!=SIZE: return false
	for n in row:
		if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(n): return false
	if row[0]!=VERSION: return false
	for i in [1,2,4,5,9,10]:
		if floorf(row[i])!=row[i]: return false
	if row[1]<BOARD or row[1]>SIGNED or row[2]<NO_ROOM or row[2]>3: return false
	if row[3]<0. or row[3]>864000. or row[6]<-1. or row[6]>864000.: return false
	if row[4] not in [0,1] or row[5]<CUE_NONE or row[5]>CUE_HOME: return false
	if absf(row[7])>2.2 or row[8]<-13.25 or row[8]>-7.7: return false
	if row[9] not in [0,1,3,7] or row[10]<0 or row[10]>65535: return false
	if (row[1]==BOARD)!=(row[2]==NO_ROOM): return false
	if row[1]>=FIRST_DONE and not (int(row[9])&1): return false
	if row[1]>=REPAIRED and not (int(row[9])&2): return false
	if row[1]==BROKEN and row[9]!=1: return false
	if (row[1]==SIGNED)!=bool(int(row[9])&4): return false
	if bool(int(row[9])&1) and row[4]!=1: return false
	return true

func pack():
	var seat=NO_ROOM if phase==BOARD else (VIRTUAL if _virtual else occupant)
	var seals=completed|(2 if repaired else 0)|(4 if signed else 0)
	return [VERSION,phase,seat,stamp,int(blackout),cue,cue_at,npc.x,npc.z,seals,retries]

func unpack(row):
	if not valid(row): return false
	phase=int(row[1])
	occupant=int(row[2])
	_virtual=occupant==VIRTUAL
	stamp=float(row[3])
	blackout=bool(int(row[4]))
	cue=int(row[5])
	cue_at=float(row[6])
	npc=Vector3(row[7],0.,row[8])
	completed=int(row[9])&1
	repaired=bool(int(row[9])&2)
	signed=bool(int(row[9])&4)
	retries=int(row[10])
	return true

func point(obj):
	match obj:
		BOARD_LIFT: return CAB
		LIGHT_SWITCH: return SWITCH_AT
		SAY_STOP: return DESK_STOP
		SAY_GO: return DESK_GO
		CHECKPOINT: return FIELD_MARK
		PLUG: return WIRE_AT
		OLD_PORT: return CLOCK_AT
		SIGN: return PRINTER
	return Vector3.INF

func close(p,obj):
	var at=point(obj)
	if not at.is_finite(): return false
	var d=p-at
	if obj in [SAY_STOP,SAY_GO]: return absf(d.x)<1.27 and d.z>.40 and d.z<2.48
	if obj in [PLUG,OLD_PORT]: return absf(d.x)<.51 and d.z>.22 and d.z<1.85
	if obj==BOARD_LIFT: return absf(d.x)<.96 and d.z<-.23 and d.z>-1.80
	if obj==SIGN: return absf(d.x)<2.0 and d.z<-.30 and d.z>-2.42
	return Vector2(d.x,d.z).length()<1.55 and p.z<INSIDE_Z

func _ground(a):
	return not a.down and not a.air and a.alt<.23

func _valid_owner(r):
	return _virtual or (_peer!=0 and r.peers.has(_peer) and r.bodies.has(_peer) and r.peers[_peer].slot==occupant and is_instance_id_valid(_body) and r.bodies[_peer].get_instance_id()==_body)

func _lease_owner(r,id):
	return not _virtual and id==_peer and _valid_owner(r)

func _physical_place(r,id,at):
	# Elevator landing or a shown retry boundary only, never follow a remote
	# phone order by setting the inside player's transform.
	var a=r.peers[id]
	var body=r.bodies[id]
	a.p=at
	body.reset(a,body.last_press)
	a.stamina=1.
	a.fast=false

func _phase(r,next):
	phase=next
	stamp=r.time_passed
	r.sync_progress()
	r.snapshot()

func _signal(r,value,text,where):
	cue=value
	cue_at=r.time_passed
	r.notify(text,"phone",where)

func _note(r,text,where):
	r.notify(text,"punch",where)

func _black_out(r):
	blackout=true
	_phase(r,CALL)
	_note(r,"窗后已经熄灯。总台接电话，发「走」。",SWITCH_AT)

func _vacate(r):
	_peer=0
	_body=0
	_virtual=false
	occupant=-1
	blackout=completed!=0
	npc=MARK_FEET if completed else FIELD_START
	cue=CUE_NONE
	cue_at=-1.
	active_warning=false
	_stop_called=false
	_phase(r,BOARD)
	_note(r,"轿厢空了。保留已确认的记录，可换一人进。",CAB)

func action(r,id,obj):
	if not r.host or r.outcome!=r.PLAY or not r.peers.has(id) or not r.bodies.has(id): return false
	var a=r.peers[id]
	if not _ground(a) or not close(a.p,obj): return false
	if obj==BOARD_LIFT:
		if phase!=BOARD:
			_note(r,"电梯只接一个人。请留在总台。",CAB)
			return false
		var offline=not r.online and r.internet==null and r.peers.size()==1 and r.me==id
		if not offline and (not r.online or r.peers.size()<2):
			_note(r,"需留一人在总台接电话。",CAB)
			return false
		_virtual=offline
		if offline:
			npc=MARK_FEET if completed else FIELD_START
		else:
			_peer=id
			_body=r.bodies[id].get_instance_id()
			occupant=a.slot
		_phase(r,RIDING)
		_note(r,"一人进梯。其他人留守总台。",CAB)
		return true
	if obj==LIGHT_SWITCH:
		if phase!=SWITCH or not _lease_owner(r,id): return false
		_black_out(r)
		return true
	if obj in [SAY_STOP,SAY_GO]:
		if phase==BOARD or _lease_owner(r,id): return false
		if obj==SAY_STOP:
			if phase!=WARNING or _stop_called: return false
			_stop_called=true
			_signal(r,CUE_STOP,"电话：停，别越白线。",DESK_STOP)
			r.sync_progress()
			return true
		if phase==CALL:
			_signal(r,CUE_GO,"电话：走，到第一条白线前。",DESK_GO)
			_phase(r,APPROACH)
			return true
		if phase==CLEAR:
			_signal(r,CUE_GO,"电话：走，灯已经扫过。",DESK_GO)
			_phase(r,PASS)
			return true
		if phase==BROKEN:
			_note(r,"没接通。回声不是答复，接右柜上同标「窗后」的插头。",WIRE_AT)
			return false
		if phase==REPAIRED:
			_signal(r,CUE_MIMIC,"电话里先答了一声「到了」。窗后人还没到梯口。",DESK_GO)
			_phase(r,RETURNING)
			return true
		if phase==RETURN_READY:
			_signal(r,CUE_HOME,"窗后人到了。给原电梯放行。",DESK_GO)
			_phase(r,RIDING_HOME)
			return true
		if phase in [WARNING,SWEEP]:
			_note(r,"还没扫过。等总台的放行灯。",DESK_GO)
		return false
	if obj in [PLUG,OLD_PORT]:
		if phase!=BROKEN or _lease_owner(r,id): return false
		if obj==OLD_PORT:
			_note(r,"这是报时口。找同标「窗后」的插孔。",CLOCK_AT)
			return false
		repaired=true
		_signal(r,CUE_LINK,"接回了「窗后」。回右手电话。",WIRE_AT)
		_phase(r,REPAIRED)
		return true
	if obj==SIGN:
		if phase!=SIGNING: return false
		for p in r.peers.values():
			if not _ground(p) or p.p.z<1.9 or p.p.z>7.79 or absf(p.p.x)>4.45:
				_note(r,"等全员回到窗外打印机前。",PRINTER)
				return false
		signed=true
		r.outcome=r.WON
		_phase(r,SIGNED)
		r.notify("本班已签退。另一个名字早到了一分钟。","print",PRINTER)
		return true
	if obj==CHECKPOINT:
		if phase!=PASS or not _lease_owner(r,id): return false
		complete_first(r)
		return true
	return false

func complete_first(r):
	if completed: return
	completed=1
	_phase(r,FIRST_DONE)
	_note(r,"第一道白线已确认。",FIELD_MARK)

func simulate(r,dt):
	if not r.host or r.outcome!=r.PLAY: return
	# Even if a side wall is changed later, no second person gets field access.
	for id in r.peers:
		var a=r.peers[id]
		if a.p.z<INSIDE_Z and not _lease_owner(r,id):
			_physical_place(r,id,EXTERIOR_RECOVERY)
			r.snapshot()
	if phase in [BOARD,SIGNING,SIGNED]: return
	if not _valid_owner(r):
		_vacate(r)
		return
	var age=r.time_passed-stamp
	match phase:
		RIDING:
			if age<RIDING_SECONDS: return
			if not _virtual: _physical_place(r,_peer,MARK_FEET if completed else FIELD_START)
			if completed:
				_phase(r,REPAIRED if repaired else BROKEN)
				_note(r,"回到已确认的白线。灯不用重关。",FIELD_MARK)
			else:
				_phase(r,SWITCH)
		SWITCH:
			if not _virtual: return
			npc=npc.move_toward(NPC_LIGHT_START,dt*NPC_STEP)
			if npc.distance_squared_to(NPC_LIGHT_START)<.003: _black_out(r)
		APPROACH:
			if _virtual: npc=npc.move_toward(FIELD_WAIT,dt*NPC_STEP)
			var at=npc if _virtual else r.peers[_peer].p
			if at.z<FIELD_WAIT.z-.09: return
			_stop_called=false
			active_warning=true
			_phase(r,WARNING)
			_note(r,"白线右前方的巡灯转过来了。",FIELD_WAIT)
		WARNING:
			if _virtual and not _stop_called and age>=1.25:
				npc=npc.move_toward(Vector3(0.,0.,-8.7),dt*.48)
			if age>=WARN_SECONDS: _phase(r,SWEEP)
		SWEEP:
			var at=npc if _virtual else r.peers[_peer].p
			if at.z>SAFE_CROSSING_Z:
				active_warning=false
				retries=mini(65535,retries+1)
				if _virtual: npc=FIELD_START
				else: _physical_place(r,_peer,FIELD_START)
				cue=CUE_NONE
				cue_at=-1.
				_phase(r,CALL)
				_note(r,"巡灯扫到了窗后人。刚才关灯有效，从第一道白线前再走。",FIELD_WAIT)
			elif age>=SWEEP_SECONDS:
				active_warning=false
				_signal(r,CUE_CLEAR,"电话：巡灯已过，可以放行。",DESK_GO)
				_phase(r,CLEAR)
		PASS:
			if not _virtual: return
			npc=npc.move_toward(MARK_FEET,dt*NPC_STEP)
			if npc.distance_squared_to(MARK_FEET)<.005: complete_first(r)
		FIRST_DONE:
			if age>=LINE_GAP_SECONDS:
				cue=CUE_NONE
				cue_at=-1.
				_phase(r,BROKEN)
				r.notify("电话的「窗后」线掉了。按同名插孔接回。","relay",WIRE_AT)
		RETURNING:
			if _virtual: npc=npc.move_toward(FIELD_START,dt*NPC_STEP)
			var pos=npc if _virtual else r.peers[_peer].p
			if pos.z<=CAB_WAIT_Z and absf(pos.x)<1.02:
				_phase(r,RETURN_READY)
				_note(r,"看到了：窗后人已到梯口。总台放行。",Vector3(0.,1.2,-12.2))
		RIDING_HOME:
			if age<RIDING_SECONDS: return
			if not _virtual: _physical_place(r,_peer,FRONT_LANDING)
			_phase(r,SIGNING)
			_note(r,"回到窗外了。到打印机按 E 签退。",PRINTER)

func task_for(seat):
	if phase==BOARD: return "续班：派一人进单席电梯。" if completed else "让外勤去关灯。"
	if phase in [SIGNING,SIGNED]: return "到窗外打印机签退。" if phase==SIGNING else "已签退。"
	var field=not _virtual and seat==occupant
	match phase:
		RIDING: return "电梯正在交接。"
		SWITCH: return "走出电梯，按 E 熄掉墙灯。" if field else "窗后正在关灯。留在总台接电话。"
		CALL: return "等总台说「走」。" if field else "右手电话：按 E 发「走」。"
		APPROACH: return "走到第一条白线前。" if field else "看窗后的人。留意巡灯。"
		WARNING,SWEEP: return "巡灯在转。先别过白线。" if field else "左手电话：「停」。等巡灯扫过。"
		CLEAR: return "灯过去了。等总台放行。" if field else "右手电话：放行。"
		PASS: return "到白线后的记录牌按 E。" if field else "等窗后人确认记录。"
		FIRST_DONE: return "第一道白线已确认。"
		BROKEN: return "电话没响，留在已确认的白线后。" if field else "右柜：接回标着「窗后」的线。"
		REPAIRED: return "电话修好了。听总台叫你回梯。" if field else "用右电话叫外勤回电梯。"
		RETURNING: return "回到来时的电梯门前。" if field else "确认窗后人真的走到梯口。"
		RETURN_READY: return "到了。等外侧放行。" if field else "窗后人到了。右电话放行电梯。"
		RIDING_HOME: return "电梯在回外厅。"
	return ""
