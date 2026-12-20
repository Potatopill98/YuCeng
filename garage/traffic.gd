extends RefCounted

# Host-owned route in metres. The last straight is reserved for departures.
const ROUTE = [
	Vector3(-27,0,15), Vector3(25,0,15), Vector3(25,0,1),
	Vector3(-24,0,1), Vector3(-24,0,-13), Vector3(25,0,-13)
]
const PUMP = Vector3(20,1.36,7)
const BOOTH = Vector3(-11,1.36,-19.6)
const EXIT = Vector3(11,1.36,-27.6)
const STARTS = [Vector3(0,0,24),Vector3(-1,0,24),Vector3(1,0,24),Vector3(0,0,25)]
const DRAIN = 0
const TOLL = 1
const LEAVING = 2
const CLEAR = 3
const OPEN_AT = 3.6
const ALERT = 1
const SECTORS = ["南横道  →","东侧车道  ↑","洗车间  ←","西侧车道  ↑","收费亭前  →","东侧车道  ↑","职工通道  ←","场外"]
var phase = DRAIN
var segment = 0
var position = ROUTE[0]
var heading = -PI/2
var speed = 0.
var rush_until = -1.
var footprints = -1.
var checkpoint = false
var exposed = {}
var horn_at = -10.
var cart_at = -1.
var last_call = -5.
var pursuit=preload("res://garage/pursuit.gd").new()

func spawn(slot):
	if checkpoint:
		return Vector3(-14+(slot%2)*1.2,0,-8.2+floori(slot/2.)*.8)
	return STARTS[slot]

func near(p,object):
	match object:
		0: return phase==DRAIN and p.distance_to(PUMP-Vector3.UP*PUMP.y)<2.25 and p.z>7.3
		3: return phase==TOLL and p.distance_to(BOOTH-Vector3.UP*BOOTH.y)<2.4 and p.z> -19.5
		4: return absf(p.x-11)<3. and p.z< -25.25
	return false

func action(r,id,object):
	if object==ALERT and phase!=CLEAR and r.time_passed-last_call>2.:
		last_call=r.time_passed
		var where=SECTORS[segment]
		if segment==5 and phase!=LEAVING: where="驶出收费区  →"
		r.notify("P%d 报车位    /    %s" % [r.peers[id].slot+1,where],"punch")
		return
	if not near(r.peers[id].p,object): return
	match object:
		0:
			phase=TOLL
			pursuit.begin(r,Vector3(12.9,0,5.))
			r.notify("泵已启动。水退了，地上有轮印。","motor",PUMP)
		3:
			phase=LEAVING
			pursuit.begin(r,Vector3(-14,0,-18.9))
			r.notify("窗后空了。小心收费亭左边！","relay",BOOTH)
		4:
			if phase!=CLEAR: return
			for a in r.peers.values():
				if a.down or not near(a.p,4):
					r.notify("请扶起队友，全员进入职工通道。","punch")
					return
			r.outcome=r.WON
			r.notify("离场凭条已打印。","print",EXIT)
		_:
			return
	r.sync_progress()

func direction():
	return Vector3.FORWARD.rotated(Vector3.UP,heading)

func warning(p):
	if speed<=0 or phase==CLEAR: return false
	if position.x< -21 and absf(position.x+24)<.1 and (p.z+6)*(position.z+6)<0: return false
	var d=direction()
	var offset=p-position
	var along=offset.dot(d)
	return along> -1. and along<18. and absf(offset.x*d.z-offset.z*d.x)<1.92

func simulate(r,dt):
	var t=r.time_passed
	if footprints<0 and t>OPEN_AT:
		var empty=true
		for a in r.peers.values():
			if a.p.z>22.25: empty=false
		if empty or t>=10.: footprints=t
	if phase==CLEAR: return
	if phase==TOLL and not checkpoint:
		for a in r.peers.values():
			if not a.down and a.p.z< -7.3:
				checkpoint=true
				pursuit.hide(r)
				r.sync_progress()
				r.notify("04 区已到达。收费亭里没有人。","chime")
				break
	# The ramp disappears into darkness. On patrol the vehicle returns via
	# the service road outside the playable perimeter, never across the booth.
	var dest
	if segment<5: dest=ROUTE[segment+1]
	elif segment==5: dest=Vector3(25,0,-23) if phase==LEAVING and position.x<=25. else Vector3(31,0,-13)
	elif segment==6: dest=Vector3(-30,0,-23)
	else:
		if t<rush_until: return
		position=ROUTE[0]
		segment=0
		dest=ROUTE[1]
	var d=(dest-position).normalized()
	heading=atan2(-d.x,-d.z)
	speed=0. if t<OPEN_AT+1.4 and not checkpoint else (10.8 if phase==LEAVING else 6.65)
	if t<rush_until: speed=9.4
	for id in r.peers:
		var a=r.peers[id]
		if a.down or a.grace>0 or not warning(a.p):
			exposed.erase(id)
			continue
		if not exposed.has(id):
			exposed[id]=t
			if t-horn_at>2.:
				horn_at=t
		if t-exposed[id]>.85 and phase!=LEAVING: rush_until=t+1.2
		if t-exposed[id]>.27 and (a.p-position).dot(d)<1.1:
			r.knock_down(a)
	position=position.move_toward(dest,speed*dt)
	if cart_at<0 and segment==0 and position.x>= -2.6: cart_at=t
	if position==dest:
		segment+=1
		if segment==6 and dest.x>30:
			segment=7
			rush_until=t+2.
			speed=0.
		elif segment==7:
			phase=CLEAR
			pursuit.hide(r)
			speed=0.
			r.sync_progress()
			r.notify("场内车辆 000。全员从北侧职工通道离开。","chime",EXIT)

func snapshot():
	return [position,heading,speed,footprints,horn_at,cart_at]

func receive(data):
	position=data[0]
	heading=data[1]
	speed=data[2]
	footprints=data[3]
	horn_at=data[4]
	cart_at=data[5]
