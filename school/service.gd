extends RefCounted
# 06 · 铃停以后. Positions stay planar in the shared protocol; alt always
# carries the true height, including stair travel and a trip back to a line.
const Path=preload("res://school/echo_path.gd")
const Lore=preload("res://lore/slips.gd")
const UPPER=Path.UPPER
const STARTS=[Vector3(0,0,13.86),Vector3(-1.24,0,14.23),Vector3(1.24,0,14.23),Vector3(0,0,15.04)]
const DESK=0
const TRACK_A=1
const TRACK_B=2
const POINTS=[Vector3(0,1.22,10.5),Vector3(17.20,UPPER+1.28,-8.82),Vector3(18.80,UPPER+1.28,-8.82)]
const CIRCLES=[Vector3(-18,0,-7.86),Vector3(18,0,-7.86),Vector3(0,UPPER,-7.86)]
const ROOMS=["101","105","203"]
const ROW=[-18.,-9.,0.,9.,18.]
const LINES=[-26.95,-21.,-15.,-9.,-3.,3.,9.,15.,21.,26.95]
const RADIUS=1.13
const WAIT=0
const ROLL=1
const REPLAY=2
const LEAVE=3
const DONE=4
const GRACE=.42
const STEP_TOLERANCE=.145
const STOP=4
const Chase=preload("res://school/pursuit.gd")
const WHITE=8.42
const SIZE=26
const CLEAR=0
const RUSH=1
var spots=[Vector3.ZERO,Vector3.ZERO,Vector3.ZERO,Vector3.ZERO]
var headings=[0.,0.,0.,0.]
var released=[-1.,-1.,-1.,-1.]

func event(a,t):
	return RUSH if fault(a,t) else CLEAR

static func ev_kind(v): return int(v)

const SAFE=Color("91ecca")
const SOON=Color("ffd17a")
const FREEZE=Color("ff8a72")
const LIT=Color("fff2c6")
# Each phrase has three voiced beats and one long rest. The next phrase
# changes tempo, not the order or meaning of the cue. No advancing while red.
const SPAN=[8.,7.,6.]
const WALK=[5.45,4.52,3.76]
const CYCLE=21.
var phase=WAIT
var marks=0
var duplicate=0
var started=0.
var fault_cycle=-1
var fault_bits=0
# Host-only state. Nothing on the wire can set a victim's spawn or a position.
var history={}
var wave=-1
var scored=-1
var last_wrong=-100.
var last_hint=-100.

func _init():
	Path.prepare()

func pack():
	var row=[phase,marks,duplicate,started,fault_cycle,fault_bits]
	for i in 4: row.append_array([spots[i].x,spots[i].y,spots[i].z,headings[i],released[i]])
	return row

static func valid(data):
	if not data is Array or data.size()!=SIZE: return false
	for k in SIZE:
		var f=data[k]
		if typeof(f) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(f)): return false
		if k in [0,1,2,4,5] and f!=floor(f): return false
	if data[0]<WAIT or data[0]>DONE or int(data[1]) not in [0,1,2,3,7] or int(data[2]) not in [0,1]: return false
	if data[3]<0. or data[3]>864000. or data[4]<-1 or data[4]>130000 or data[5]<0 or data[5]>15: return false
	if (data[4]==-1)!=(data[5]==0) or (data[5]!=0 and int(data[0]) in [WAIT,DONE]): return false
	for i in 4:
		var j=6+i*5
		if absf(data[j])>29. or data[j+1]<0. or data[j+1]>3.26 or data[j+2]<-11. or data[j+2]>18. or absf(data[j+3])>3.142: return false
		if data[j+4]<-1. or data[j+4]>864000. or ((data[j+4]>=0.)!=bool(int(data[5])&(1<<i))): return false
	if data[0]==WAIT: return data[1]==0 and data[3]==0.
	if data[0]==ROLL: return data[1]!=7
	return data[1]==7

func unpack(data):
	if not valid(data): return
	phase=int(data[0])
	marks=int(data[1])
	duplicate=int(data[2])
	started=float(data[3])
	fault_cycle=int(data[4])
	fault_bits=int(data[5])
	for i in 4:
		var j=6+i*5
		spots[i]=Vector3(data[j],data[j+1],data[j+2])
		headings[i]=float(data[j+3])
		released[i]=float(data[j+4])

