extends RefCounted

# The host times continuous poses and certifies each physical crossing.
# Clients receive a display mask; it is never proof of another client's walk.
enum { READY, WATCH, CROSS, RETREAT, EXIT }
enum { WEST, MIDDLE, EAST, BELL, CALL }
const STARTS=[Vector3(0,0,12.4),Vector3(-1.2,0,12.4),Vector3(1.2,0,12.4),Vector3(0,0,13.5)]
const POINTS=[Vector3(-9,1.4,-11),Vector3(0,1.4,-11),Vector3(9,1.4,-11),Vector3(3.541,1.38,9.902)]
const MARKS=["西 · 水塔","中 · 晾衣架","东 · 花架"]
const SAFE_Z=-5.18
const SHEET_FIRST=16
const SIDES=["西","中","东"]
const Annex=preload("res://office/annex.gd")
var crawl=preload("res://courtyard/crawl_path.gd").new()
const Pounce=preload("res://courtyard/linen_pounce.gd")
const SIZE=16
const SYMBOLS=["梅","兰","竹","菊"]
var clothes=[0,1,2,3]
var found=0
const TAGS=["047","407","074"]
var offset:int:
	get: return clothes.find(0)%3
var carrier=-1
var holder=-1
var delivered=false
var exposure=[0.,0.,0.]
# First reel teaches scale and posture. The last outline drifts across the print.
const POSES=[Vector3(-2.55,0,1.4),Vector3(2.7,1,-2.1),Vector3(3.45,0,4.6),Vector3(-3.7,1,-1.65),Vector3(0,0,2.9)]
var frames=0
var subject=-1
var posing_id=-1
var pose_at=-30.
var blink_id=-1

func pose(t:float)->Vector3:
	var p:Vector3=POSES[mini(frames,4)]
	if frames==4:p.x=2.9*sin((t-stamp)*.54)
	return p

static func project(p:Vector3,crouch:float)->Vector3:
	return Vector3(p.x*1.47,clampf(3.87+p.z*.293,2.35,5.46),crouch)

func matches(a,t:float)->bool:
	var goal=pose(t)
	return not a.down and not a.air and absf(a.p.x-goal.x)<.76 and absf(a.p.z-goal.z)<1.32 and absf(a.crouch-goal.y)<.27

func progress(t:float)->float:
	return clampf((t-pose_at)/DEVELOP,0.,1.) if subject>=0 else 0.

func eye(t:float)->float:
	if rear or round_idx==0 or phase not in [READY,CROSS,WATCH]:return 0.
	if phase==WATCH:return 1.
	var cycle=6.6 if phase==CROSS else 8.9
	var left=cycle-fposmod(maxf(0.,t-stamp),cycle)
	return clampf(1.-left/2.55,0.,1.)

func shooting(r):
	var now:float=r.time_passed
	if phase==WATCH:
		if now-caught_at<.84:return
		if r.peers.has(runner) and r.peers[runner].slot==victim:
			store_grab_retry(r,runner)
			r.knock_down(r.peers[runner],"")
		runner=-1
		victim=-1
		change(r,CROSS if frames==5 else READY)
		return
	if phase not in [READY,CROSS]:return
	if round_idx==1:
		var cycle=6.6 if phase==CROSS else 8.9
		var beat=floori((now-stamp)/cycle)
		if beat!=blink_id:
			blink_id=beat
			if beat>0:
				for id in r.peers:
					var a=r.peers[id]
					if a.down or a.grace>0. or (a.crouch>.54 and not a.air) or a.p.z<CURTAIN_Z:continue
					victim=a.slot
					runner=id
					caught_at=now
					a.fast=false
					subject=-1
					posing_id=-1
					change(r,WATCH)
					r.notify("它把 P%d 印在了底片上。下一次快门响前蹲下。"%(victim+1),"relay")
					return
	if phase!=READY:return
	var candidate=-1
	for id in r.peers:
		if matches(r.peers[id],now):
			candidate=id
			if posing_id==id:break
	if candidate!=posing_id:
		posing_id=candidate
		subject=r.peers[candidate].slot if candidate>=0 else -1
		pose_at=now
		r.sync_progress()
	if subject<0 or progress(now)<1.:return
	frames+=1
	subject=-1
	posing_id=-1
	if frames in [2,5]:
		marked=target
		change(r,CROSS)
		r.notify(("底片洗出来了。去" if frames==2 else "散场了。快去")+SIDES[target]+"门，穿过发亮的布。","chime",sheet_point(target))
	else:
		r.notify(["","第一张。下一张要蹲低。","","别让它拍到你站着。","最后一个影子在移动。"][frames],"chime")
		r.sync_progress()

