extends RefCounted

# Station 05. A second, fictional shift exists exclusively behind the glass.
# No simulated operator is ever inserted into the host's peer/slot dictionaries.
enum { CHECKIN, ECHO, READY, MASKED, CROSS, HOLD, LOST_SIGNAL, EVAC, WAITING, SIGNED }
enum { CHECK, WEST, EAST, RING, EXIT }
const STARTS=[Vector3(0,0,3.76),Vector3(-1.32,0,3.76),Vector3(1.32,0,3.76),Vector3(0,0,4.84)]
const POINTS=[Vector3(-4.8,1.35,.52),Vector3(-1.29,1.12,.52),Vector3(1.29,1.12,.52),Vector3(4.8,1.12,.52),Vector3(0,1.25,6.1)]
const NAMES=["A  西档案室","B  东文印室","C  北会议室"]
const LINES=[["312","321"],["046","047"],["357","375"]]
const SIGNS=["○","△"]
const LURE=1.2
const ECHO_TIME=3.
# Keep 11 numbers on the wire: the original progress slot stores 0...3.5
# "tape lengths", not wall time. Neither server nor client sends a frame log.
const ESCORT=[5.4,9.,12.]
const CLEAR_FOR=[19.,22.,27.]
const COVERS=[[],[Vector2(.30,.68)],[Vector2(.105,.415),Vector2(.550,.89)]]
const SCANS=[[],[Vector2(8.50,10.90)],[Vector2(10.10,11.65),Vector2(16.35,18.05)]]
const BEATS=[[.18,1.28],[.18,1.02,2.36],[.18,1.48,2.24]]
const PROOF=[1.55,2.63,2.51]
const INK=preload("res://early_shift/strip_case.gd")
const Annex=preload("res://office/annex.gd")
const SIZE=11
# Default single-player and eligible LAN rooms use the telephone redesign.
# Round binds the unchanged public rooms to legacy before sending any row.
const Phone=preload("res://early_shift/phone_dispatch.gd")
static func uses_phone_rules() -> bool:
	return not OS.get_cmdline_user_args().has("--early-legacy-v0")
var phone:RefCounted=Phone.new() if uses_phone_rules() else null
# Client-only binding. This object is not used for a different floor/run.
# A real old host remains fully legacy; never reinterpret a mid-floor row.
var host_schema=-1

func use_legacy_public_rules():
	phone=null
	host_schema=0
# Paths enter from the west and leave on the east. Each digit stores
# clockwise quarter-turns from a connected layout.
const PATHS=[[0,1,4,7,8],[6,3,0,1,4,7,8,5,2],[0,1,2,5,4,3,6,7,8]]
const EDGES=[-3,1,3,-1]
var turns=randi_range(1,262143)
var wired=1 # The first line is intact. Teach the two feeds before the repair.
var inspected=-30. # host time of last lead rotation, for a short shared tap lock

func ports(z,i):
	var order=PATHS[z]
	var j=order.find(i)
	var shape=0
	if j<0: shape=3 if i%2 else 5
	else:
		var a=order[j-1]-i if j>0 else -1
		var d=order[j+1]-i if j+1<order.size() else 1
		shape=(1<<EDGES.find(a))|(1<<EDGES.find(d))
	var k=(turns>>(2*i))&3
	return ((shape<<k)|(shape>>(4-k)))&15

func live():
	if zone>=3: return 511
	var start=PATHS[zone][0]
	if not (ports(zone,start)&8): return 0
	var open=[start]
	var power=1<<start
	while open.size()>0:
		var i=open.pop_back()
		for d in 4:
			if not (ports(zone,i)&(1<<d)): continue
			var n=i+EDGES[d]
			if n<0 or n>=9 or absi(n%3-i%3)>1 or power&(1<<n): continue
			if ports(zone,n)&(1<<((d+2)%4)):
				power|=1<<n
				open.append(n)
	return power