func trapped(_a,_t):
	# Even during a sanction, looking around and using the lamp are safe.
	return false

func count():
	return (marks&1)+((marks>>1)&1)+((marks>>2)&1)

func serial(i):
	return "04"+str(7+(duplicate if i==2 else i))

func bell(t):
	if fault_bits: return fault_cycle
	if phase==WAIT or phase==DONE: return -1
	var age=maxf(0.,t-started)
	var turn=floori(age/CYCLE)
	var sub=age-CYCLE*turn
	return turn*3+(0 if sub<8. else 1 if sub<15. else 2)

func offset(t,w):
	var section=w%3
	return maxf(0.,t-started-CYCLE*floori(w/3.)-(0. if section==0 else 8. if section==1 else 15.))

func signal_at(t):
	if fault_bits: return STOP
	var w=bell(t)
	if w<0: return 0
	var elapsed=offset(t,w)
	if elapsed>=WALK[w%3]: return STOP
	return 1+mini(2,floori(3.*elapsed/WALK[w%3]))

func remains(t):
	if fault_bits: return 0.
	var w=bell(t)
	if w<0: return 0.
	var age=offset(t,w)
	return (WALK[w%3] if age<WALK[w%3] else SPAN[w%3])-age

func fault(a,t):
	return fault_bits!=0 and bell(t)==fault_cycle and bool(fault_bits&(1<<a.slot))

func near(p,obj):
	if obj<0 or obj>=POINTS.size(): return false
	var q=POINTS[obj]
	# The room side of the desk only. This also prevents use through a wall.
	return p.z>=q.z-.04 and Vector2(p.x-q.x,p.z-q.z).length()<=2.30

func focus(p,camera):
	var best=.37
	var hit=-1
	for obj in POINTS.size():
		# Do not advertise a spent E action across the ejected 203 tape.
		if phase>=LEAVE and obj in [TRACK_A,TRACK_B]: continue
		if not near(p,obj): continue
		var d=POINTS[obj]-camera.position
		if absf(d.y)>1.20: continue
		var score=-camera.global_basis.z.dot(d.normalized())
		if score>best:
			hit=obj
			best=score
	return hit

func prompt(obj):
	if obj==DESK: return "接通操场广播" if phase==WAIT else "重听点名须知"
	if obj not in [TRACK_A,TRACK_B]: return ""
	if phase<REPLAY: return "广播室缺三份点名记录"
	if phase>REPLAY: return "重号已撤"
	return "撤回一次   "+serial(obj-1)

func task(_t,help=false):
	if fault_bits: return "被追者越过操场白线，其余人停步"
	if phase==WAIT: return "到操场播操台，按 E 接通广播。"
	if phase==LEAVE: return "全员回到一楼南校门白框，静止通过最后一次点名。"
	if phase==DONE: return "放学。"
	if phase==REPLAY:
		return "二楼 205 广播室    /    找出重号，撤掉一次。" if not help else "二楼东侧 205 广播室    /    对准重复的工号，按 E 撤掉一次。"
	if marks==3: return "走两端楼梯上二楼，到 203 白圈内站完一次红灯。"
	var room="101 或 105" if marks==0 else "105" if marks==1 else "101"
	return "一楼 "+room+"    /    走进讲台前的白圈，红灯停到铃响。"

func message(r,line,clip="chime"):
	r.notify(line,clip)

func action(r,id,obj):
	if not r.peers.has(id) or not near(r.peers[id].p,obj): return
	var a=r.peers[id]
	if absf(a.alt-(0. if obj==DESK else UPPER))>.75 or a.down: return
	if fault_bits: return
	if obj==DESK:
		if phase==WAIT:
			phase=ROLL
			started=r.time_passed
			duplicate=r.code&1
			r.sync_progress()
			message(r,"第三声收脚。违规者跑回操场白线，其他人原地等候。","relay")
		elif r.time_passed-last_hint>3.:
			last_hint=r.time_passed
			message(r,"红灯能转头。警报期间谁再移动，谁就会引来另一只木偶。")
		return
	if phase!=REPLAY:
		if phase==ROLL and r.time_passed-last_hint>3.:
			last_hint=r.time_passed
			message(r,"有三只空话筒。先去教室白圈里听点名。","punch")
		return
	if obj-1!=duplicate:
		if r.time_passed-last_wrong>1.6:
			last_wrong=r.time_passed
			message(r,"这个工号只答过一次。对照三份记录，退掉重号。","punch")
		return
	phase=LEAVE
	r.sync_progress()
	message(r,"磁带退出了。空教室却又答了一声。全员回南校门白框，等放学铃。","print")

