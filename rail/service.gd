extends RefCounted

# Host clock and player slots are shared by the two network transports.
enum { ENTRY, CHECK, PRINTING, REFUND, RUN, BOARD }
enum { GATE, DESK, WEST, EAST, TRAIN }
const STARTS=[Vector3(0,0,16.8),Vector3(-1,0,16.8),Vector3(1,0,16.8),Vector3(0,0,18)]
const POINTS=[Vector3(.95,1.23,10.6),Vector3(0,1.52,-3.1),Vector3(-13,1.42,-3.1),Vector3(13,1.42,-3.1),Vector3(0,1.49,-16.97)]
const MARKS=["○","△"]
const READ=2.32
const WINDUP=1.91
const ARRIVAL=5.9
const SIZE=17
# The hall is an enlarger. Its silver teeth mark a strip of shade between
# the photo booths. Times are relative to the receipt, never the local frame.
enum { SHUT, WINDING, EXPOSING }
const ROLL_START=2.55
const WIND_TIME=1.5
const OPEN_TIME=3.15
const CYCLE=7.45
const FLIP_AT=ROLL_START+WIND_TIME
const EXPOSE_FOR=.88
const PEEL_FOR=.82
const NEAR_EDGE=2.48
const FAR_EDGE=11.56
const TRACK_Z=1.03
const SHADE=.83
const HALL_N=-8.32
const HALL_S=9.23
const CHANGE=[3,7,14,12]
const KEYS=["梅","兰","竹","菊"]
var lights=[1,2,4,8,5,10,9,6].pick_random()
var tape=randi_range(0,255)
var playback=-30.
var heard=0
func restored():
	return lights==15 and heard==4

func signal_key(i):
	return (tape>>(2*i))&3

func write_key(r,obj):
	var t=r.time_passed
	if obj<10:
		if lights==15: return
		lights^=CHANGE[obj-6]
		r.notify("西线送电。配电柜已锁。" if lights==15 else "相邻接点同时换向。","relay")
	elif heard<4:
		if obj==10:
			if t-playback<4.8: return
			playback=t
			heard=0
			r.notify("电报纸正往回卷。","print")
		elif t-playback>=4.8 and playback>=0.:
			if obj-11!=signal_key(3-heard):
				heard=0
				playback=-30.
				r.notify("回文不符，底片已退回。","punch")
			else:
				heard+=1
				r.notify("东线回电。电报室已锁。" if heard==4 else "回电落字。","chime" if heard==4 else "punch")
	if restored(): r.notify("复核窗里，打字机自己响了。","print")
	r.sync_progress()

var phase=ENTRY
var later=randi_range(0,1)
var serial=[randi_range(312,596),randi_range(651,988)]
var stamp=-30.
var mistakes=0
var accepted=false
var office=1
var target=-1
var caught_at=-30.
var victim=-1
var extra=0
var rejected_at=-30.
var chase=preload("res://garage/pursuit.gd").new()
var returned=true

func shutter(t):
	if phase!=REFUND or t-stamp<ROLL_START: return SHUT
	var at=fposmod(t-stamp-ROLL_START,CYCLE)
	if at<WIND_TIME: return WINDING
	return EXPOSING if at<WIND_TIME+OPEN_TIME else SHUT

func photo_floor(p):
	return absf(p.x)>NEAR_EDGE and absf(p.x)<FAR_EDGE and p.z>HALL_N and p.z<HALL_S

func sheltered(a):
	return absf(a.p.z-TRACK_Z)<=SHADE or a.crouch>=.64

func exposed(a,t):
	if phase!=REFUND or t-stamp<ROLL_START or not photo_floor(a.p): return false
	# The paper only sees the lamp held by its own carrier. Another player
	# cannot spoil your receipt by keeping their torch on.
	return a.lit or (shutter(t)==EXPOSING and not sheltered(a))

func peeling(a):
	return a.crouch>=.64 and not a.lit

func broadcast(t):
	return 1-later if phase==REFUND and t-stamp>=FLIP_AT else later