func connected():
	if zone>=3: return false
	var last=PATHS[zone][-1]
	return (live()&(1<<last))!=0 and (ports(zone,last)&2)!=0

func rotate_cell(r,obj):
	if r.time_passed-inspected<.026: return
	inspected=r.time_passed
	var i=(obj-6)%9
	var angle=(turns>>(2*i))&3
	turns^=(angle^((angle+1)&3))<<(2*i)
	if connected():
		wired=zone+1
		r.notify("交换机已通。回总台右端，拨空台试铃。","chime")
	else: r.notify("","punch",Annex.point(2,obj))
	r.sync_progress()

# The annex polls patrol() for its warning bulbs. The signal belongs to
# the recorder now, never to the player's walking or the school mechanic.
func patrol(t):
	if phase not in [READY,CROSS,HOLD] or left(t)<=0.: return 0
	var step=scan_eta(t)
	return 2 if step==0. else 1 if step<2.5 else 0

var phase=CHECKIN
var zone=0
var route=randi_range(1,6) # Stable during retries. Both symbols appear in a run.
var stamp=0.
var ring_at=-60.
var walked=0.
var mistakes=0
var taken=-1

func pack():
	if phone: return phone.pack()
	return [phase,zone,route,stamp,ring_at,walked,mistakes,taken,turns,wired,inspected]

static func valid(data):
	if data is Array and data.size()==SIZE and data[0]==Phone.VERSION:
		return uses_phone_rules() and Phone.valid(data)
	if not data is Array or data.size()!=SIZE: return false
	for v in data:
		if typeof(v) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(v): return false
	for i in [0,1,2,6,7,8,9]:
		if data[i]!=floorf(data[i]): return false
	if data[8]<0 or data[8]>262143 or data[9]<0 or data[9]>3 or data[10]<-30.: return false
	if data[0]<CHECKIN or data[0]>SIGNED or data[1]<0 or data[1]>3: return false
	if (data[0]>=EVAC)!=(data[1]==3): return false
	if data[2]<1 or data[2]>6 or data[3]<0. or data[4]<-60.: return false
	if data[5]<0. or data[5]>3.51 or data[6]<0 or data[6]>9999: return false
	if data[7]<-1 or data[7]>3: return false
	return true

func unpack(data):
	if not valid(data): return
	var incoming=1 if data[0]==Phone.VERSION else 0
	if host_schema!=-1 and host_schema!=incoming: return
	if host_schema==-1:
		host_schema=incoming
		if incoming==0: phone=null
	if phone:
		phone.unpack(data)
		return
	phase=int(data[0])
	zone=int(data[1])
	route=int(data[2])
	stamp=float(data[3])
	ring_at=float(data[4])
	walked=minf(3.5,float(data[5]))
	mistakes=int(data[6])
	taken=int(data[7])
	turns=int(data[8])
	wired=int(data[9])
	inspected=data[10]

func trapped(_a,_t):
	# The substitute only steals a person from the CRT, not a player's controls.
	return false

func correct():
	return WEST+((route>>mini(zone,2))&1)

func line(obj):
	var j=clampi(obj-WEST,0,1)
	return SIGNS[j]+" "+LINES[mini(zone,2)][j]

func echo_line():
	# A voice on the wire is not a trace on the field recorder.
	return line(correct() if zone==1 else WEST+EAST-correct())

func near(p,obj):
	if phone: return phone.close(p,obj)
	if obj>=6:
		return phase==READY and wired==zone and obj>=6+9*zone and obj<15+9*zone and Annex.close(p,2,obj)
	if obj<0 or obj>=POINTS.size(): return false
	var d=p-POINTS[obj]
	if obj==EXIT:
		return phase==WAITING and absf(d.x)<2.28 and d.z<-.14 and d.z> -2.74
	if d.z<.1 or d.z>2.35 or absf(d.x)>1.64: return false
	match obj:
		CHECK: return phase in [CHECKIN,MASKED]
		WEST,EAST: return phase==READY or (phase in [CROSS,HOLD] and obj==correct())
		RING: return phase in [READY,HOLD]
	return false