func on_circle(a,i):
	if i not in [0,1,2] or a.air or absf(a.alt-CIRCLES[i].y)>.18: return false
	var g=CIRCLES[i]
	return Vector2(a.p.x-g.x,a.p.z-g.z).length()<=RADIUS

func at_gate(a):
	return not a.air and a.alt<.2 and absf(a.p.x)<=3.0 and a.p.z>=14.84 and a.p.z<=17.5

func needed(i):
	return phase==ROLL and not (marks&(1<<i)) and (i!=2 or marks==3)

func sample_zone(a):
	if phase==LEAVE and at_gate(a): return 3
	if phase==ROLL:
		for i in 3:
			if needed(i) and on_circle(a,i): return i
	return -1

func stand(a):
	return a.p+Vector3.UP*a.alt

func release_slot(slot):
	fault_bits&=~(1<<slot)
	released[slot]=-1.
	if not fault_bits: fault_cycle=-1

func simulate(r,dt):
	if phase==WAIT or phase==DONE: return
	var t=r.time_passed
	var alert=fault_bits!=0
	var w=bell(t)
	var elapsed=offset(t,w)
	var inspect=alert or elapsed-WALK[w%3]>=GRACE
	var changed=false
	if wave!=w:
		wave=w
		history.clear()
	for id in history.keys():
		var old=history[id]
		if not r.peers.has(id) or old.body_id!=r.bodies[id].get_instance_id():
			release_slot(old.slot)
			history.erase(id)
			changed=true
	var arrived=0
	var candidates=0
	for id in r.peers:
		var a=r.peers[id]
		var slot=a.slot
		if not inspect or a.down: continue
		if not history.has(id):
			history[id]={slot=slot,body_id=r.bodies[id].get_instance_id(),anchor=stand(a),station=sample_zone(a),doll=null}
		var item=history[id]
		var pos=stand(a)
		if item.doll==null:
			var d=pos-item.anchor
			var moved=Vector2(d.x,d.z).length_squared()>STEP_TOLERANCE*STEP_TOLERANCE or d.y>.14
			item.anchor.y=minf(item.anchor.y,pos.y)
			if item.station!=sample_zone(a): item.station=-1
			if item.get("sheltered",false) and a.p.z>=WHITE and a.alt<.22:
				item.anchor=pos
				continue
			item.sheltered=false
			if moved:
				item.doll=Chase.new()
				if not item.doll.launch(a,t):
					item.doll=null
					continue
				item.from_safe=a.alt<.22 and a.p.z>=WHITE
				fault_cycle=w
				fault_bits|=1<<slot
				released[slot]=t
				item.station=-1
				changed=true
		if item.doll!=null:
			if a.p.z<WHITE: item.from_safe=false
			var safe=not a.air and a.alt<.24 and a.p.z>=WHITE and (not item.from_safe or (t-released[slot]>.64 and not r.bodies[id].moving))
			var caught=not safe and item.doll.step(r,a,dt)
			spots[slot]=item.doll.at
			headings[slot]=item.doll.yaw
			if safe or caught:
				release_slot(slot)
				item.doll=null
				item.sheltered=safe
				item.anchor=pos
				changed=true
				if caught: r.knock_down(a)
				else: message(r,"P%d 已越过操场白线。"%(slot+1),"relay")
		if item.station==3: arrived+=1
		elif item.station>=0: candidates|=1<<item.station
	if alert and not fault_bits:
		# Discard the interrupted phrase. Never award a mark on an alarm.
		started=t
		wave=-1
		scored=-1
		history.clear()
	if changed: r.sync_progress()
	if fault_bits or alert: return
	if not inspect or scored==w or elapsed<SPAN[w%3]-.14: return
	scored=w
	if phase==LEAVE and arrived==r.peers.size() and arrived>0:
		phase=DONE
		r.outcome=r.WON
		r.sync_progress()
		message(r,"南门开了。身后，空教室里还有一个人喊到。","chime")
	elif phase==ROLL and candidates:
		marks|=candidates
		if marks==7:
			phase=REPLAY
			message(r,"203 里又响起一声“"+serial(2)+"”。去二楼东侧广播室，退掉重复的一次。","print")
		elif marks==3:
			message(r,"101、105 已答到。两端楼梯都能上二楼，去 203。","print")
		else:
			var i=0 if marks==1 else 1
			message(r,ROOMS[i]+" 录到 "+serial(i)+" 号。去另一头的 "+ROOMS[1-i]+"。","print")
		r.sync_progress()