func bill(which):
	return MARKS[which]+"  "+str(serial[which])

func expose_tickets(r,dt):
	# marked already travels in both player transports. Partial exposure and
	# the peel timer belong to this connection, not the reusable slot number.
	var changed=false
	for a in r.peers.values():
		if a.down: continue
		var copy=a.get("marked",false)
		if (peeling(a) if copy else exposed(a,r.time_passed)):
			a.rail_film=a.get("rail_film",0.)+dt
			if a.rail_film>=(PEEL_FOR if copy else EXPOSE_FOR):
				a.rail_film=0.
				a.marked=not copy
				changed=true
		else:
			a.rail_film=0.
	if changed: r.snapshot()

func pack():
	return [phase,later,serial[0],serial[1],stamp,mistakes,int(accepted),office,target,caught_at,victim,extra,rejected_at,lights,tape,playback,heard]

func unpack(data):
	phase=int(data[0])
	later=int(data[1])
	serial=[int(data[2]),int(data[3])]
	stamp=data[4]
	mistakes=int(data[5])
	accepted=bool(data[6])
	office=int(data[7])
	target=int(data[8])
	caught_at=data[9]
	victim=int(data[10])
	extra=int(data[11])
	rejected_at=data[12]
	lights=int(data[13])
	tape=int(data[14])
	playback=data[15]
	heard=int(data[16])

func trapped(a,t):
	return victim==a.slot and t-caught_at<1.31

func near(p,obj):
	if obj>=6: return phase==CHECK and ((obj<10 and lights!=15) or (obj in range(10,15) and heard<4)) and Annex.close(p,0,obj)
	if obj<0 or obj>=POINTS.size(): return false
	var d=p-POINTS[obj]
	match obj:
		GATE: return (phase==ENTRY or phase==RUN) and absf(p.x)<2.15 and absf(p.z-10.4)<2.26
		DESK: return phase in [CHECK,PRINTING] and absf(d.x)<1.62 and d.z>0. and d.z<2.35
		WEST,EAST: return phase==REFUND and absf(d.x)<1.64 and d.z>0. and d.z<2.28
		TRAIN: return phase==BOARD and p.z< -14.62 and absf(p.x)<3.72
	return false

const Annex=preload("res://office/annex.gd")

func task(t,help=false):
	if phase==CHECK and not restored():
		if help: return "从南闸两侧进检修室 · 西配电 / 东电报 · Ctrl 蹲过光束"
		if lights==15: return "西线已通 · 去南闸东侧回电报"
		if heard==4: return "东线已通 · 去南闸西侧修配电"
		return "南闸两翼检修 · 西配电 / 东电报"
	if not help:
		match phase:
			ENTRY: return "先在正前方南闸打 04 线车票"
			CHECK: return "双线已通 · 去 04 人工复核窗"
			PRINTING: return "复核条还在机器里"
			REFUND: return "只认打孔存根    /    退后印票"
			RUN: return "复核员离窗    /    紧急封窗！"

	match phase:
		ENTRY: return "在南侧闸机按 E，打出 04 线车票"
		CHECK: return "多了一张票。去正前方 04 窗口查打票顺序"
		PRINTING: return "等窗口吐出复核条" if t-stamp<READ else "在 04 窗口按 E 取走复核条"
		REFUND: return "熄灯走齿孔线，按存根退后印票    西 ○    东 △"
		RUN: return "快回南侧闸机，按 E 落闸封窗！"
		BOARD: return "去北站台黄线后等车" if t-stamp<ARRIVAL else "全员进入北站台 04 线车厢，按 E 发车"

func prompt(obj):
	if obj>=6:
		if obj<10: return "换向    "+str(obj-5)
		return "重放电报" if obj==10 else "回电    "+KEYS[obj-11]
	if obj==DESK and not restored(): return "查看停运通知"
	match obj:
		GATE: return "紧急封窗" if phase==RUN else "打票进站"
		DESK: return "打印复核条" if phase==CHECK else "取复核条"
		WEST,EAST: return "退回  "+MARKS[obj-WEST]+"  "+str(serial[obj-WEST])
		TRAIN: return "关闭车门"
	return ""