func focus(p,camera):
	if phone:
		var candidate=-1
		var align=.35
		for id in [Phone.BOARD_LIFT,Phone.LIGHT_SWITCH,Phone.SAY_STOP,Phone.SAY_GO,Phone.CHECKPOINT,Phone.PLUG,Phone.OLD_PORT,Phone.SIGN]:
			if prompt(id).is_empty() or not phone.close(p,id): continue
			var at=-camera.global_basis.z.dot((phone.point(id)-camera.position).normalized())
			if at>align:
				align=at
				candidate=id
		return candidate
	var chosen=-1
	var score=.36
	for obj in POINTS.size():
		if not near(p,obj): continue
		var dot_at=-camera.global_basis.z.dot((POINTS[obj]-camera.position).normalized())
		if dot_at>score:
			score=dot_at
			chosen=obj
	return chosen

func left(t):
	return ring_at+CLEAR_FOR[mini(zone,2)]-t

# Glass-side signal (line 0) and two extensions share the same host clock.
# The counterfeit first shadows n beats, then plays its remaining tape 3 s late.
func mark(obj,j):
	var sector=mini(2,zone)
	var live_time=BEATS[sector][j]
	if obj==0 or obj==correct() or j<sector: return live_time
	return live_time+ECHO_TIME

func pulse(obj,t):
	if zone>=3 or ring_at<0.: return 0.
	var time=t-ring_at
	for j in BEATS[zone].size():
		var age=time-mark(obj,j)
		if age>=0. and age<=.47:
			return smoothstep(0.,.082,age)*(1.-smoothstep(.22,.47,age))
	return 0.

func proof(t):
	return zone<3 and ring_at>=0. and t-ring_at>=PROOF[zone] and left(t)>0.

func travel():
	return ESCORT[mini(2,zone)]

func source_progress():
	return walked/3.5

func progress(t):
	if zone>=3: return 1.
	var advance=maxf(0.,t-stamp)/travel() if phase==CROSS else 0.
	return clampf(source_progress()+advance,0.,1.)

func cover_at(fraction):
	if zone>=3: return -1
	for i in COVERS[zone].size():
		var blind=COVERS[zone][i]
		if fraction>=blind.x and fraction<=blind.y: return i
	return -1

func scan_eta(t):
	if zone>=3 or ring_at<0.: return INF
	for window in SCANS[zone]:
		if t<=ring_at+window.y: return maxf(0.,ring_at+window.x-t)
	return INF

func scan_left(t):
	if zone>=3 or ring_at<0.: return 0.
	for window in SCANS[zone]:
		if t>=ring_at+window.x and t<=ring_at+window.y: return ring_at+window.y-t
	return 0.

# Flat speed between dispatcher commands. Overlap whole intervals rather than
# sampling individual frames: a long frame cannot jump over a sweep or a gap.
func exposed(first,last,base,moving):
	if zone>=3 or last<first or ring_at<0.: return false
	for w in SCANS[zone]:
		var a=maxf(first,ring_at+w.x)
		var b=minf(last,ring_at+w.y)
		if b<a: continue
		var f=base+((a-first)/travel() if moving else 0.)
		var g=base+((b-first)/travel() if moving else 0.)
		var cover=cover_at(f)
		if cover<0 or cover_at(g)!=cover: return true
	return false

func uninterrupted(t,fraction):
	var end=t+(1.-fraction)*travel()
	return left(end)>=0. and not exposed(t,end,fraction,true)

func safe(t):
	# This is an opportunity, not the only legal way to cross. Send the
	# party earlier and hold them under the awning to make your own window.
	if not proof(t) or scan_eta(t)==0.: return false
	var f=progress(t)
	return uninterrupted(t,f) and uninterrupted(t+.20,f)