var rear=false
func _init():
	clothes.shuffle()

func inside():
	return rear

func rear_spawn(slot):
	return Vector3(-1.5+slot,0,-15.45)

func move_group(r):
	for id in r.peers:
		var a=r.peers[id]
		a.p=rear_spawn(a.slot) if rear else STARTS[a.slot]
		a.stamina=1.
		a.fast=false
		r.bodies[id].reset(a,r.bodies[id].last_press)

# One physically intersected surface, and three visible clothesline channels.
const CURTAIN_Z=-7.53
const CURTAIN_HALF=1.46
const CLOTH_BOTTOM=.13
const CLOTH_TOP=2.54
const DEVELOP=.93
const WINDUP=3.15

func sheet_point(lane:int)->Vector3:
	return Vector3(POINTS[lane].x,1.49,CURTAIN_Z)

func approach_lane(p:Vector3)->int:
	var lane=clampi(roundi(p.x/9.)+1,0,2)
	if absf(p.x-POINTS[lane].x)<CURTAIN_HALF+.32 and p.z>CURTAIN_Z+.25 and p.z<CURTAIN_Z+2.20: return lane
	return -1

func gate_zone(p:Vector3,lane:int)->bool:
	return absf(p.x-POINTS[lane].x)<CURTAIN_HALF and p.z< -8.72 and p.z> -11.60

func sheet_focus(p:Vector3,from:Vector3,aim:Vector3)->int:
	if rear: return -1
	var lane=approach_lane(p)
	if lane>=0 and aim.dot((sheet_point(lane)-from).normalized())>.74: return SHEET_FIRST+lane
	return -1

static func physical_cut(before:Vector3,after:Vector3,alt:float)->int:
	if before.z<CURTAIN_Z or after.z>=CURTAIN_Z or before.distance_squared_to(after)>.64: return -1
	if alt>=CLOTH_TOP-.16: return -1
	var at=before.lerp(after,(CURTAIN_Z-before.z)/(after.z-before.z))
	var lane=clampi(roundi(at.x/9.)+1,0,2)
	return lane if absf(at.x-POINTS[lane].x)<CURTAIN_HALF-.035 else -1

func inspected(i:int)->bool:
	return i>=0 and i<3 and (found&(1<<i))!=0

func exposure_ratio(i:int)->float:
	if i<0 or i>=3: return 0.
	return 1. if inspected(i) else clampf(exposure[i],0.,1.)

func inspect(r,dt):
	# The other tags remain readable even after returning 047. Seeing the
	# spare patterns is optional evidence, never a prerequisite for its key.
	if carrier>=0:
		if r.peers.has(holder) and not r.peers[holder].down and r.peers[holder].slot==carrier and not r.peers[holder].fast and not r.peers[holder].air: return
		carrier=-1
		holder=-1
		r.notify("衣架响了一声。047 又挂回了原处。","relay")
		r.sync_progress()
		return
	for i in 3:
		if found&(1<<i): continue
		var lit=false
		for a in r.peers.values():
			if a.down or not a.lit or not Annex.close(a.p,1,6+i): continue
			var delta=Annex.point(1,6+i)-a.p-Vector3.UP*(1.598+a.alt-.47*a.crouch)
			var aim=Vector3.FORWARD.rotated(Vector3.RIGHT,a.pitch).rotated(Vector3.UP,a.yaw)
			if aim.dot(delta.normalized())>.9:
				lit=true
				break
		exposure[i]=minf(1.,exposure[i]+dt) if lit else maxf(0.,exposure[i]-dt*1.5)
		if exposure[i]>=1.:
			found|=1<<i
			r.notify("反光布显出了工号。"+record(i),"chime")
			r.sync_progress()

func record(i):
	return ["西架","北架","东架"][i]+"    "+TAGS[posmod(i-offset,3)]+"  "+SYMBOLS[clothes[i]]