func target(a):
	if phase==WAIT: return POINTS[0]
	if phase==LEAVE: return Vector3(0,0,15.98)
	if phase==REPLAY: return Vector3(18,UPPER,-7.64)
	if marks==3: return CIRCLES[2]
	if marks==1 or (marks==0 and a.p.x>0.): return CIRCLES[1]
	return CIRCLES[0]

func guide(a):
	var p=a.p
	var dest=Vector3(clampf(a.p.x,-22.,22.),0.,9.4) if fault_bits else target(a)
	var s=1. if p.x>=0 else -1.
	var x=absf(p.x)
	var up=a.alt>1.6
	var want_up=dest.y>2.
	var stair=absf(p.x)>22.5 and p.z<-.8
	if stair:
		if want_up:
			if x>25.5 and p.z> -8.98: return Vector3(s*26.95,UPPER,-9.26)
			if x>24.37: return Vector3(s*23.93,UPPER,-9.26)
			return Vector3(s*23.93,UPPER,0)
		if x<25.5 and p.z> -8.98: return Vector3(s*23.93,UPPER,-9.26)
		if x<26.57: return Vector3(s*26.95,UPPER,-9.26)
		return Vector3(s*26.95,0,0)
	if p.z< -1.98 and x<22.5:
		var cx=clampf(roundf(p.x/9.),-2,2)*9.
		var lane=cx+(3.07 if (p.x>cx or is_equal_approx(p.x,cx) and dest.x>=cx) else -3.07)
		if up==want_up and absf(cx-dest.x)<3. and dest.z<0.:
			if p.z< -6.93: return dest
			return Vector3(lane,dest.y,-7.75)
		if absf(p.x-lane)>.56 and p.z< -6.89: return Vector3(lane,a.alt,p.z)
		return Vector3(lane,a.alt,-.03)
	if up!=want_up:
		var lane=s*(23.93 if up else 26.95)
		if absf(p.x-lane)>.55 or p.z>1.1: return Vector3(lane,a.alt,.04)
		return Vector3(lane,a.alt,-9.26)
	if dest.z< -1.9:
		var lane=dest.x+(3.07 if p.x>dest.x else -3.07)
		if absf(p.x-lane)>.58: return Vector3(lane,a.alt,.06)
		return Vector3(lane,a.alt,-7.75)
	if (phase==LEAVE or fault_bits) and absf(p.x)<1.45 and p.z<11.13: return Vector3(2.3,0,11.84)
	return dest

func cue_color(signal_id):
	if signal_id==STOP: return FREEZE
	if signal_id==3: return SOON
	return SAFE

func chase_caption(v):
	return "快跑    越过操场白线" if v else "警报    原地别动"