func phase_advice(t):
	if phase==READY and wired==zone:
		return ["西侧 A 柜","东侧 B 柜","从任一侧绕到总台背面 C 柜"][zone]+"，E 旋转接片，让左端接到右端"
	if phase==READY and ring_at<0.:
		return "到右端拨空台。看外勤回灯，哪路每一拍都对得上？"
	if left(t)<=0. and phase!=CROSS:
		return "铃停了，回右端空台续铃。外勤会等你"
	if phase==READY:
		if not proof(t): return ["看玻璃后的回灯，核对两条录带","第一拍两路相同，别急着接","前两拍都一样，看最后一拍"][zone]
		return "选每拍都与现场对齐的分机。第三拍别漏看" if zone==2 else "接与现场每拍都对齐的分机，晚三秒的是录播"
	if phase in [CROSS,HOLD]:
		var f=progress(t)
		var covered=cover_at(f)>=0
		var eta=scan_eta(t)
		if phase==HOLD:
			if covered and eta==0.: return "灯还在扫。等它离开，再按原分机放行"
			if not covered and eta<3.: return "没进遮棚！原分机按 E 继续走"
			if left(t)<(1.-f)*travel()+.25: return "空台快停了。到右端续铃，原分机继续"
			if not safe(t) and covered and eta<3.8: return "让他们藏在棚里，等巡灯扫过"
			if not proof(t): return "等回灯确认，再按原分机放行"
			return "原分机按 E 放行。进下一处青棚还能再停"
		if left(t)<(1.-f)*travel()+.2: return "铃快停了，原分机按 E 叫停再续铃"
		if eta==0. and covered: return "灯正扫过！留意外勤别走出遮棚"
		if not safe(t):
			if covered: return "已进青棚！原分机按 E 叫停，等巡灯扫过"
			return "看外勤的白点，走进青棚再按原分机叫停"
		return "外勤按这速度能通过。原分机按 E 可叫停"
	return ""

func task(t,help=false):
	if phone: return phone.task_for(-2)
	match phase:
		CHECKIN:
			if zone==0: return NAMES[zone]+"    /    到总台左端翻登记簿"
			return NAMES[zone]+"    /    到左端监控台翻开登记簿" if help else NAMES[zone]+"    /    登记空白"
		ECHO:
			if zone==0: return "先别接听筒报的号码。等登记页翻开"
			return "电话先响了。听筒能模仿报号，等现场回灯"
		MASKED: return "接进了三秒前的录像。到左端按 E 断开假画面"
		LOST_SIGNAL: return "巡灯照到了外勤。本段退回，线路仍保留" if taken==-1 else "铃停前未靠岸。本段退回，线路仍保留"
		EVAC: return "他们到了。等北侧电梯关门"
		WAITING: return "转身去南侧打印机，全员集合后按 E 打印交班表"
		SIGNED: return "请夜班人员暂勿离岗。"
	if phase==READY and zone==0 and wired>zone:
		if ring_at<0. or left(t)<=0.: return "到总台右端，拨「空台」试铃"
		if not proof(t): return "先等「现场」的两拍记完"
		return "找两拍都与「现场」同列的分机，再接通"
	if help: return phase_advice(t)
	if phase==READY and wired==zone: return "线路中断    /    "+["A 西机房","B 东机房","C 总台背面"][zone]
	return "外勤待命" if phase==HOLD else "外勤过廊" if phase==CROSS else "核对现场与分机录带"