func spare_mark():
	# A detail a player can check against all three reflective tags.
	# Whose garment it was, and who is upstairs, are left unresolved.
	return SYMBOLS[clothes[3]]

func done():
	return delivered

func room_action(r,id,obj):
	if obj==15:
		if not done() or not r.all_up() or victim>=0:
			r.notify("先扶起倒地的队员，再从南门返院。","relay")
			return
		rear=false
		clear_approach()
		round_idx=1
		move_group(r)
		target=(target+order)%3
		change(r,READY)
		r.notify("幕上多了一个人。它睁眼时，按住 Ctrl 蹲到快门响。","relay")
		return
	if not delivered:
		if obj==11:
			if holder!=id or r.peers[id].fast or r.peers[id].air:
				r.notify("请把 047 工装交到回收架。","punch")
				return
			delivered=true
			carrier=-1
			holder=-1
			r.notify("口袋里藏着第二卷底片和一把刻「"+spare_mark()+"」的钥匙。南门开了。","chime")
		elif not inspected(obj-6):
			r.notify("胸牌还看不清。用手电照住一秒，只取 047。","punch",Annex.point(1,obj))
			return
		elif obj-6!=offset:
			r.notify("这件是 "+TAGS[posmod(obj-6-offset,3)]+"，不是 047。留在原架。","punch",Annex.point(1,obj))
			return
		else:
			holder=id
			carrier=r.peers[id].slot
			r.notify("P%d 拿到了 047。衣服很滑，别跑跳。"%(carrier+1),"relay")
	r.sync_progress()

var phase=READY
var round_idx=0
var target=randi_range(0,2)
var stamp=-30.
var wrong=-1
var victim=-1
var caught_at=-30.

var marked=-1
var call_at=-30.
# Outdoors this field is a replicated four-seat display mask, not authority.
# Inside it still names the slot that opened the room. Never overwrite found.
var loop_slot=0
var crossed:Dictionary={}
var last_feet:Dictionary={}

var next_after_ghost=READY
var order=1 if randf()<.5 else 2
var runner=-1
# Local checkpoint record only; this never changes or enters the 16 wire fields.
var last_grab_retry:Array=[]

func pack():
	return [phase,round_idx,target,stamp,wrong,victim,caught_at,subject,marked,pose_at,loop_slot,clothes[0]+4*clothes[1]+16*clothes[2]+64*clothes[3],found,5 if delivered else carrier+1,frames,int(rear)]

static func valid(data):
	if data.size()!=SIZE: return false
	for i in SIZE:
		var n=data[i]
		if not (n is float or n is int) or not is_finite(n): return false
		if i not in [3,6,9] and n!=floorf(n): return false
	if data[11]<0 or data[11]>255 or data[12]<0 or data[12]>7 or data[13]<0 or data[13]>5 or (data[13] in [1,2,3,4] and (data[1]!=0 or not data[15])) or data[14]<0 or data[14]>5 or int(data[15]) not in [0,1]: return false
	# A malformed permutation must not change either the folded route or the
	# unmatched garment when a guest joins at the last crossing.
	var distinct=0
	var coat_index=0
	for k in 4:
		var symbol=(int(data[11])>>(2*k))&3
		distinct|=1<<symbol
		if symbol==0: coat_index=k%3
	if distinct!=15: return false
	# A partial, truthful mask is valid only if the revealed tag is 047.
	if data[13]>0 and (int(data[12])&(1<<coat_index))==0: return false
	if data[15] and data[0]!=READY: return false
	if data[0]<READY or data[0]>EXIT or data[1]<0 or data[1]>1 or data[2]<0 or data[2]>2: return false
	if data[0]==EXIT and data[14]!=5:return false
	if data[0]==READY and not data[15] and data[14]==(5 if data[1] else 2):return false
	if not data[15] and data[1]==0 and data[13]>0:return false
	if data[1]==1 and (data[13]!=5 or data[14]<2 or data[15]):return false
	if data[1]==0 and (data[14]>2 or (data[15] and data[14]!=2)):return false
	if data[7]>=0 and (data[15] or data[0]!=READY):return false
	if data[0]==WATCH and (data[1]!=1 or data[5]<0):return false
	if data[8]>=0 and data[14]!=(5 if data[1] else 2):return false
	if data[4]<-1 or data[4]>2 or data[5]<-1 or data[5]>3 or data[7]<-1 or data[7]>3: return false
	if data[8]!=-1 and data[8]!=data[2]: return false
	if data[10]<0 or data[10]>(3 if data[15] else 15): return false
	if data[15] and data[8]!=-1: return false
	if not data[15] and data[0] ==READY and (data[8]!=-1 or data[10]!=0): return false
	if data[0] in [CROSS,EXIT] and data[8]!=data[2]: return false
	if data[0]==RETREAT and (data[4]<0 or (data[4]==data[2] and data[8]!=-1) or (data[8]==-1 and data[10]!=0)): return false
	for i in [3,6,9]:
		if data[i]<-30. or data[i]>16777216.: return false
	return true

