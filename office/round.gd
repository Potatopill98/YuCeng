extends Node3D

# Simulation is authoritative on the host. Clients send controls, never transforms.
const L = preload("res://office/level.gd")
const Internet = preload("res://office/internet.gd")
const Traffic = preload("res://garage/traffic.gd")
const Ritual=preload("res://bath/ritual.gd")
const Service=preload("res://rail/service.gd")
var courtyard=false
var early=false
var in_school=false
var in_runout=false
var runout
var runout_epoch=0
var runout_received_clock=-1.
const LAN_PROTOCOL=1902
const LAN_PHONE_CAP=19107
const LAN_PHONE_PROBE=Vector3(0.,107.,1901.)
const LAN_PHONE_GRACE_MS=2100
var lan_phone_pending={}
var lan_phone_seats={}
var school
var yard
var shift
const YARD_PATH="res://courtyard/service.gd"
const EARLY_PATH="res://early_shift/service.gd"
const SCHOOL_PATH="res://school/service.gd"
const RUNOUT_PATH="res://runout/service.gd"

func late_floor():
	return 4 if in_runout else 3 if in_school else 2 if early else 1 if courtyard else 0

func late_rules():
	return runout if in_runout else school if in_school else shift if early else yard

func late_path(floor:int) -> String:
	match floor:
		1: return YARD_PATH
		2: return EARLY_PATH
		3: return SCHOOL_PATH
		4: return RUNOUT_PATH
	return ""

func set_late_floor(floor:int, fresh:bool=false):
	in_runout=floor==4
	in_school=floor==3
	early=floor==2
	courtyard=floor==1
	if courtyard and (fresh or not yard): yard=load(YARD_PATH).new()
	if early and (fresh or not shift):
		shift=load(EARLY_PATH).new()
		if internet: shift.use_legacy_public_rules()
	if in_school and (fresh or not school): school=load(SCHOOL_PATH).new()
	if in_runout and (fresh or not runout):
		runout=load(RUNOUT_PATH).new()
		if host: runout_epoch+=1

func late_snapshot():
	return late_rules().pack() if late_floor()>0 else []

var rail=false
var service=Service.new()
var bath=false
var ritual=Ritual.new()
var local_wipe=false
var garage = false
var traffic = Traffic.new()
var internet
const RoomRoute=preload("res://office/room_route.gd")
const LanStream=preload("res://office/lan_stream.gd")
const PORT = RoomRoute.PORT
var lan_route:=""
const PLAY = 0
const LOST = 1
const WON = 2
const DESK = 3
const LIFT = 4
const HELP = 5
var carbon=0
func collect(bit,line):
	if carbon&bit: return
	carbon|=bit
	notify(line,"print")
	sync_progress()

func copies():
	return int(bool(carbon&1))+int((carbon&14)==14)+int(bool(carbon&16))

const PATROL = [Vector3(-11,0,-6),Vector3(-13,0,1),Vector3(-2,0,0),Vector3(6,0,-1),Vector3(14,0,1),Vector3(6,0,-8),Vector3(0,0,-12),Vector3(0,0,-1)]
signal announced(message,clip,location)
signal interrupted(message)
signal changed
var level
var online = false
var host = true
var ready_to_play = false
var me = 1
var peers = {}
var bodies = {}
var peer_contacts=preload("res://office/peer_collision.gd").new()
var controls = {}
var time_passed = 0.
var tick = 0.
var outcome = PLAY
var chosen = []
var code = 0
var reported = false
var noise_count = 0
var keeper_pos = PATROL[0]
var keeper_heading = 0.
var path = PackedVector2Array()
var patrol_idx = 0
var wait_left = 0.
var rush = 0.
# Timestamps use the same simulation clock for the host and joining players.
var awake_at = -1.
var alarm_until = -1.
var check_threat = 0.
var sound_target = false
var listen_delay = 0.
var playing = false
var local_axis = Vector2.ZERO
var local_yaw = 0.
var local_pitch = 0.
const Motion=preload("res://office/motion.gd")
var net_motion=preload("res://player/network_motion.gd").new()
var predicted_body
var predicted_state={}
var motion_view={}
var motion_round=[]
var sent_sequence=0
var local_sneak=false
var local_jump=0
var local_fast = false
var local_lit = false
var action_queue = []
var room_port = PORT
var connect_wait = 0.
var is_local = false

func _ready():
	multiplayer.peer_connected.connect(_announce_room)
	multiplayer.peer_packet.connect(_route_packet)
	multiplayer.peer_disconnected.connect(_left)
	multiplayer.connected_to_server.connect(_joined)
	multiplayer.server_disconnected.connect(_dropped)
	multiplayer.connection_failed.connect(_dropped)