func prompt(obj):
	if phone:
		match obj:
			Phone.BOARD_LIFT:
				if phone.phase in [Phone.SIGNING,Phone.SIGNED]: return ""
				return "进单席电梯" if phone.phase==Phone.BOARD else "轿厢有人，留守总台"
			Phone.LIGHT_SWITCH: return "熄灯" if phone.phase==Phone.SWITCH else ""
			Phone.SAY_STOP: return "拿起左电话：停" if phone.phase==Phone.WARNING else ""
			Phone.SAY_GO:
				if phone.phase==Phone.BROKEN: return "试电话"
				if phone.phase==Phone.REPAIRED: return "叫外勤回梯"
				if phone.phase==Phone.RETURN_READY: return "放行电梯"
				return "拿起右电话：走" if phone.phase in [Phone.CALL,Phone.CLEAR] else ""
			Phone.PLUG: return "接回「窗后」线" if phone.phase==Phone.BROKEN else ""
			Phone.OLD_PORT: return "查看报时口" if phone.phase==Phone.BROKEN else ""
			Phone.SIGN: return "打印交班单" if phone.phase==Phone.SIGNING else ""
			Phone.CHECKPOINT: return "确认第一道白线" if phone.phase==Phone.PASS else ""
		return ""
	if obj>=6: return "旋转接片   %d"%((obj-6)%9+1)
	if phase==READY and wired==zone: return "线路中断    /    先修交换机"
	match obj:
		CHECK: return "切断录像，恢复监控" if phase==MASKED else "翻到 "+NAMES[mini(zone,2)]+" 的登记页"
		WEST,EAST:
			if phase==CROSS: return "叫停外勤    "+line(obj)
			if phase==READY and ring_at<0.: return "未试铃    /    先拨右端空台"
			return ("恢复引导    " if phase==HOLD else "接通    ")+line(obj)
		RING: return "拨空台试铃" if ring_at<0. else "重新试铃"
		EXIT: return "打印早班登记"
	return ""

func change(r,next):
	phase=next
	stamp=r.time_passed
	r.sync_progress()

func fail(r,expired=false):
	mistakes=mini(9999,mistakes+1)
	ring_at=-60.
	walked=0.
	taken=0 if expired else -1
	change(r,LOST_SIGNAL)
	r.notify("铃先停了。下次可叫停外勤再续铃。" if expired else "巡灯照到了外勤。下次在青棚里叫停，等灯扫过。","lost")

func arrive(r):
	walked=0.
	ring_at=-60.
	taken=-1
	zone+=1
	turns=randi_range(1,262143)
	change(r,EVAC if zone==3 else CHECKIN)
	r.notify(["","回灯已记入 A 页。下一页是同一个工号。","第二路交接了。最后一页有两座遮棚。","三处灯都灭了。请看北侧电梯。"][zone],"chime" if zone==3 else "relay")

func resolve(r):
	# The host applies interaction events before simulate(). Check the old
	# segment first so a late stop never conceals an earlier exposure.
	if phase not in [CROSS,HOLD]: return false
	var t=r.time_passed
	var moving=phase==CROSS
	var at=stamp+(1.-source_progress())*travel() if moving else INF
	if exposed(stamp,minf(t,at),source_progress(),moving):
		fail(r)
		return true
	if moving:
		if t>=at and left(at)>=0.:
			arrive(r)
			return true
		if left(t)<=0.:
			fail(r,true)
			return true
	return false