func unpack(data):
	if not valid(data): return
	phase=int(data[0])
	round_idx=int(data[1])
	target=int(data[2])
	stamp=data[3]
	wrong=int(data[4])
	victim=int(data[5])
	caught_at=data[6]
	subject=int(data[7])
	marked=int(data[8])
	pose_at=data[9]
	loop_slot=int(data[10])
	for i in 4: clothes[i]=(int(data[11])>>(2*i))&3
	found=int(data[12])
	delivered=data[13]==5
	carrier=-1 if delivered else int(data[13])-1
	frames=int(data[14])
	rear=bool(data[15])

func grab_live()->bool:
	return phase==RETREAT and wrong>=0 and victim>=0 and caught_at>=stamp

func trapped(a,_t):
	if rear:return a.slot==victim
	return victim==a.slot and (grab_live() or phase==WATCH)

func ghost_center(age:float)->Vector3:
	return Vector3(POINTS[wrong].x,0.,Pounce.center_z(age,CURTAIN_Z,SAFE_Z)) if wrong>=0 else Vector3.ZERO

func store_grab_retry(r,id:int)->void:
	if not r.online and r.internet==null and r.peers.size()==1 and id==r.me:
		last_grab_retry=[round_idx,target,order,clothes.duplicate(),found,delivered,frames,rear]

func take_grab_retry(r)->Array:
	if r.outcome!=r.LOST or r.online or r.internet!=null or r.peers.size()!=1 or not r.peers.has(r.me) or not r.peers[r.me].down:
		return []
	return last_grab_retry.duplicate(true)

func apply_grab_retry(row:Array)->void:
	round_idx=int(row[0])
	target=int(row[1])
	order=int(row[2])
	clothes=row[3]
	found=int(row[4])
	delivered=bool(row[5])
	frames=int(row[6])
	rear=row[7]
	stamp=0.
	if not rear and frames==(5 if round_idx else 2):
		phase=CROSS
		marked=target

func grab_retry_spawn(slot:int)->Vector3:
	if rear:return rear_spawn(slot)
	return STARTS[slot] if round_idx==0 else Vector3(-1.21+slot*.79,0.,3.84)

func sheet_text(lane:int)->String:
	if phase==RETREAT and wrong==lane: return "布在抬头。往南退到白线外。"
	if marked==lane:return "走进亮布，到门边按 E。"
	return "还没洗出这道门。退回放映场。"

func near(p,obj):
	if rear:
		if obj<6 or obj>15 or not Annex.close(p,1,obj): return false
		if done(): return obj==15
		return obj==11 if carrier>=0 else obj in [6,7,8]
	if obj==BELL: return p.distance_to(POINTS[BELL])<2.45
	if obj>=SHEET_FIRST and obj<SHEET_FIRST+3: return approach_lane(p)==obj-SHEET_FIRST
	if obj<0 or obj>=BELL or obj!=target or phase not in [CROSS,EXIT]: return false
	return gate_zone(p,obj)

func arrived(r)->bool:
	for id in r.peers:
		var a=r.peers[id]
		if a.down or not crossed.has(id) or not gate_zone(a.p,target): return false
	return r.peers.size()>0

func clear_approach():
	crossed.clear()
	last_feet.clear()
	loop_slot=0
	subject=-1
	posing_id=-1
	marked=-1
	runner=-1