func start(mode,address="",public_room=false):
	lan_route=""
	host = mode!=2
	online = mode!=0
	if online and public_room:
		internet=Internet.new()
		var result=internet.start(host,address)
		if result!=OK:
			internet.close()
			internet=null
			return result
		# The selected floor precedes Round.start; lock public before first poll.
		if early and shift: shift.use_legacy_public_rules()
		playing=true
		me=1 if host else 0
		return OK
	if online:
		# Every packet is host ↔ client. There is no peer-to-peer traffic to relay.
		multiplayer.server_relay = false
		var socket = ENetMultiplayerPeer.new()
		if is_local: socket.set_bind_ip("127.0.0.1")
		# A one-way UDP attempt can leave an unconfirmed handshake behind.
		# Reserve transport space for retries. Only three guests can register.
		var err = socket.create_server(room_port,LanStream.TRANSPORT_CAP) if host else socket.create_client(address,room_port)
		if err!=OK: return err
		if room_port==PORT:LanStream.attach(socket,host,address,0,is_local)
		multiplayer.multiplayer_peer = socket
		me = multiplayer.get_unique_id()
	playing = true
	if host:
		code = randi()%2
		add_player(1)
		ready_to_play = true
		changed.emit()
	else: connect_wait = 9.
	return OK

func _exit_tree():
	if internet: internet.close()

func shutdown():
	net_motion.reset()
	motion_round.clear()
	motion_view={}
	if is_instance_valid(predicted_body):
		predicted_body.queue_free()
		predicted_body=null
	if host and online: peer_contacts.clear(bodies)
	lan_phone_pending.clear()
	lan_phone_seats.clear()
	local_jump=0
	local_sneak=false
	if internet:
		internet.close()
		internet=null
	playing = false
	ready_to_play = false
	if online and multiplayer.multiplayer_peer!=null:
		LanStream.stop(multiplayer.multiplayer_peer)
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()

func _joined():
	if playing and not host:
		me = multiplayer.get_unique_id()

func _announce_room(id):
	if host and online and not internet:
		if peers.size()>=4:
			multiplayer.multiplayer_peer.disconnect_peer(id)
			return
		RoomRoute.announce(multiplayer,id,RoomRoute.ROUND)

func _route_packet(sender,data):
	if host or not online or internet or not playing or ready_to_play or lan_route!="":return
	lan_route=RoomRoute.announced(sender,data)
	if lan_route==RoomRoute.ROUND:register.rpc_id(1,LAN_PROTOCOL)

# When the next lobby takes over, closing the previous server is expected.
var next_duty:=false
var shift_acks:Dictionary={}
var shift_announced:=false

@rpc("authority","call_remote","reliable")
func next_shift():
	if not host and online and not internet and in_runout and outcome==WON:
		next_duty=true
		confirm_shift.rpc_id(1)

@rpc("any_peer","call_remote","reliable")
func confirm_shift():
	if not (host and shift_announced and online and not internet and in_runout and outcome==WON):return
	var sender:=multiplayer.get_remote_sender_id()
	if sender!=me and peers.has(sender):shift_acks[sender]=true

func _dropped():
	if playing and not host and not next_duty:
		playing = false
		interrupted.emit("房主已离开或局域网连接中断。" if ready_to_play else "局域网未连通，请核对房主 IP 或全队改公网")

@rpc("any_peer","call_remote","reliable")
func register(protocol:int=0):
	if not host or not online or internet: return
	var id = multiplayer.get_remote_sender_id()
	if id<=1: return
	if protocol==LAN_PHONE_CAP:
		if not lan_phone_pending.has(id) or Time.get_ticks_msec()>lan_phone_pending[id]: return
		lan_phone_pending.erase(id)
		if not peers.has(id) and peers.size()>=4:
			multiplayer.multiplayer_peer.disconnect_peer(id)
			return
		lan_phone_seats[id]=true
		if not peers.has(id): _accept_lan_seat(id)
		return
	if peers.has(id) or lan_phone_pending.has(id):return
	if peers.size()>=4:
		multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	if protocol!=LAN_PROTOCOL:
		multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	if not _new_phone_floor(): _accept_lan_seat(id)
	if _phone_build():
		# Silent on original clients; existing authority RPC, no new RPC symbol.
		lan_phone_pending[id]=Time.get_ticks_msec()+LAN_PHONE_GRACE_MS
		announce.rpc_id(id,"","",LAN_PHONE_PROBE)