func hud(u,g):
	var r=g.game
	var t=r.time_passed
	var a=r.peers[r.me]
	var sig=signal_at(t)
	var accent=cue_color(sig)
	u.text_on_screen(40,60,"06    /    铃停以后       %d / 3"%count(),22,LIT,0,g.level.heavy)
	if phase==WAIT:
		u.bar(546,24,508,52,Color("0e1a1ee0"))
		u.bar(546,24,508,2,Color("9c8258aa"))
		u.bar(546,74,508,2,Color("9c8258aa"))
		u.text_on_screen(800,59,"岭 川 市 第 七 中 学      /      课 间 操",21,LIT,.5,g.level.heavy)
	else:
		var caption=["","一    ·    走","二    ·    走","三    ·    准备停","木头人    ·    停步"][sig]
		var v=event(a,t)
		if fault_bits: caption=chase_caption(v)
		elif sample_zone(a)!=-1:
			if sig==STOP: caption="保持静止    ·    正在点名"
			elif sig!=3: caption="已到位    ·    等红灯"
		var remain=remains(t)
		var w=maxi(0,bell(t))
		var frac=remain/(SPAN[w%3]-WALK[w%3] if sig==STOP else WALK[w%3])
		var info="%.1f"%remain
		if fault_bits:
			var names=PackedStringArray()
			for i in 4:
				if fault_bits&(1<<i): names.append("P%d"%(i+1))
			info=" / ".join(names)
			frac=1.
			if v: info="%.1f m"%spots[a.slot].distance_to(stand(a))
		u.bar(566,24,468,62,Color("0e1a1ee6"))
		u.bar(566,24,468,1.5,Color("9c825888"))
		u.bar(566,84.5,468,1.5,Color("9c825888"))
		u.bar(566,24,4,62,accent)
		u.text_on_screen(586,62,caption,22,accent,0,g.level.heavy)
		u.text_on_screen(1016,62,info,20,LIT,1.,g.level.heavy)
		u.bar(580,75,438,3,Color("52605b"))
		u.bar(580,75,438*clampf(frac,0.,1.),3,accent)
		if marks!=0 and phase!=LEAVE:
			var ch=38+29*count()
			u.bar(38,108,236,ch,Color("0e1a1ed4"))
			u.bar(38,108,236,1.5,Color("9c825880"))
			u.bar(38,108+ch-1.5,236,1.5,Color("9c825880"))
			u.text_on_screen(55,134,"点名磁带    /    工号",18,LIT,0,g.level.heavy)
			var row=0
			for i in 3:
				if not marks&(1<<i): continue
				u.text_on_screen(56,163+row*29,ROOMS[i]+"      ·      "+serial(i),20,SAFE if i!=2 else SOON,0,u.mono)
				row+=1
	if not a.down and (fault(a,t) or (g.guidance and g.focus_id<0 and not fault_bits and sample_zone(a)<0)):
		var offset3=(guide(a)-a.p).rotated(Vector3.UP,-r.local_yaw)
		var d=Vector2(offset3.x,offset3.z)
		if d.length()>.48:
			var aim=d.normalized()
			var tip=Vector2(800,450)+aim*119.
			for j in [-1,1]:
				u.draw_line(tip,tip-aim.rotated(.61*j)*14,Color("071517"),5.5,true)
				u.draw_line(tip,tip-aim.rotated(.61*j)*14,LIT,2.5,true)

func map(u,g):
	var r=g.game
	u.bar(-1800,-1200,5000,3400,Color(.013,.019,.012,.71))
	u.bar(192,96,1232,731,Color("100f0aa7"))
	u.bar(183,83,1232,731,Color("e7dfc7"))
	u.draw_texture_rect(u.paper_grain,Rect2(183,83,1232,731),false,Color(.8,.76,.6,.11))
	for i in 20: u.draw_circle(Vector2(198,108+i*35),4.8,Color("615943"))
	u.letters(228,148,"06   /   岭川市第七中学    ·    点名表",32,u.INK,u.song)
	u.letters(1365,146,"北 ↑     两端楼梯连通       绿色为本人",20,u.SEAL,u.book,1.)
	u.bar(226,168,1146,2,u.SEAL)
	u.bar(226,173,1146,1,u.SEAL)
	for n in 2: draw_plan(u,g,n)
	u.stroke(226,574,1372,574,u.RULE)
	u.letters(231,615,"操场广播",23,u.SEAL,u.song)
	u.letters(230,652,"绿灯走，听到三就收脚。红灯能转头，不能走或跳。",19,u.INK,u.book)
	u.letters(230,685,"站在白圈里，保持静止到铃响。两人可以分头答到。",19,u.INK,u.book)
	u.letters(230,718,"被追的人退回操场白线。其他人动了也会被追。",19,u.INK,u.book)
	u.stroke(806,590,806,728,u.RULE)
	u.letters(842,615,"录音核对    /    工号",23,u.SEAL,u.song)
	for i in 3:
		var x=844+164*i
		u.letters(x,655,ROOMS[i]+" 室",19,u.INK,u.book)
		u.letters(x,701,serial(i) if marks&(1<<i) else "· · ·",27,u.SEAL if marks&(1<<i) else u.DIM,u.mono)
	u.letters(1369,734,Lore.margin(6),18,u.SEAL,u.pen,1.)
	u.bar(226,743,1146,1,u.INK)
	u.letters(229,784,task(r.time_passed,g.guidance),21,u.INK,u.song)
	u.letters(1369,784,"Tab 收起",20,u.INK,u.book,1.)
	if phase not in [WAIT,DONE]:
		var sig=signal_at(r.time_passed)
		var v=event(r.peers[r.me],r.time_passed)
		var text=chase_caption(v) if fault_bits else ["","一  ·  走","二  ·  走","三  ·  准备停","木头人  ·  停步"][sig]
		u.letters(795,539,text,21,u.SEAL if sig>=3 else u.INK,u.song,.5)