func sync_crossings(r)->void:
	if rear: return
	var mask=0
	for id in crossed.keys():
		if not r.peers.has(id):
			crossed.erase(id)
		else:
			mask|=1<<r.peers[id].slot
	if mask!=loop_slot:
		loop_slot=mask
		r.sync_progress()

func send_back(r,id,lane:int)->void:
	var a=r.peers[id]
	a.p=Vector3(POINTS[lane].x+(float(a.slot)-1.5)*.17,0,SAFE_Z+.43)
	a.fast=false
	a.grace=maxf(a.grace,1.08)
	r.bodies[id].reset(a,r.bodies[id].last_press)
	last_feet[id]=a.p
	crossed.erase(id)

func start_ghost(r,id,lane:int)->void:
	if phase==RETREAT:
		# Other seats can retreat, but receive no passage proof.
		return
	crossed.erase(id)
	next_after_ghost=phase
	runner=id
	wrong=lane
	subject=-1
	posing_id=-1
	change(r,RETREAT)
	r.notify("布鼓起来了。转身，往白线外退。","relay",sheet_point(lane))

func finish_ghost(r)->void:
	var next=next_after_ghost
	victim=-1
	runner=-1
	change(r,next)

func handle_ghost(r,dt:float)->void:
	if phase!=RETREAT or not r.host: return
	if not r.peers.has(runner):
		finish_ghost(r)
		return
	var id:int=runner
	var a:Dictionary=r.peers[id]
	var age:float=r.time_passed-stamp
	if grab_live():
		if a.down:
			finish_ghost(r)
			return
		var hold:float=r.time_passed-caught_at
		if hold>=Pounce.FIRST_HOLD:
			store_grab_retry(r,id)
			r.knock_down(a,"")
			finish_ghost(r)
		return
	var lane_x:float=POINTS[wrong].x
	if a.down or a.p.z>=SAFE_Z or (a.p.z>CURTAIN_Z+.22 and absf(a.p.x-lane_x)>CURTAIN_HALF+.46):
		finish_ghost(r)
		r.notify("布扑了空。留在线外，重新用手电看针脚。","relay",sheet_point(wrong))
		return
	if a.grace<=0. and Pounce.touches(a.p,a.alt,age,dt,lane_x,CURTAIN_Z,SAFE_Z):
		# Only a live authoritative capsule in the moving sleeve's sweep
		# is grabbed. Solid returns/side fences can block the contact ray.
		var center:Vector3=ghost_center(age)
		if r.clear_line(a.p+Vector3.UP*(a.alt-.13),center):
			victim=a.slot
			caught_at=r.time_passed
			a.fast=false
			r.sync_progress()
			r.snapshot()
			return
	if age>=Pounce.WITHDRAW:
		finish_ghost(r)
		r.notify("布没有抓到人，垂下去了。","relay",sheet_point(wrong))

func task(t,help=false):
	if rear:
		if done(): return "回到南门，按 E 带全组出院"
		if carrier>=0:return "P%d 携带工装    /    步行送回中央衣架"%(carrier+1)
		if inspected(offset):return "%s架已认出 047    /    取下交回中央衣架"%["西","北","东"][offset]
		return "F 照胸牌一秒，步行送回 047。留意地面。" if help else "洗印室    /    用手电找 047 工装"
	if phase==RETREAT:return "布里有人    /    快退回白线！"
	if phase==EXIT:return "全员到了    /    E 转动 047 钥匙"
	if phase==WATCH:return "它拍到了一个人"
	if eye(t)>.04:return "快门要响了   /   按住 Ctrl 蹲下   %0.1f"%(2.55*(1.-eye(t)))
	if phase==CROSS:return ("散场" if round_idx else "洗印室")+"    /    全员穿过"+SIDES[target]+"边的亮布，门前按 E"
	if subject>=0:return "P%d 正在显影    /    %d%%"%[subject+1,int(progress(t)*100)]
	if help:return "前进缩小，后退放大   /   Ctrl 蹲下，保持一秒"
	return "借影   %d / 5    ·    "%frames+("按住 Ctrl，蹲进白色人形" if pose(t).y else "跟住移动的白影" if frames==4 else "走进光里，让影子填满白边")