func _accept_lan_seat(id):
	add_player(id)
	sync_progress()
	snapshot()
	notify("P%d 已加入值班组" % (peers[id].slot+1),"chime")

func _phone_build():
	return load(EARLY_PATH).uses_phone_rules()

func _new_phone_floor():
	return early and shift!=null and shift.phone!=null

func _poll_phone_lan_gate():
	var now=Time.get_ticks_msec()
	for id in lan_phone_pending.keys():
		if now<=lan_phone_pending[id]: continue
		lan_phone_pending.erase(id)
		if peers.has(id): continue
		if id in multiplayer.get_peers(): multiplayer.multiplayer_peer.disconnect_peer(id)
		announce("第6关未接纳一名旧版队员；请双方更新后加入。","punch",Vector3.ZERO)

func phone_handoff_notice() -> String:
	if not host or not online or not courtyard or outcome!=WON or not _phone_build(): return ""
	if internet: return "" # existing public campaign always uses legacy rules
	for id in peers:
		if id==me or lan_phone_seats.has(id): continue
		return "队友更新后，再进入第6关。"
	return ""

func _hold_new_phone_handoff():
	var reason=phone_handoff_notice()
	if reason.is_empty(): return false
	announce(reason,"punch",Vector3.ZERO)
	return true

func add_player(id):
	var used = []
	for a in peers.values(): used.append(a.slot)
	var slot = 0
	while slot in used: slot+=1
	var body = Motion.new()
	add_child(body)
	body.position = spawn_point(slot)
	bodies[id] = body
	peers[id] = {slot=slot,p=body.position,alt=0.,air=false,crouch=0.,yaw=0.,pitch=0.,lit=false,down=false,fast=false,stamina=1.,grace=2.5}
	controls[id] = [Vector2.ZERO,0.,false,false,time_passed,0.,false,false,0]

func _left(id):
	lan_phone_pending.erase(id)
	lan_phone_seats.erase(id)
	if not playing or not host or not peers.has(id): return
	var tag = peers[id].slot+1
	if online: peer_contacts.remove_member(id,bodies[id])
	bodies[id].queue_free()
	bodies.erase(id)
	peers.erase(id)
	controls.erase(id)
	if not chosen.is_empty() and peers.size()==1: reported = true
	# Finish polling all disconnects before broadcasting to remaining peers.
	finish_leave.call_deferred(tag)

func finish_leave(tag):
	if not playing: return
	check_loss()
	sync_progress()
	notify("P%d 已离开值班组" % tag,"chime")

func spawn_point(slot):
	if courtyard and yard.inside(): return yard.rear_spawn(slot)
	if late_floor()>0: return late_rules().STARTS[slot]
	if rail: return Service.STARTS[slot]
	if bath: return Ritual.STARTS[slot]
	return traffic.spawn(slot) if garage else L.STARTS[slot]

func active():
	return ready_to_play and outcome==PLAY and peers.has(me) and not peers[me].down and not (bath and ritual.caught(peers[me],time_passed)) and not (rail and service.trapped(peers[me],time_passed)) and not (late_floor()>0 and late_rules().trapped(peers[me],time_passed))

func near(id,object):
	return near_position(peers[id].p,object)

func near_position(p,object):
	if late_floor()>0: return late_rules().near(p,object)
	if rail: return service.near(p,object)
	if bath: return ritual.near(p,object)
	if garage: return traffic.near(p,object)
	if object==DESK: return p.distance_to(Vector3(0,0,7.75))<2.68 and p.z>8.35
	if object==LIFT: return p.z>12.45 and abs(p.x)<2.
	if object>=0 and object<3:
		var panel = L.PANELS[object]
		return Vector2(p.x-panel.x,p.z-panel.z).length()<2.37
	return false

