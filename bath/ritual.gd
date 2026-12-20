extends RefCounted

# All timers run on the room clock. Events use slot numbers, not transport IDs.
const STARTS=[Vector3(0,0,12),Vector3(-1.1,0,12),Vector3(1.1,0,12),Vector3(0,0,13)]
const MIRRORS=[Vector3(0,1.69,-10),Vector3(-6,1.69,-10),Vector3(6,1.69,-10)]
const NAMES=["中间","西侧","东侧"]
const MARKS=["○","△","×"]
const LOCKER=Vector3(-4,1.41,10.4)
const EXIT=Vector3(0,1.4,14.65)
const MIRROR=0
const ROPE=1
const STALL=2
const CABINET=3
const GATE=4
const READ=1.78
const PALM=2.66
const LIMIT=3.62
var stage=0
var history=0
var released=0

func stamp(i):
	return (history>>(i*2))&3

func log_text():
	var marks=""
	for i in mini(stage,3): marks+="  "+MARKS[stamp(i)]
	return marks

func drain(p,index):
	if index<0 or index>=3: return false
	var d=p-(MIRRORS[index]+Vector3(2.28,0,.21))
	return absf(d.x)<1.7 and d.z>0. and d.z<2.55

var answer=randi_range(0,2)
var pressure=0.
var revealed=false
var wiping=-1
var failed=0
var attack_at=-10.
var victim=-1
var steam_at=-10.
var returned=false
var barred=false
var opened=-1
var opened_at=-10.

func pack():
	return [stage,answer,pressure,int(revealed),wiping,failed,attack_at,victim,steam_at,opened,opened_at,history,released]

func unpack(data):
	stage=int(data[0])
	answer=int(data[1])
	pressure=data[2]
	revealed=bool(data[3])
	wiping=int(data[4])
	failed=int(data[5])
	attack_at=data[6]
	victim=int(data[7])
	steam_at=data[8]
	opened=int(data[9])
	opened_at=data[10]
	history=int(data[11])
	released=int(data[12])

func point(obj,index=0):
	match obj:
		MIRROR: return MIRRORS[mini(stage,2)]
		ROPE: return MIRRORS[index if stage==3 else mini(stage,2)]+Vector3(2.28,-.22,.21)
		STALL: return Vector3((index-1)*4.6,1.41,3.52)
		CABINET: return LOCKER
		GATE: return EXIT
	return Vector3.ZERO

func near(p,obj,index=0):
	if obj==ROPE and stage==3: return released<3 and drain(p,index)
	if obj==STALL and (index<0 or index>2): return false
	var d=p-point(obj,index)
	match obj:
		MIRROR: return stage<3 and absf(d.x)<1.82 and d.z>.1 and d.z<2.52
		ROPE: return stage<3 and absf(d.x)<1.75 and d.z>.0 and d.z<2.55
		STALL: return stage<3 and absf(d.x)<1.27 and d.z<0. and d.z> -2.12
		CABINET: return stage==3 and absf(d.x)<1.52 and d.z>0. and d.z<2.25
		GATE: return stage==4 and absf(d.x)<2.55 and d.z> -2.15
	return false

func caught(a,now):
	return a.slot==victim and now-attack_at<1.21

func steam(r):
	pressure=0.
	wiping=-1
	steam_at=r.time_passed
	barred=true

func action(r,id,obj,value):
	var a=r.peers[id]
	if caught(a,r.time_passed): return
	if not near(a.p,obj,value) and not (obj==ROPE and near(a.p,MIRROR)): return
	match obj:
		ROPE:
			if stage==3:
				if value==stamp(2-released):
					released+=1
					r.notify("047 的锁开了。" if released==3 else "阀门已复位    %d / 3"%released,"chime")
				else:
					released=0
					r.notify("水倒灌了。检修牌写着「最后一间先排」。","motor")
				steam_at=r.time_passed
				r.sync_progress()
				return
			if pressure<=0.: return
			steam(r)
			r.notify("蒸汽盖住了玻璃。","relay")
		STALL:
			if not revealed:
				r.notify("插销锈死了。先去擦亮着灯的镜子。","punch")
				return
			if value!=answer:
				failed|=1<<value
				victim=a.slot
				attack_at=r.time_passed
				steam(r)
				r.knock_down(a)
			else:
				history|=value<<(2*stage)
				opened=value
				opened_at=r.time_passed
				stage+=1
				answer=(answer+randi_range(1,2))%3
				revealed=false
				failed=0
				steam(r)
				r.notify("钥匙锈住了。镜下的三根蒸汽绳还在滴水。" if stage==3 else "水管响了。下一面镜灯亮起来了。","chime")
		CABINET:
			if released!=3:
				r.notify("047    /    排汽不足。最后开的隔间先排。","punch")
				return
			if a.lit: r.collect(16,"柜门背面，第三联写着「镜子那头也有人值班」。")
			# Same replicated door clock as the stalls. No stall reopens with 047.
			opened=-1
			opened_at=r.time_passed
			stage=4
			r.notify("从 047 号柜里取出一张潮湿的 04 线车票。","print")
		GATE:
			for other in r.peers.values():
				if other.down or not near(other.p,GATE) or caught(other,r.time_passed):
					r.notify("等所有人到南侧换乘门前。","punch")
					return
			r.outcome=r.WON
			r.notify("末班车即将进站。","chime")
		_: return
	r.sync_progress()
	r.snapshot()

func simulate(r,dt):
	var now=r.time_passed
	if stage>=3: return
	var id_wiping=-1
	for id in r.peers:
		var a=r.peers[id]
		var cmd=r.controls[id]
		if a.down or cmd.size()<7 or not cmd[6] or now-cmd[4]>.33 or caught(a,now): continue
		if not near(a.p,MIRROR): continue
		var look=Vector3.FORWARD.rotated(Vector3.RIGHT,a.pitch).rotated(Vector3.UP,a.yaw)
		if look.dot((point(MIRROR)-a.p-Vector3.UP*(1.598+a.get("alt",0.)-.47*a.get("crouch",0.))).normalized())<.64: continue
		id_wiping=id
		break
	if id_wiping<0:
		barred=false
		wiping=-1
		return
	if barred or now-steam_at<.83: return
	wiping=r.peers[id_wiping].slot
	pressure+=dt*(1.+stage*.145)
	if pressure>=READ and not revealed:
		revealed=true
		r.sync_progress()
	if pressure>=LIMIT:
		victim=wiping
		attack_at=now
		r.knock_down(r.peers[id_wiping])
		revealed=false
		steam(r)
		r.snapshot()
		r.sync_progress()