func change(r,next):
	if next==REFUND or phase==REFUND:
		for a in r.peers.values():
			a.marked=false
			a.rail_film=0.
	phase=next
	stamp=r.time_passed
	r.sync_progress()
	r.snapshot()

func action(r,id,obj):
	var a=r.peers[id]
	if trapped(a,r.time_passed) or not near(a.p,obj): return
	if obj>=6:
		write_key(r,obj)
		return
	if obj==DESK and not restored():
		r.notify("停运通知    南闸两侧检修班尚未交接。","punch")
		return
	match obj:
		GATE:
			if phase==ENTRY:
				extra=a.slot
				change(r,CHECK)
				r.notify("闸机还在走纸。","print")
			else:
				chase.hide(r)
				target=-1
				change(r,BOARD if accepted else REFUND)
				r.notify("封窗完成。04 线即将进站。" if accepted else "封窗完成。重新核对票号。","relay")
		DESK:
			if phase==CHECK:
				office=1
				change(r,PRINTING)
			elif r.time_passed-stamp>=READ:
				change(r,REFUND)
				r.notify("站内广播    047，请退 "+bill(later)+"。","print")
		WEST,EAST:
			if a.get("marked",false):
				if r.time_passed>=a.get("rail_warn",0.):
					a.rail_warn=r.time_passed+1.5
					r.notify("P%d 的存根已曝光。关手电，按住 Ctrl 揭掉副联。"%(a.slot+1),"punch")
				return
			if r.time_passed-rejected_at<1.85: return
			office=0 if obj==WEST else 2
			accepted=obj-WEST==later
			if not accepted:
				mistakes+=1
				rejected_at=r.time_passed
				if mistakes==1:
					r.notify("原票退回。应退 "+bill(later)+"，再错复核员将离窗。","punch")
					r.sync_progress()
					return
			target=a.slot
			chase.begin(r,Vector3(POINTS[obj].x,0,-2.57))
			change(r,RUN)
			r.notify("重票已收。快回南闸封窗！" if accepted else "复核员离窗了！回南闸封窗！","relay")
		TRAIN:
			if r.time_passed-stamp<ARRIVAL: return
			for other in r.peers.values():
				if other.down or not near(other.p,TRAIN):
					r.notify("等全员进入中间车厢。","punch")
					return
			r.outcome=r.WON
			r.notify("下一站，总务处家属院。","chime")
			r.sync_progress()

func simulate(r,dt):
	var t=r.time_passed
	if phase==REFUND: expose_tickets(r,dt)
	if phase!=RUN: return
	var player=null
	for a in r.peers.values():
		if a.slot==target: player=a
	if not player:
		target=r.peers[1].slot
		player=r.peers[1]
		r.sync_progress()
	var d=player.p-r.keeper_pos
	r.keeper_heading=atan2(d.x,d.z)
	if t-stamp<WINDUP: return
	if player.grace<=0. and d.length()<1.09 and r.clear_line(r.keeper_pos,player.p):
		caught_at=t
		victim=target
		r.knock_down(player,"")
		target=-1
		accepted=false
		chase.hide(r)
		change(r,REFUND)
		r.notify("复核员已离开。扶起同伴，再去退票窗口。","")
		return
	chase.refresh-=dt
	if chase.refresh<=0.:
		chase.refresh=.16
		chase.route=chase.grid.get_point_path(chase.closest(r.keeper_pos),chase.closest(player.p))
		if chase.route.size()>1: chase.route.remove_at(0)
	var goal=player.p
	if not chase.route.is_empty() and d.length()>1.25:
		goal=Vector3(chase.route[0].x,0,chase.route[0].y)
	r.keeper_pos=r.keeper_pos.move_toward(goal,dt*3.47)
	if not chase.route.is_empty() and r.keeper_pos.distance_to(goal)<.015: chase.route.remove_at(0)