func action(r,id,obj):
	if phone:
		phone.action(r,id,obj)
		return
	if not r.host or r.outcome!=r.PLAY or not r.peers.has(id): return
	var a=r.peers[id]
	if a.down or not near(a.p,obj): return
	if resolve(r): return
	var t=r.time_passed
	if obj>=6:
		rotate_cell(r,obj)
		return
	if phase==READY and wired==zone:
		r.notify("通话没有回音。先修"+["西机房 A","东机房 B","总台背面 C"][zone]+" 的接片。","punch")
		return
	match obj:
		CHECK:
			if phase==MASKED:
				if t-stamp<.55: return
				taken=-1
				change(r,READY)
				r.notify("已切回现场。右端重新试铃，接每拍都对上的那一路。","relay")
			else:
				change(r,ECHO)
				r.notify("听筒里有人替你说：「接 "+echo_line()+"。」","phone",POINTS[CHECK])
		RING:
			# A second operator cannot erase another's attempt during transit.
			# A stopped crew can wait indefinitely for a fresh lure.
			if t-ring_at<6.0:
				r.notify("录带还在走。等它录完六秒。","punch")
				return
			if phase==HOLD and scan_eta(t)==0.:
				r.notify("巡灯正在扫。等它离开再试铃。","punch")
				return
			ring_at=t
			r.sync_progress()
			r.notify("录带开始。试铃从玻璃外传回，另一路慢了三秒。" if phase==READY else "已续铃。等回灯后按原分机放行。","phone",Vector3(7.,1.05,-5.6))
		WEST,EAST:
			if phase==CROSS:
				if t-stamp<.34: return
				walked=3.5*progress(t)
				change(r,HOLD)
				r.notify("外勤已藏进遮棚。灯过了再走。" if cover_at(source_progress())>=0 else "停在敞处了。巡灯来前得进青棚。","punch",POINTS[obj])
			elif not proof(t):
				r.notify("回灯还没收全。先拨空台，等这一轮敲完。" if left(t)>0. else "还没听见铃。先去右端拨响空台。","punch")
			elif obj!=correct():
				mistakes=mini(9999,mistakes+1)
				taken=a.slot
				ring_at=-60.
				change(r,MASKED)
				r.notify("最后一拍晚了三秒。画面里多了一顶安全帽，去左端切断它。","motor",POINTS[CHECK])
			elif phase==HOLD and t-stamp<.34: return
			elif scan_eta(t)==0.:
				r.notify("巡灯还亮着，等它扫完。","punch")
			elif left(t)<1.:
				r.notify("空台只剩一声铃。到右端续铃再走。","punch")
			else:
				change(r,CROSS)
				r.notify("接通 "+line(obj)+"。外勤开始过廊。" if zone==0 else "白点是外勤。巡灯扫过时，人得在青棚里。","relay",POINTS[obj])
		EXIT:
			for other in r.peers.values():
				if other.down or not near(other.p,EXIT):
					r.notify("请全员到南侧打印机前。","punch")
					return
			r.outcome=r.WON
			change(r,SIGNED)
			r.snapshot()

func simulate(r,_dt):
	if phone:
		phone.simulate(r,_dt)
		return
	if not r.host or r.outcome!=r.PLAY: return
	var t=r.time_passed
	if resolve(r): return
	match phase:
		ECHO:
			if t-stamp>=ECHO_TIME:
				if wired==zone and connected(): turns^=1<<(PATHS[zone][0]*2)
				change(r,READY)
				r.notify("纸上没有号码，只有两道录带。右端试铃，记下回灯。" if wired>zone else "登记到了，线路却断了。先去修"+("东边 B 柜。" if zone==1 else "背面 C 柜。"),"print",POINTS[CHECK])
		LOST_SIGNAL:
			if t-stamp>=2.8:
				taken=-1
				change(r,READY)
				r.notify("回到本段起点。交换机不用重修，右端重新试铃。","relay")
		EVAC:
			if t-stamp>=3.:
				change(r,WAITING)
				r.notify("电梯走了。转身，所有人到打印机前交班。","print",POINTS[EXIT])

func _phone_guide_target(seat:int)->int:
	var field:bool=not phone._virtual and seat==phone.occupant
	match phone.phase:
		Phone.BOARD: return Phone.BOARD_LIFT
		Phone.SWITCH: return Phone.LIGHT_SWITCH if field else -1
		Phone.CALL,Phone.CLEAR,Phone.REPAIRED,Phone.RETURN_READY: return -1 if field else Phone.SAY_GO
		Phone.WARNING,Phone.SWEEP: return -1 if field else Phone.SAY_STOP
		Phone.PASS: return Phone.CHECKPOINT if field else -1
		Phone.BROKEN: return -1 if field else Phone.PLUG
		Phone.SIGNING: return Phone.SIGN
	return -1