func clear_line(a,b):
	var q = PhysicsRayQueryParameters3D.create(a+Vector3.UP,b+Vector3.UP,1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()

const FALL_DURATION=1.55
var wipe_at=-1.

func rescue_ready(id):
	return peers.has(id) and peers[id].down and time_passed-peers[id].get("fell_at",-10.)>=FALL_DURATION

func revivable(id,other,view=null):
	if in_runout or id==other or not peers.has(id) or peers[id].down or not rescue_ready(other): return false
	var a=peers[id] if host or view==null else view
	var b=peers[other]
	var start=a.p+Vector3.UP*a.alt
	var end=b.p+Vector3.UP*b.alt
	var d=b.p-a.p
	if absf(a.alt-b.alt)>1.16 or start.distance_to(end)>2.35: return false
	return (d.length()<.52 or Vector3.FORWARD.rotated(Vector3.UP,a.yaw).dot(d.normalized())>.35) and clear_line(start,end)

func knock_down(a,clip="lost"):
	if a.down or in_runout or outcome!=PLAY: return
	a.fell_at=time_passed
	a.down=true
	a.fast=false
	a.lit=false
	check_loss()
	snapshot()
	notify("P%d 倒地。靠近并面向队友按 E 扶起。"%(a.slot+1) if wipe_at<0. else "无人应答。",clip)

func all_up():
	for a in peers.values():
		if a.down: return false
	return true

func use(object,value=-1):
	if not active(): return
	if host: action_queue.append([me,object,value])
	elif internet: internet.wire.queue_action(object,value)
	else: request.rpc_id(1,object,value)

@rpc("any_peer","call_remote","reliable")
func request(object:int,value:int):
	if host and online and action_queue.size()<24:
		action_queue.append([multiplayer.get_remote_sender_id(),object,value])

func apply_action(id,object,value):
	if not peers.has(id) or peers[id].down or outcome!=PLAY: return
	if object==HELP:
		if not revivable(id,value): return
		peers[value].down = false
		if garage: peers[value].marked=false
		peers[value].fell_at=-10.
		peers[value].stamina=1.
		wipe_at=-1.
		peers[value].grace = 3.
		snapshot()
		notify("已扶起 P%d，立即离开这里。" % (peers[value].slot+1),"print")
		return
	if late_floor()>0:
		if object>=0 and object<=32 and object!=HELP and not late_rules().trapped(peers[id],time_passed): late_rules().action(self,id,object)
		return
	if rail:
		service.action(self,id,object)
		return
	if bath:
		ritual.action(self,id,object,value)
		return
	if object in [6,7,8]:
		var a=peers[id]
		if garage:
			var i=object-6
			var file=preload("res://garage/level.gd").FILES[i][0]
			if (a.p+Vector3.UP*1.48).distance_to(file)<2.08:
				collect(2<<i,"三张凭条拼出第二联。车上坐的是前一班。" if (carbon|(2<<i))&14==14 else "存根上的复写纸少了一角。")
		elif object==6 and chosen.size()==3 and near(id,0) and a.lit:
			collect(1,"复写联一    /    A 区还留着一个人。他先你一分钟签退。")
		return
	if garage:
		traffic.action(self,id,object)
		return
	if not near(id,object): return
	if object==DESK:
		if chosen.size()>=3: return
		reported = true
		sync_progress()
		notify("总台来电     %s 区    %s     %s" % [L.LETTERS[chosen.size()],L.MARKS[code],L.SECTORS[chosen.size()]],"phone",L.BOARD)
	elif object==LIFT:
		if chosen.size()!=3: return
		for other in peers:
			if peers[other].down or not near(other,LIFT):
				notify("电梯在等人。请扶起队友，全员到电梯前集合。","punch")
				return
		outcome = WON
		sync_progress()
		notify("电梯下行","chime")
	elif object==chosen.size() and value in [0,1]:
		if not reported:
			notify("总台尚未报灯位，请在总台按 E。","punch")
			return
		noise_count += 1
		if noise_count==1: awake_at = time_passed
		if value!=code:
			rush = 5.5
			seek(peers[id].p)
			notify("跳闸！值夜人听到了。换另一边。","motor",L.PANELS[object])
			return
		chosen.append(value)
		code = randi()%2
		reported = peers.size()==1
		seek(peers[id].p)
		sync_progress()
		var msg = "电梯里已有一人。A 区复写联遇光显字。"
		if chosen.size()<3:
			msg = "脚步声近了。"+("下一区："+L.LETTERS[chosen.size()]+"  "+L.MARKS[code] if reported else "请总台按 E 报下一灯位。")
		notify(msg,"motor",L.PANELS[object])

func notify(message,clip,location=Vector3.ZERO):
	announce(message,clip,location)
	if internet: internet.notify(message,clip,location)
	elif online and peers.size()>1:
		if _new_phone_floor():
			for id in peers:
				if id!=me: announce.rpc_id(id,message,clip,location)
		else:
			announce.rpc(message,clip,location)

@rpc("authority","call_remote","reliable")
func announce(message:String,clip:String,location:Vector3):
	if not host and online and not internet and message=="" and clip=="" and location==LAN_PHONE_PROBE:
		if _phone_build(): register.rpc_id(1,LAN_PHONE_CAP)
		return
	announced.emit(message,clip,location)

func sync_progress():
	changed.emit()
	# Send the player's crossing position with the alarm change. The next
	# periodic ENet transform may otherwise lag behind the all-clear.
	if in_school and online and not internet and peers.size()>1: snapshot()
	if internet: snapshot()
	elif online and peers.size()>1:
		if _new_phone_floor():
			for id in peers:
				if id!=me: progress.rpc_id(id,chosen,code,reported,outcome,noise_count,garage,traffic.phase,traffic.checkpoint,bath,[],[],late_floor(),late_snapshot(),carbon,0,-1.)
		else:
			progress.rpc(chosen,code,reported,outcome,noise_count,garage,traffic.phase,traffic.checkpoint,bath,ritual.pack() if bath else [],service.pack() if rail else [],late_floor(),late_snapshot(),carbon,runout_epoch if in_runout else 0,time_passed if in_runout else -1.)

@rpc("authority","call_remote","reliable")
func progress(values:Array,next:int,shared:bool,result:int,noises:int,parking:bool=false,phase:int=0,saved:bool=false,wash:bool=false,water:Array=[],train:Array=[],extension:int=0,late:Array=[],copies_mask:int=0,escape_epoch:int=0,escape_clock:float=-1.):
	if not internet:
		carbon=copies_mask
		if extension==4:
			if escape_epoch<runout_epoch or not is_finite(escape_clock): return
			if escape_epoch>runout_epoch:
				runout_epoch=escape_epoch
				runout_received_clock=-1.
				time_passed=0.
				set_late_floor(extension,true)
	set_late_floor(extension)
	if extension>0 and not late.is_empty():
		if extension!=4 or internet or escape_clock>=runout_received_clock:
			late_rules().unpack(late)
			if extension==4: runout_received_clock=maxf(runout_received_clock,escape_clock)
	rail=not train.is_empty()
	if rail: service.unpack(train)
	bath=wash
	if wash: ritual.unpack(water)
	garage=parking
	traffic.phase=phase
	traffic.checkpoint=saved
	chosen = values
	code = next
	reported = shared
	outcome = result
	noise_count = noises
	changed.emit()

# ENet peer IDs remain full-width integers. Omit repeated field names in
# high-frequency updates to fit four players and the current floor in one packet.
const STATE_FIELDS=["slot","p","alt","air","crouch","yaw","pitch","lit","down","fast","stamina","grace","marked","fell_at"]

func snapshot():
	if internet: internet.snapshot(self)
	# Station events travel on the reliable progress channel. Only the
	# inspector transform and time vary between events.
	elif online and peers.size()>1:
		var frame={}
		for id in peers:
			var fields=[]
			for key in STATE_FIELDS: fields.append(peers[id].get(key,-10. if key=="fell_at" else false))
			frame[id]=fields
		# The high bits of the LAN jump argument opt into an execution echo.
		# Only the requesting guest gets a longer self row. Old guests still
		# receive exactly STATE_FIELDS, including in a mixed room.
		# Geometry events are reliable; chase transform travels with
		# current positions and is ignored until the same epoch loads.
		var phone=_new_phone_floor()
		var car=traffic.snapshot() if garage else []
		var wash=ritual.pack() if bath else []
		var late=late_snapshot() if in_runout or in_school else []
		for id in peers:
			if id==me:continue
			var echo=peers[id].get("motion_ack",0)
			if echo:frame[id].append(echo)
			if phone:receive_lan.rpc_id(id,frame,keeper_pos,keeper_heading,time_passed,awake_at,alarm_until,[],[],0,[])
			else:receive_lan.rpc_id(id,frame,keeper_pos,keeper_heading,time_passed,awake_at,alarm_until,car,wash,runout_epoch if in_runout else 0,late)
			if echo:frame[id].pop_back()

@rpc("authority","call_remote","unreliable_ordered")
func receive_lan(frame:Dictionary,kp:Vector3,angle:float,elapsed:float,woke:float,until:float,vehicle:Array,water:Array,escape_epoch:int=0,escape:Array=[]):
	if in_runout:
		if escape_epoch!=runout_epoch or not runout.valid(escape): return
	elif in_school:
		if escape_epoch!=0 or not school.valid(escape): return
		school.unpack(escape)
	elif escape_epoch!=0:
		return
	var states={}
	for id in frame:
		var row=frame[id]
		var player={}
		if id==me and row.size()==STATE_FIELDS.size()+1 and row[-1] is int:
			player.motion_ack=row[-1]
		elif row.size()!=STATE_FIELDS.size():return
		for i in STATE_FIELDS.size(): player[STATE_FIELDS[i]]=row[i]
		states[id]=player
	if in_runout:
		# Do not apply an older high-frequency transform on top of a
		# newer reliable gameplay event. Phase/roster and flap clocks are
		# discrete as well as present in the self-contained snapshot.
		if elapsed<maxf(time_passed,runout_received_clock) or escape[1]<runout.phase: return
		runout.unpack(escape)
		runout_received_clock=elapsed
	receive(states,kp,angle,elapsed,woke,until,vehicle,water)

func receive(states:Dictionary,kp:Vector3,angle:float,elapsed:float,woke:float,until:float,vehicle:Array=[],water:Array=[],train:Array=[]):
	if host or not states.has(me): return
	if not train.is_empty(): service.unpack(train)
	if not vehicle.is_empty(): traffic.receive(vehicle)
	if not water.is_empty(): ritual.unpack(water)
	net_motion.snapshot(elapsed)
	for id in states:
		if id==me:continue
		var a=states[id]
		net_motion.push(id,a.p+Vector3.UP*a.alt,not peers.has(id) or a.down!=peers[id].down)
	for id in net_motion.streams.keys():
		if not states.has(id):net_motion.streams.erase(id)
	peers = states
	keeper_pos = kp
	keeper_heading = angle
	time_passed = elapsed
	awake_at = woke
	alarm_until = until
	ready_to_play = true

@rpc("any_peer","call_remote","unreliable_ordered")
func steer(axis:Vector2,yaw:float,fast:bool,lit:bool,pitch:float,wipe:bool=false,sneak:bool=false,jump:int=0):
	if not host or not axis.is_finite() or not is_finite(yaw) or not is_finite(pitch): return
	var id = multiplayer.get_remote_sender_id()
	if controls.has(id): controls[id] = [axis.limit_length(),yaw,fast,lit,time_passed,clampf(pitch,-1.49,1.49),wipe,sneak,jump&65535,(jump>>16)&0xffffffff]

func simulate(dt):
	sent_sequence=0
	if not playing or next_duty: return
	if online and not internet and not LanStream.pump(multiplayer.multiplayer_peer,multiplayer):
		_dropped()
		return
	if online and not host:net_motion.advance(dt)
	if host and online and not internet and not lan_phone_pending.is_empty(): _poll_phone_lan_gate()
	if internet:
		internet.poll(self,dt)
		if internet.problem!="":
			playing=false
			interrupted.emit(internet.problem)
			return
		if not internet.ready: return
		if host and not ready_to_play:
			add_player(1)
			code=randi()%2
			ready_to_play=true
			changed.emit()
	if not host and not ready_to_play:
		connect_wait -= dt
		if connect_wait<=0: _dropped()
		return
	tick -= dt
	if not host:
		if tick<=0:
			tick = .032
			if internet:
				internet.steer(self)
				sent_sequence=internet.wire.sent_stamp
			else:
				sent_sequence=Time.get_ticks_msec()&0xffffffff
				steer.rpc_id(1,local_axis,local_yaw,local_fast,local_lit,local_pitch,local_wipe,local_sneak,(sent_sequence<<16)|(local_jump&65535))
		return
	if in_runout and outcome==LOST:
		time_passed+=dt
		if time_passed-runout.end_at>=3.15:
			restart()
			return
	controls[1] = [local_axis,local_yaw,local_fast,local_lit,time_passed,local_pitch,local_wipe,local_sneak,local_jump]
	if outcome==PLAY:
		time_passed += dt
		if wipe_at>=0.:
			check_loss()
			if wipe_at>=0. and time_passed>=wipe_at:
				outcome=LOST
				sync_progress()
				snapshot()
				return
		if online: peer_contacts.prepare(bodies,_contact_peers())
		for id in peers: move_player(id,dt)
		if online: peer_contacts.record_motion(bodies)
		for action in action_queue: apply_action(action[0],action[1],action[2])
		action_queue.clear()
		if outcome==PLAY and wipe_at<0.:
			if late_floor()>0: late_rules().simulate(self,dt)
			elif rail: service.simulate(self,dt)
			elif bath: ritual.simulate(self,dt)
			elif garage:
				traffic.simulate(self,dt)
				if outcome==PLAY: traffic.pursuit.simulate(self,dt)
			elif noise_count>0: hunt(dt)
	if tick<=0:
		tick = .045
		snapshot()

func _contact_peers():
	# A runner already across the finish or waiting out this chase has
	# no input. Frozen spectators must not wall off the remaining runners.
	if not in_runout or runout.phase==runout.WAIT: return peers
	var runners={}
	for id in peers:
		if not runout.trapped(peers[id],time_passed): runners[id]=peers[id]
	return runners

func move_player(id,dt):
	var state = peers[id]
	state.grace = maxf(0,state.grace-dt)
	var body=bodies[id]
	var locked=motion_locked(state)
	var cmd=controls[id]
	body.advance(state,cmd,time_passed,dt,locked,in_runout,motion_force(state,locked))
	if cmd.size()>9:state.motion_ack=cmd[9]

func motion_locked(state):
	var locked=state.down or (garage and not traffic.checkpoint and time_passed<Traffic.OPEN_AT)
	if bath and ritual.caught(state,time_passed): locked=true
	if rail and service.trapped(state,time_passed): locked=true
	if late_floor()>0 and late_rules().trapped(state,time_passed): locked=true
	return locked

func motion_force(state,locked):
	if in_school and school.fault_bits&(1<<state.slot): state.stamina=1.
	var force=Vector3.ZERO
	if in_runout and not locked and runout.phase==runout.FLEE and level.plant:
		force=runout.transport(level.track,state)
	return force

# Local prediction runs only in the playable scene after network/level
# changes. Triggers, noise, interactions, hits and exits still use peers.
func predict_local(dt):
	motion_view={}
	if host or not online or not ready_to_play or not peers.has(me):return
	net_motion.monitor(self,internet.path if internet else LanStream.label(multiplayer.multiplayer_peer))
	var a=peers[me]
	var key=[level.get_instance_id(),me,runout_epoch,internet.wire.epoch if internet else 0]
	if key!=motion_round:
		motion_round=key
		net_motion.reset()
		net_motion.streams.clear()
	if outcome!=PLAY or motion_locked(a) or net_motion.stalled:
		net_motion.reset_local()
		return
	if not is_instance_valid(predicted_body):
		predicted_body=Motion.new()
		add_child(predicted_body)
	net_motion.confirm(a.get("motion_ack",0),a.p+Vector3.UP*a.alt)
	# An old LAN host may omit the optional ack. Keep sending, but render
	# authoritative state until we can correlate received and applied input.
	if net_motion.missing_echo():
		net_motion.clear_contacts()
		net_motion.remember(sent_sequence,a.p+Vector3.UP*a.alt)
		return
	if net_motion.needs_anchor():
		predicted_state=a.duplicate()
		predicted_body.reset(predicted_state,local_jump)
		predicted_body.position=net_motion.anchor()
		predicted_state.alt=a.alt
		predicted_state.air=a.air
		predicted_state.crouch=a.crouch
		predicted_body.resize(a.crouch)
	var obstacles={}
	for id in _contact_peers():
		if id==me or peers[id].down:continue
		var other=peers[id]
		obstacles[id]=[other.p+Vector3.UP*other.alt,other.crouch]
	net_motion.obstacles(predicted_body,me,obstacles)
	net_motion.adjust(predicted_body,dt)
	var cmd=[local_axis,local_yaw,local_fast,local_lit,time_passed,local_pitch,local_wipe,local_sneak,local_jump]
	predicted_state.stamina=a.stamina
	predicted_body.advance(predicted_state,cmd,time_passed,dt,false,in_runout,motion_force(predicted_state,false))
	net_motion.remember(sent_sequence,predicted_body.position)
	motion_view=predicted_state

func seek(pos,investigating=true):
	sound_target = investigating
	path = level.route(keeper_pos,pos)
	if path.size()>1: path.remove_at(0)
	wait_left = 0.

func alarm_on():
	return noise_count>0 and awake_at>=0. and time_passed-awake_at>.82 and time_passed<alarm_until

func update_threat(dt):
	# A switch call is an investigation. Escalate on closing distance or sprint pursuit.
	check_threat -= dt
	if check_threat>0.: return
	check_threat = .09
	if path.is_empty(): return
	if rush>0.:
		alarm_until = time_passed+1.25
		return
	var forward = Vector3(sin(keeper_heading),0,cos(keeper_heading))
	for state in peers.values():
		if state.down: continue
		var offset = state.p-keeper_pos
		var d = offset.length()
		if d>8.5 or forward.dot(offset.normalized())<.32: continue
		if (sound_target and d<7.8) or (d<4.6 and clear_line(state.p,keeper_pos)):
			alarm_until = time_passed+1.55
			break

func hunt(dt):
	rush -= dt
	listen_delay -= dt
	if listen_delay<=0:
		listen_delay = .34
		var best=0.
		var target
		var loud=false
		for id in peers:
			var state=peers[id]
			var reach=bodies[id].audible_radius(state)
			var score=reach-keeper_pos.distance_to(state.p)
			if score>best and (reach>=10. or clear_line(keeper_pos,state.p)):
				best=score
				target=state.p
				loud=reach>=10.
		if target!=null:
			if loud: rush=maxf(rush,1.2)
			seek(target)
	update_threat(dt)
	if path.is_empty():
		wait_left -= dt
		if wait_left<=0:
			patrol_idx = (patrol_idx+1)%PATROL.size()
			seek(PATROL[patrol_idx],false)
	else:
		var next = Vector3(path[0].x,0,path[0].y)
		var delta = next-keeper_pos
		if delta.length()>.001:
			keeper_heading = lerp_angle(keeper_heading,atan2(delta.x,delta.z),minf(dt*10,1.))
		keeper_pos = keeper_pos.move_toward(next,dt*(4.17 if rush>0 else 2.52))
		if keeper_pos.distance_to(next)<.02:
			path.remove_at(0)
			if path.is_empty(): wait_left = 2.15
	for state in peers.values():
		if state.down or state.grace>0: continue
		if state.p.distance_to(keeper_pos)<1.02 and clear_line(state.p,keeper_pos):
			knock_down(state)
			wait_left = .18
			path.clear()
			break

func check_loss():
	if outcome!=PLAY: return
	for a in peers.values():
		if not a.down:
			wipe_at=-1.
			return
	if wipe_at<0.: wipe_at=time_passed+FALL_DURATION+.36

func restart():
	if not host or outcome==PLAY or _hold_new_phone_handoff(): return
	# Only an actual offline school defeat can resume committed attendance.
	var school_retry:bool=in_school and outcome==LOST and not online and internet==null and peers.size()==1 and peers.has(me) and peers[me].down and school.phase in [school.ROLL,school.REPLAY,school.LEAVE]
	var yard_retry:Array=yard.take_grab_retry(self) if courtyard and outcome==LOST else []
	if internet: internet.wire.restart()
	if in_runout or (in_school and outcome==WON):
		set_late_floor(4,true)
	elif in_school or (early and outcome==WON):
		var checked=school if school_retry else null
		set_late_floor(3,true)
		if checked:
			# Preserve finished actions only. New phrase, pawns and warning state.
			school.phase=checked.phase
			school.marks=checked.marks
			school.duplicate=checked.duplicate
			local_axis=Vector2.ZERO
			local_fast=false
			local_wipe=false
			local_sneak=false
	elif early or (courtyard and outcome==WON):
		set_late_floor(2,true)
	elif courtyard or (rail and outcome==WON):
		rail=false
		set_late_floor(1,true)
		if not yard_retry.is_empty():
			yard.apply_grab_retry(yard_retry)
			local_axis=Vector2.ZERO
			local_fast=false
			local_lit=false
			local_wipe=false
			local_sneak=false
	elif rail or (bath and outcome==WON):
		if rail:
			service=Service.new()
			service.chase.build(level.blocks)
		rail=true
		bath=false
		local_wipe=false
	elif bath or (garage and outcome==WON):
		bath=true
		garage=false
		traffic=Traffic.new()
		ritual=Ritual.new()
		local_wipe=false
	elif garage:
		var saved=traffic.checkpoint and outcome==LOST
		traffic=Traffic.new()
		traffic.pursuit.build(level.blocks)
		if saved:
			traffic.phase=Traffic.TOLL
			traffic.checkpoint=true
			traffic.footprints=0.
	elif outcome==WON:
		garage=true
	for id in peers:
		var a = peers[id]
		a.p = yard.grab_retry_spawn(a.slot) if not yard_retry.is_empty() else spawn_point(a.slot)
		bodies[id].position = a.p
		a.down = false
		a.fell_at=-10.
		a.marked=false
		a.stamina = 1.
		a.grace = 2.
		a.fast = false
		a.lit = false
		a.yaw = 0.
		a.pitch = 0.
		var press=controls[id][8] if controls[id].size()>8 else 0
		controls[id] = [Vector2.ZERO,0.,false,false,0.,0.,false,false,press]
		a.erase("motion_ack")
		bodies[id].reset(a,press)
	time_passed = 0.
	wipe_at=-1.
	outcome = PLAY
	chosen.clear()
	noise_count = 0
	reported = false
	if not school_retry: code = randi()%2
	keeper_pos = PATROL[0]
	path.clear()
	patrol_idx = 0
	rush = 0.
	awake_at = -1.
	alarm_until = -1.
	check_threat = 0.
	sound_target = false
	listen_delay = 0.
	action_queue.clear()
	sync_progress()
	snapshot()