func draw_plan(u,g,n):
	var r=g.game
	var origin=Vector2(510+n*576,345)
	var scale=9.06
	var head="一 楼    /    操场" if n==0 else "二 楼    /    连廊"
	u.letters(origin.x,220,head,22,u.INK,u.song,.5)
	var x=origin.x-28.5*scale
	var y=origin.y-10.66*scale
	u.bar(x,y,57*scale,13.12*scale,Color("d7cdb4"))
	if n==0:
		u.bar(x,origin.y+2.46*scale,57*scale,14.84*scale,Color("dbd6b8"))
		u.bar(origin.x-27*scale,origin.y+WHITE*scale,54*scale,3,u.SEAL)
		u.letters(origin.x,origin.y+7.18*scale,"操场白线",18,u.SEAL,u.song,.5)
		u.bar(origin.x-12,origin.y+10.*scale,24,7,u.INK)
		u.bar(origin.x-3*scale,origin.y+14.8*scale,6*scale,2.4*scale,u.SEAL)
		u.letters(origin.x,origin.y+17.*scale,"校门",17,u.WHITE,u.song,.5)
	else:
		u.letters(origin.x,origin.y+9.3*scale,"203 的工号，会在楼下两间教室中出现。",19,u.DIM,u.book,.5)
		u.letters(origin.x,origin.y+13.1*scale,"只撤掉多出来的一次。",20,u.SEAL,u.pen,.5)
	for side in [-1,1]:
		var left=origin.x+side*25.5*scale-24
		u.bar(left,y+3,48,8.1*scale,Color("bcb498"))
		for j in 8: u.stroke(left+4,y+8+7*j,left+44,y+8+7*j,u.RULE)
		u.letters(left+24,origin.y-42,"梯",19,u.INK,u.song,.5)
	for i in 5:
		var cx=origin.x+ROW[i]*scale
		var id=0 if n==0 and i==0 else 1 if n==0 and i==4 else 2 if n==1 and i==2 else -1
		var marked=(id>=0 and bool(marks&(1<<id)))
		var next=(id>=0 and needed(id)) or (n==1 and i==4 and phase==REPLAY)
		var label=["101","阅览","值班","卫生","105"][i] if n==0 else ["201","202","203","204","广播"][i]
		u.bar(cx-4.36*scale,y+2,8.72*scale,8.40*scale,Color("aa5b44") if next else Color("679185") if marked else Color("f1ead6"))
		u.letters(cx,y+34,label,18,u.WHITE if next or marked else u.INK,u.song,.5)
		if id>=0 or (n==1 and i==4):
			u.letters(cx,y+60,serial(id) if marked else "○" if id>=0 else "205",17,u.WHITE if next or marked else u.DIM,u.mono,.5)
		for s in [-1,1]: u.bar(cx+s*3.07*scale-7,origin.y-2.*scale,14,5,u.INK)
	for peer in r.peers:
		var a=r.peers[peer]
		if int(a.alt>1.6)!=n: continue
		var pt=origin+Vector2(a.p.x,a.p.z)*scale
		var yaw=r.local_yaw if peer==r.me else a.yaw
		var tint=Color("185742") if peer==r.me and not a.down else u.SEAL
		u.draw_circle(pt,8,u.WHITE)
		u.draw_circle(pt,6.2,tint)
		u.draw_line(pt,pt+Vector2(-sin(yaw),-cos(yaw))*14,tint,3.,true)
		u.letters(pt.x+9,pt.y+16,"P"+str(a.slot+1),15,u.INK,u.mono)