func hud(u,g):
	if phone:
		var r=g.game
		if not r.peers.has(r.me): return
		var me_peer=r.peers[r.me]
		var seat:int=me_peer.slot
		var done_steps:int=int(phone.blackout)+phone.completed+int(phone.repaired)
		u.text_on_screen(40,60,"05    /    早班已到    %d / 3"%done_steps,22,Color("ecd290"),0,g.level.heavy)
		# Compact archival signal status pill (never duplicates the top-left objective line).
		var pill:=""
		var accent:=Color("91ecca")
		var is_field:bool=not phone._virtual and seat==phone.occupant
		if phone.phase in [Phone.WARNING,Phone.SWEEP]:
			pill="停  ·  窗后巡灯正在扫过" if not is_field else "停步  ·  巡灯正在扫过白线"
			accent=Color("ffd17a")
		elif phone.phase==Phone.BROKEN:
			pill="故障  ·  右柜「窗后」线断开" if not is_field else "窗外线路中断  ·  留在白线后"
			accent=Color("ff9b70")
		elif r.time_passed-phone.cue_at<2.8:
			match phone.cue:
				Phone.CUE_GO: pill="走  ·  总台已放行"
				Phone.CUE_STOP:
					pill="停  ·  已通知外勤避灯"
					accent=Color("ffd17a")
				Phone.CUE_CLEAR: pill="巡灯已过  ·  可放行"
				Phone.CUE_LINK: pill="线路已接回「窗后」"
				Phone.CUE_MIMIC:
					pill="听筒先答「到了」  ·  核实窗后人位置"
					accent=Color("ffd17a")
				Phone.CUE_HOME: pill="电梯已放行"
		elif is_field:
			pill="窗内岗位  ·  "+phone.task_for(seat)
		if not pill.is_empty():
			var w:float=maxf(320.,g.level.heavy.get_string_size(pill,HORIZONTAL_ALIGNMENT_LEFT,-1,20).x+48.)
			u.bar(39,134,w,44,Color("112121e6"))
			u.bar(39,134,4,44,accent)
			u.letters(56,163,pill,20,accent,g.level.heavy)
		if g.guidance and not me_peer.down:
			var aim_obj:=_phone_guide_target(seat)
			if aim_obj>=0 and aim_obj!=g.focus_id:
				var at:Vector3=phone.point(aim_obj)
				if at.is_finite() and me_peer.p.distance_to(at)>1.1:
					var delta=(at-me_peer.p).rotated(Vector3.UP,-r.local_yaw)
					var d=Vector2(delta.x,delta.z).normalized()
					var tip=Vector2(800,450)+d*113.
					for side in [-1,1]: u.draw_line(tip,tip-d.rotated(.64*side)*16.,Color("b4f5d6"),3.,true)
		return
	INK.hud(self,u,g)