func prompt(obj):
	if rear:
		if obj==15: return "带全员返回院口"
		if obj<9:
			var i=obj-6
			if inspected(i): return "取下 047 工装" if i==offset else "核对 "+TAGS[posmod(i-offset,3)]+" 胸牌"
			return "验衣须知  ·  手电照胸牌"
		return "挂回工装"
	if obj>=SHEET_FIRST and obj<SHEET_FIRST+3: return sheet_text(obj-SHEET_FIRST)
	if obj==BELL: return "重听放映须知"
	if obj>=0 and obj<BELL: return ("进总台  " if phase==EXIT else "穿过门洞  ")+MARKS[obj]
	return ""

func change(r,next):
	phase=next
	blink_id=-1
	stamp=r.time_passed
	r.sync_progress()
	r.snapshot()

func action(r,id,obj):
	if not r.host or r.outcome!=r.PLAY or not r.peers.has(id): return
	var a=r.peers[id]
	var t=r.time_passed
	if a.down or trapped(a,t) or phase==WATCH:return
	if rear:
		if near(a.p,obj): room_action(r,id,obj)
		return
	if obj>=SHEET_FIRST and obj<SHEET_FIRST+3:
		if near(a.p,obj): r.notify(sheet_text(obj-SHEET_FIRST),"",sheet_point(obj-SHEET_FIRST))
		return
	if obj==CALL or obj==BELL:
		if t-call_at<1.25: return
		if obj==BELL and not near(a.p,obj): return
		if obj==CALL and marked<0: return
		call_at=t
		r.notify(task(t,true),"relay",POINTS[BELL])
		return
	if not near(a.p,obj): return
	if not crossed.has(id):
		r.notify("得从院里亲自穿过这床被子，门才认你。","",POINTS[obj])
		return
	if phase==EXIT and t-stamp<.42: return
	if not arrived(r):
		r.notify("等全员亲自穿过这床，再到门洞下集合。","relay",POINTS[obj])
		return
	if phase==EXIT:
		r.outcome=r.WON
		r.notify("门里是总台。我们走到了玻璃后面。","chime")
		r.sync_progress()
		return
	if round_idx==1:
		change(r,EXIT)
		r.notify("从 047 工装口袋拿出的钥匙刻着「"+spare_mark()+"」。门牌上是同一个字。","chime",POINTS[obj])
		return
	# Keep the old room field an opener seat, not an outdoor mask.
	var opener:int=a.slot
	clear_approach()
	loop_slot=opener
	victim=-1
	caught_at=-30.
	wrong=-1
	rear=true
	move_group(r)
	change(r,READY)
	r.notify("工装里有底片。找到 047，别踩到地上的人。","relay")

func simulate(r,dt):
	if not r.host or r.outcome!=r.PLAY:return
	if rear:
		crawl.check(self,r)
		if victim<0:inspect(r,dt)
		return
	shooting(r)
	if r.outcome!=r.PLAY:return
	for id in last_feet.keys():
		if not r.peers.has(id): last_feet.erase(id)
	for id in r.peers:
		var a=r.peers[id]
		var p:Vector3=a.p
		if p.z>=CURTAIN_Z or a.down: crossed.erase(id)
		if not last_feet.has(id):
			last_feet[id]=p
			continue
		var prev:Vector3=last_feet[id]
		last_feet[id]=p
		if a.down or (phase==RETREAT and id==runner): continue
		# Doors use ID authority, not this replicated slot display. Steps
		# from a newly created, teleported or reused slot cannot get credit.
		if prev.z>=CURTAIN_Z and p.z<CURTAIN_Z:
			var lane=physical_cut(prev,p,a.alt)
			if lane<0:
				var nearby=clampi(roundi(p.x/9.)+1,0,2)
				send_back(r,id,nearby)
				r.notify("夹布架过不去。沿架找到真正的一床。","",sheet_point(nearby))
				r.snapshot()
			elif lane==marked and (phase in [CROSS,EXIT,WATCH] or (phase==RETREAT and next_after_ghost in [CROSS,EXIT])):
				crossed[id]=true
				r.notify("P%d 从两道直缝中间穿过去了。"%(a.slot+1),"relay",sheet_point(lane))
			elif phase!=WATCH:
				start_ghost(r,id,lane)
	handle_ghost(r,dt)
	sync_crossings(r)