func map(u,g):
	if phone:
		var r=g.game
		u.map_paper("05   早班已到   /   窗内窗外调度图")
		var o=Vector2(616,520)
		var px:=21.5
		# Shaded behind-glass hall (north) vs dispatch booth (south).
		u.bar(348,236,536,284,Color("cfc6ad"))
		u.bar(348,520,536,192,Color("f1ead2"))
		# Patrol sweep zone behind glass
		u.bar(474,284,284,54,Color("ba632c30"))
		u.stroke(510,302,722,302,u.SEAL,2.5)
		u.letters(748,329,"巡灯扫区 · 第一道白线",15,u.SEAL,u.song,1.)
		# Glass window divider
		u.bar(354,517,524,6,u.INK)
		u.letters(616,508,"北  ↑   玻璃外办公区",16,u.DIM,u.book,.5)
		# Key station badges (spread counter X slightly for crisp readable spacing).
		var stations:=[
			[Vector3(0,0,-12.7),"窗后电梯",phone.phase in [Phone.RETURNING,Phone.RETURN_READY],Vector2(0,4)],
			[Phone.SWITCH_AT,"窗后照明",phone.phase==Phone.SWITCH,Vector2(-74,0)],
			[Phone.FIELD_MARK,"白线记录",phone.phase==Phone.PASS,Vector2(18,12)],
			[Vector3(-4.8,0,.52),"监控",false,Vector2(-32,0)],
			[Phone.DESK_STOP,"左机·停",phone.phase in [Phone.WARNING,Phone.SWEEP],Vector2(-24,0)],
			[Phone.DESK_GO,"右机·走",phone.phase in [Phone.CALL,Phone.CLEAR,Phone.REPAIRED,Phone.RETURN_READY],Vector2(24,0)],
			[Phone.WIRE_AT,"配线台",phone.phase==Phone.BROKEN,Vector2(36,0)],
			[Phone.CAB,"单席电梯",phone.phase==Phone.BOARD,Vector2(22,0)],
			[Phone.PRINTER,"打印机",phone.phase==Phone.SIGNING,Vector2(-16,0)],
		]
		for row in stations:
			var pt:Vector2=o+Vector2(row[0].x,row[0].z)*px+row[3]
			var active:bool=row[2]
			var bw:=78. if String(row[1]).length()>3 else 62.
			u.bar(pt.x-bw*.5,pt.y-13,bw,26,u.SEAL if active else u.INK)
			u.letters(pt.x,pt.y+6,row[1],16,u.WHITE,u.song,.5)
		# Simulated behind-glass operator marker in solo mode
		if phone._virtual and phone.phase not in [Phone.BOARD,Phone.RIDING,Phone.RIDING_HOME,Phone.SIGNING,Phone.SIGNED]:
			var np:Vector2=o+Vector2(phone.npc.x,phone.npc.z)*px
			u.draw_circle(np,7,u.WHITE)
			u.draw_circle(np,5.2,Color("a55a2a"))
			u.letters(np.x+12,np.y-5,"外勤",15,u.SEAL,u.song)
		# Real player markers with heading arrows
		for id in r.peers:
			var a=r.peers[id]
			var pt=o+Vector2(a.p.x,a.p.z)*px
			var tone:=Color("00795b") if id==r.me else Color("336285")
			var yaw:float=r.local_yaw if id==r.me else a.yaw
			u.draw_circle(pt,8,u.WHITE)
			u.draw_circle(pt,6.2,u.SEAL if a.down else tone)
			u.draw_line(pt,pt+Vector2(-sin(yaw),-cos(yaw))*16,tone,3.2,true)
			u.letters(pt.x+10,pt.y+16,"P%d"%(a.slot+1),15,u.INK,u.mono)
		u.stroke(920,235,920,711,u.RULE)
		u.letters(948,268,"总台调度单",28,u.SEAL,u.song)
		var steps:=[
			("✓  " if phone.blackout else "○  ")+"窗后熄灯",
			("✓  " if phone.completed else "○  ")+"白线核验",
			("✓  " if phone.repaired else "○  ")+"接回「窗后」线",
			("✓  " if phone.signed else "○  ")+"全员打印机签退",
		]
		for i in steps.size():
			var done_row:bool=steps[i].begins_with("✓")
			u.letters(950,318+i*38,steps[i],20,Color("00664d") if done_row else u.INK,u.song)
		u.stroke(948,472,1286,472,u.RULE)
		var rules:=["单席电梯仅容一人进入窗后。","左机发「停」，右机发「走」。","巡灯扫过白线前须及时叫停。","断线后接右柜「窗后」插孔。","听筒答复不可轻信，以窗后实景为准。"]
		for i in rules.size():
			u.letters(950,506+i*35,rules[i],18,u.DIM,u.book)
		u.letters(950,702,"七中传达室又来过电话。",19,u.SEAL,u.pen)
		u.bar(309,733,980,1,u.INK)
		var seat:int=r.peers[r.me].slot if r.peers.has(r.me) else -2
		u.letters(310,771,phone.task_for(seat),20,u.INK,u.song)
		u.letters(1290,771,"Tab 收起",20,u.INK,u.book,1.)
		return
	INK.map(self,u,g)
