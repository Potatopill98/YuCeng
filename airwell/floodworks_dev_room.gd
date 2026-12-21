extends Node
## Dedicated Chapter 9 crew room. Kept out of the legacy Round/RPC tree.
const Wire = preload("res://airwell/floodworks_dev_wire.gd")
const RescueWire = preload("res://airwell/floodworks_rescue_wire.gd")
const Route=preload("res://office/room_route.gd")
const PORT := Route.PORT
const SEATS := 4
const PENDING_LIMIT := 4
const DRIVER_PATH := "res://airwell/floodworks_crew_room.gd"
const BOOT_KEY := "floodworks_dev_entry_v1"
const PROFILE := "fw09-live-join-r4"
enum EndReason { NONE, EVERYONE_DOWN, LINK_LOST, READY_TIMEOUT }
# Let existing physical capture / last casualty snapshots settle before showing results.
const COHORT_DOWN_CONFIRM := 1.13
const FILES := [
	"res://player/network_motion.gd",
	"res://mirror_show/room.gd","res://mirror_show/crew.gd","res://mirror_show/show.gd",
	"res://mirror_show/acts.gd","res://mirror_show/corridor.gd","res://mirror_show/layout.gd",
	"res://office/invite_tunnel.gd","res://office/internet.gd",
	"res://player/focus.gd","res://office/paper_menu.gd","res://office/preferences.gd",
	"res://airwell/surge.gd","res://airwell/atlas.gd","res://airwell/shift.gd",
	"res://airwell/locale.gd",
	"res://office/maintenance_plate.gd",
	"res://airwell/ossicle.bin",
	"res://airwell/maw.gd",
	"res://airwell/membrane.gdshader",
	"res://airwell/silt.gdshader",
	"res://airwell/sump.gd",
	"res://airwell/deep.bin",
	"res://airwell/rip.bin",
	"res://player/shoulder.gd",
	"res://audio/threshold.gd",

	"res://airwell/audio/duct_vent.tres",
	"res://airwell/audio/pipe_answer.tres",
	"res://airwell/audio/plunge.tres",
	"res://airwell/audio/rotor_latch.tres",
	"res://airwell/audio/stroke.tres",
	"res://airwell/audio/surface_breath.tres",
	"res://airwell/audio/undertow.tres",
	"res://airwell/audio/water_grab.tres",
	"res://airwell/duty.gd",
	"res://airwell/floodworks_metal.gdshader",
	"res://airwell/floodworks_path.gd",
	"res://airwell/floodworks_plant.gd",
	"res://airwell/intake.gd",
	"res://airwell/intake_fittings.gd",
	"res://airwell/sluice_mix.gd",
	"res://airwell/water_capture_contact.gd",
	"res://airwell/water_entity.gd",
	"res://office/live_hud.gd",
	"res://office/worker.gd",
	"res://player/first_person_kit.gd",
	"res://player/local_input.gd",
	"res://player/swimming.gd",
	"res://player/uniform.gd",
	"res://player/worker.gd",

	"res://airwell/floodworks_dev_room.gd", "res://airwell/floodworks_dev_room.tscn",
	"res://airwell/floodworks_dev_wire.gd", "res://airwell/floodworks_rescue_wire.gd",
	DRIVER_PATH, "res://airwell/floodworks_rescue.gd", "res://airwell/bridge.tscn",
	"res://airwell/bridge.gd", "res://airwell/flow.gd", "res://airwell/dressing.gd",
	"res://airwell/floodworks_layout.gd", "res://airwell/floodworks_more_layout.gd",
	"res://airwell/floodworks_pass.gd", "res://airwell/floodworks_rules.gd",
	"res://airwell/floodworks_more_rules.gd", "res://airwell/floodworks_water.gdshader",
	"res://office/game.gd", "res://office/chapter_picker.gd",
	"res://office/motion.gd", "res://office/solo_motion_adapter.gd",
	"res://player/motion.gd", "res://player/solo_motion_adapter.gd",
	"res://player/flashlight.gd", "res://audio/boot_clicks.gd", "res://office/chapter_catalog.gd", "res://player/player_view.gd"]
const REQUIRED_DRIVER := ["configure_dev", "sample_local_input", "submit_intent",
	"collect_frame", "apply_frame", "lost_seat", "begin_play", "no_rescuer_remaining"]
const Tunnel=preload("res://office/invite_tunnel.gd")
const LanStream=preload("res://office/lan_stream.gd")
var internet:Tunnel
var last_poll:=0
var network: ENetMultiplayerPeer
var authority_script: Script
var driver: Node
var self_host := false
var manifest := PackedByteArray()
var session := 0
var epoch := 1
var my_seat := -1
var my_link_gen := 0
var tick := 0
var input_seq := 0
var action_seq := 0
var anchors := 1
var peers: Dictionary = {} # Actual ENet sender -> server-bind seat/link generation.
var pending: Dictionary = {}
var roster_locked := false
var running := false
var nobody_up_for := .0
var ended_reason: int = EndReason.NONE
var crypto := Crypto.new()
var codec := Wire.new()
var status := Label.new()
var lobby := CanvasLayer.new()
var joined_at := 0

func _ready() -> void:
	if get_tree().get_meta(BOOT_KEY,{}).get("local",true)==false:internet=Tunnel.new()
	_build_lobby()
	if not get_tree().has_meta(BOOT_KEY):
		_status("未提供第9关专用开发房入口。")
		return
	var boot: Variant = get_tree().get_meta(BOOT_KEY)
	get_tree().remove_meta(BOOT_KEY)
	if not boot is Dictionary or boot.get("chapter",0)!=Wire.CHAPTER or not boot.get("local") is bool or not boot.get("host") is bool:
		_status("开发房启动参数不完整。")
		return
	if not ResourceLoader.exists(DRIVER_PATH, "GDScript"):
		_status("第9关实体关卡未接入，未建房也未占用端口。")
		return
	authority_script = load(DRIVER_PATH) as Script
	manifest = _manifest()
	if authority_script == null or not authority_script.can_instantiate() or manifest.size() != 32:
		_status("第9关玩法或同版校验未就绪，未建房。")
		return
	self_host = boot.host
	var address := str(boot.get("address",""))
	var loopback := OS.get_cmdline_user_args().has("--floodworks-lan-loopback")
	if internet:
		last_poll=Time.get_ticks_msec()
		if self_host and not _local_network(true,address):return
		var port:=network.host.get_local_port() if self_host else 0
		if boot.get("prepared") is Tunnel:
			internet=boot.prepared
			if not self_host:internet.force_relay=OS.get_cmdline_user_args().has("--airwell-relay")
			internet.endpoint=port
			_poll_invitation()
			return
		internet.force_relay=OS.get_cmdline_user_args().has("--airwell-relay")
		if internet.open(self_host,address,port)!=OK:_status("房间服务暂不可用，请返回重试。")
		else:_status("正在连接公网房间服务…")
		return
	_local_network(loopback,address,boot.get("prepared"))

func _local_network(loopback:bool,address:String,existing=null)->bool:
	if not internet and not self_host and (not lan_ipv4(address) or (loopback and address != "127.0.0.1")):
		_status("换气层房间不接受公网地址。请输入房主的局域网 IPv4。")
		return false
	network = ENetMultiplayerPeer.new()
	var err: Error=OK
	if existing is ENetMultiplayerPeer:
		network=existing
	elif self_host:
		if loopback:
			network.set_bind_ip("127.0.0.1")
		err = network.create_server(0 if internet else PORT, SEATS - 1 + PENDING_LIMIT if internet else LanStream.TRANSPORT_CAP, 3)
	else:
		if internet:
			var reservation:=PacketPeerUDP.new()
			if reservation.bind(0,Tunnel.LOCAL)!=OK:return false
			internet.endpoint=reservation.get_local_port()
			reservation.close()
			network.set_bind_ip(Tunnel.LOCAL)
			err=network.create_client(Tunnel.LOCAL,internet.bridge.get_local_port(),3,0,0,internet.endpoint)
			if err==OK:internet.bridge.connect_to_host(Tunnel.LOCAL,internet.endpoint)
		else:
			err=network.create_client(address,PORT,3)
	if err != OK:
		_status("无法建立房间连接，请返回后重试。" if internet else "无法打开局域网端口 28448。")
		return false
	if not internet and existing==null:LanStream.attach(network,self_host,address,3,loopback)
	multiplayer.server_relay = false
	multiplayer.peer_connected.connect(_pending_guest)
	multiplayer.peer_disconnected.connect(_lost_guest)
	multiplayer.server_disconnected.connect(_lost_host)
	multiplayer.connection_failed.connect(_lost_host)
	if existing==null:multiplayer.multiplayer_peer = network
	if not self_host and existing==null:multiplayer.peer_packet.connect(_room_announced)
	joined_at = Time.get_ticks_msec()
	if self_host:
		session = _random_u32()
		my_seat = 0
		my_link_gen = 1
		peers[1] = _record(0,1)
		if not internet:_start()
	else:
		_status("正在加入房主所在关卡…")
		if existing!=null:_connected()
	return true

func _build_lobby():
	Route.connecting(self,lobby,status,_leave)

static func lan_ipv4(ip: String) -> bool:
	if not ip.is_valid_ip_address() or ip.contains(":"):
		return false
	var part:=ip.split(".")
	if part.size()!=4:
		return false
	for token in part:
		var n:=int(token)
		if n<0 or n>255 or str(n)!=token:
			return false
	var a:=int(part[0])
	var b:=int(part[1])
	return ip=="127.0.0.1" or a==10 or (a==172 and b>=16 and b<=31) or (a==192 and b==168) or (a==169 and b==254)

func _status(message: String) -> void:
	status.text = message

func _manifest() -> PackedByteArray:
	var contract := PROFILE
	for path in FILES:
		# In an exported PCK a logical source can be remapped to bytecode
		# or a binary resource. Hash the actual payload on both peers.
		var payload: String = path
		if not FileAccess.file_exists(payload):
			var remap := ConfigFile.new()
			if remap.load(path+".remap") != OK:
				return PackedByteArray()
			payload = remap.get_value("remap", "path", "")
			if not payload.begins_with("res://") or not FileAccess.file_exists(payload):
				return PackedByteArray()
		var h := FileAccess.get_sha256(payload)
		if h.length() != 64:
			return PackedByteArray()
		contract += "\n"+path+"="+h
	return contract.sha256_buffer()

func _random_u32() -> int:
	var bytes := crypto.generate_random_bytes(4)
	return (bytes.decode_u32(0) | 1) if bytes.size() == 4 else 0

func _record(slot: int, generation: int) -> Dictionary:
	return {seat=slot,generation=generation,ready=false,last=-1,action=0}

func _pending_guest(id: int) -> void:
	if not self_host:
		return
	var peer:=network.get_peer(id)
	var address:=peer.get_remote_address().trim_prefix("::ffff:") if peer!=null else ""
	if not lan_ipv4(address) or pending.size() >= PENDING_LIMIT:
		network.disconnect_peer(id)
		return
	Route.announce(multiplayer,id,Route.AIRWELL)
	pending[id] = {until=Time.get_ticks_msec()+8000, ticket=PackedByteArray(), denied=false}

func _room_announced(sender:int,data:PackedByteArray):
	if self_host or my_seat>=0 or not network:return
	var tag=Route.announced(sender,data)
	if tag==Route.AIRWELL:_connected()
	elif tag==Route.MIRROR:_move_to_mirror.call_deferred([],false)

func _connected() -> void:
	if not self_host:
		hello.rpc_id(1,Wire.CHAPTER,Wire.REVISION,manifest)

@rpc("any_peer","call_remote","reliable",1)
func hello(chapter: int, version: int, hash: PackedByteArray) -> void:
	if not self_host:
		return
	var sender := multiplayer.get_remote_sender_id()
	if not pending.has(sender) or pending[sender].denied or pending[sender].ticket.size() > 0 or pending[sender].until < Time.get_ticks_msec():
		return
	if seats_full() or (driver!=null and driver.phase>=2):
		_reject_guest(sender,2)
		return
	if chapter != Wire.CHAPTER or version != Wire.REVISION or hash.size() != 32 or hash != manifest:
		_reject_guest(sender,1)
		return
	var token := crypto.generate_random_bytes(24)
	if token.size() != 24:
		_reject_guest(sender,1)
		return
	pending[sender].ticket = token
	challenge.rpc_id(sender,token)

@rpc("authority","call_remote","reliable",1)
func challenge(token: PackedByteArray) -> void:
	if not self_host and my_seat < 0 and token.size() == 24:
		receipt.rpc_id(1,token)

@rpc("any_peer","call_remote","reliable",1)
func receipt(ticket: PackedByteArray) -> void:
	if not self_host:
		return
	var id := multiplayer.get_remote_sender_id()
	if not pending.has(id) or pending[id].denied or pending[id].until < Time.get_ticks_msec():
		return
	if ticket.size() != 24 or pending[id].ticket.size() != 24 or not crypto.constant_time_compare(ticket,pending[id].ticket):
		_reject_guest(id,1)
		return
	if seats_full() or (driver!=null and driver.phase>=2):
		_reject_guest(id,2)
		return
	var used := []
	for row in peers.values():
		used.append(int(row.seat))
	var slot := 1
	while used.has(slot):
		slot += 1
	var generation := _random_u32()
	if generation == 0:
		_reject_guest(id,1)
		return
	pending.erase(id)
	peers[id] = _record(slot,generation)
	admitted.rpc_id(id,session,epoch,slot,generation)
	peers[id].deadline=Time.get_ticks_msec()+30000
	if running:
		var slots:=_active_slots()
		slots.append(slot)
		slots.sort()
		start_round.rpc_id(id,session,epoch,slots,anchors)

func seats_full() -> bool:
	return peers.size() >= SEATS

func _reject_guest(id: int,reason: int) -> void:
	pending[id] = {until=Time.get_ticks_msec()+1200,ticket=PackedByteArray(),denied=true}
	declined.rpc_id(id,reason)

@rpc("authority","call_remote","reliable",1)
func declined(reason: int) -> void:
	if self_host:
		return
	_status("版本或版图不一致，未占席。" if reason==1 else "房间满员或本关已结算，未占席。")

@rpc("authority","call_remote","reliable",1)
func admitted(room: int, room_epoch: int, slot: int, generation: int) -> void:
	if self_host or my_seat >= 0 or room<=0 or not Wire.valid_u32(room) or room_epoch<=0 or not Wire.valid_u32(room_epoch):
		return
	if slot<1 or slot>=SEATS or generation<=0 or not Wire.valid_u32(generation):
		return
	session = room
	epoch = room_epoch
	my_seat = slot
	my_link_gen = generation
	_status(("公网"+internet.path if internet else "局域网")+"   /   同版已确认")
	_status("正在加载换气层…")

func _start() -> void:
	if not self_host or my_seat!=0 or network==null or roster_locked:
		return
	var slots: Array[int] = []
	for row in peers.values():
		slots.append(int(row.seat))
	slots.sort()
	if not _make_driver(true,slots):
		_status("换气层加载失败，请返回主菜单重试。")
		return
	roster_locked = true
	peers[1].ready = true
	for id in peers:
		if id != 1:
			start_round.rpc_id(id,session,epoch,slots,anchors)
	_status("正在加载换气层…")
	joined_at = Time.get_ticks_msec()
	if peers.size()==1:_begin_play()

func _active_slots()->Array[int]:
	var slots:Array[int]=[]
	for link in peers.values():
		if link.ready:slots.append(link.seat)
	slots.sort()
	return slots

func _sync_players():
	var slots:=_active_slots()
	driver.sync_roster(slots)
	for id in peers:
		if id!=1 and peers[id].ready and Route.connected(multiplayer,network,id):sync_players.rpc_id(id,epoch,slots)

@rpc("authority","call_remote","reliable",1)
func sync_players(round_id:int,slots:Array[int]):
	if not self_host and driver and round_id==epoch:driver.sync_roster(slots)

func _instantiate_driver() -> Node:
	return authority_script.new() as Node

func _make_driver(as_host: bool, slots: Array) -> bool:
	if authority_script == null or driver != null:
		return false
	var actor := _instantiate_driver()
	if not actor is Node:
		return false
	for method in REQUIRED_DRIVER:
		if not actor.has_method(method):
			actor.free()
			return false
	# API owner: Airwell authority candidate, never Yard/Early/legacy Round.
	if not actor.configure_dev(as_host,my_seat,slots,epoch):
		actor.free()
		return false
	add_child(actor)
	driver = actor
	if driver.has_method("anchor_count"):
		anchors = int(driver.anchor_count())
	if anchors < 1 or anchors > 10 or not codec.admit_round(session,epoch):
		driver.queue_free()
		driver = null
		return false
	return true

@rpc("authority","call_remote","reliable",1)
func start_round(id: int, round_id: int, slots: Array[int], anchor_count: int) -> void:
	if self_host or roster_locked or my_seat < 1 or session != id or round_id != epoch or not slots.has(my_seat):
		return
	if slots.size() < 2 or slots.size() > SEATS or slots[0] != 0 or anchor_count < 1 or anchor_count > 10:
		return
	var prior := -1
	for slot in slots:
		if slot <= prior or slot < 0 or slot >= SEATS:
			return
		prior = slot
	if not _make_driver(false,slots) or anchors != anchor_count:
		_dispose_driver()
		_status("关卡加载失败，请返回主菜单重试。")
		return
	roster_locked = true
	joined_at = Time.get_ticks_msec()
	ready_for_play.rpc_id(1,session,epoch,my_link_gen)

@rpc("any_peer","call_remote","reliable",1)
func ready_for_play(id: int, round_id: int, generation: int) -> void:
	if not self_host or not roster_locked or driver==null or peers.size()<2 or id!=session or round_id!=epoch:
		return
	var sender := multiplayer.get_remote_sender_id()
	if not peers.has(sender) or peers[sender].generation != generation:
		return
	if peers[sender].ready:return
	peers[sender].ready = true
	if running:
		_sync_players()
		commit_round.rpc_id(sender,session,epoch)
		return
	for row in peers.values():
		if not row.ready:
			return
	for peer in peers:
		if peer != 1:
			commit_round.rpc_id(peer,session,epoch)
	_begin_play()

@rpc("authority","call_remote","reliable",1)
func commit_round(id: int, round_id: int) -> void:
	if not self_host and roster_locked and not running and session == id and epoch == round_id:
		_begin_play()

func _begin_play() -> void:
	if driver == null:
		return
	running = true
	ended_reason = EndReason.NONE
	nobody_up_for = .0
	joined_at = 0
	lobby.hide()
	driver.shift.menu.attach_room(self,self_host)
	if driver.has_method("begin_play"):
		driver.begin_play()

@rpc("any_peer","call_remote","unreliable_ordered",0)
func move_intent(message: PackedByteArray) -> void:
	if not self_host or not running or driver == null:
		return
	var sender := multiplayer.get_remote_sender_id()
	if not peers.has(sender) or not peers[sender].ready:
		return
	var link: Dictionary = peers[sender]
	var motion := Wire.decode_controls(message,session,epoch,int(link.generation),int(link.last))
	if motion.is_empty():
		return
	link.last = motion.seq
	driver.submit_intent(link.seat,motion)

@rpc("any_peer","call_remote","reliable",1)
func aid_intent(id: int, round_id: int, generation: int, seq: int, op: int, anchor: int, target: int) -> void:
	if not self_host or session != id or epoch != round_id or not running or not driver.has_method("submit_action"):
		return
	var sender := multiplayer.get_remote_sender_id()
	if not peers.has(sender) or not peers[sender].ready or peers[sender].generation != generation:
		return
	var link: Dictionary = peers[sender]
	if seq < 1 or seq > Wire.MAX_U32 or not Wire.newer_u32(seq,int(link.action)):
		return
	if not _valid_intent(op,anchor,target,int(link.seat)):
		return
	var now := Time.get_ticks_msec()
	if now - int(link.get("action_at",-1000)) < 90:
		return
	link.action_at = now
	link.action = seq
	driver.submit_action(link.seat,op,anchor,target,seq)

@rpc("authority","call_remote","unreliable_ordered",2)
func authoritative_frame(message: PackedByteArray) -> void:
	if self_host or not running or driver == null:
		return
	var frame := codec.decode_frame(message,anchors,RescueWire,my_seat)
	if frame.is_empty():
		return
	var rows: Array = frame.players
	for slot in range(SEATS):
		if rows[slot].is_empty():
			rows[slot] = {p=Vector3.ZERO,flags=0,mode=0,crouch_pct=0,yaw_q=0,pitch_q=0}
	driver.apply_frame(frame,my_seat)

func _physics_process(dt: float) -> void:
	if not running or driver == null:
		return
	if self_host:
		nobody_up_for = nobody_up_for + dt if driver.no_rescuer_remaining() else .0
		if nobody_up_for>=COHORT_DOWN_CONFIRM:
			_stop_failed_round(EndReason.EVERYONE_DOWN)
			return
	tick = (tick + 1) & Wire.MAX_U32
	if tick % 2 == 0:
		_sample_controls()
	if not self_host or tick % 3 != 0:
		return
	var world: Dictionary = driver.collect_frame(tick)
	if world.is_empty():
		return
	var rescue_row: Array = world.get("rescue_row",[])
	var rescue := RescueWire.pack_snapshot(rescue_row,tick)
	if rescue.is_empty():
		return
	var revision: int = int(rescue_row[1])
	var source: Array = world.get("players",[])
	if source.size() != SEATS:
		return
	var rows: Array = []
	for row in source:
		if not row is Dictionary:
			return
		rows.append({} if int(row.get("flags",0))==0 else row)
	for peer in peers:
		if peer == 1 or not peers[peer].ready:
			continue
		# The room's physics runs before its child. Only acknowledge a
		# command after the driver has applied it to this snapshot.
		var ack: int = maxi(0,int(peers[peer].last))
		var recipient: int = int(peers[peer].seat)
		var own: Dictionary = rows[recipient]
		ack=int(own.get("motion_ack",ack))
		if own.is_empty():
			continue
		var threat := int(own.get("wet_threat",0)) if int(own.get("mode",0))==1 else 0
		var pursuer: Vector3 = own.get("pursuer",Vector3.ZERO) if threat>0 else Vector3.ZERO
		var bytes := Wire.encode_frame(session,epoch,tick,revision,int(world.get("phase",-1)),ack,anchors,rows,rescue,
			int(world.get("world_flags",0)),int(world.get("old_door_pct",0)),int(world.get("exit_gate_pct",0)),
			int(rescue_row[2]),roundi(float(world.get("flow_clock",0.0))*1000.),
			roundi(float(world.get("wind_clock",0.0))*1000.),recipient,threat,pursuer)
		if not bytes.is_empty():
			authoritative_frame.rpc_id(peer,bytes)

func _sample_controls() -> void:
	# Airwell authority already captures the host's own keyboard. This path
	# sends only the remote local player's intent to the real host.
	if self_host:
		return
	var input: Dictionary = driver.sample_local_input()
	if not input.is_empty():
		input_seq = (input_seq + 1) & Wire.MAX_U32
		if input_seq == 0:
			input_seq = 1
		input.session = session
		input.epoch = epoch
		input.link_generation = my_link_gen
		input.seq = input_seq
		var packet := Wire.encode_controls(input)
		if not packet.is_empty():
			if driver.has_method("sent_motion"):driver.sent_motion(input_seq)
			move_intent.rpc_id(1,packet)
	if not driver.has_method("poll_local_action"):
		return
	var action: Dictionary = driver.poll_local_action()
	if action.is_empty():
		return
	var op := int(action.get("op",-1))
	var anchor := int(action.get("anchor",-1))
	var target := int(action.get("target",-1))
	if not _valid_intent(op,anchor,target,my_seat):
		return
	action_seq = (action_seq+1) & Wire.MAX_U32
	if action_seq == 0:
		action_seq = 1
	aid_intent.rpc_id(1,session,epoch,my_link_gen,action_seq,op,anchor,target)

func _valid_intent(op: int, anchor: int, target: int, actor: int) -> bool:
	if op >= 0 and op <= 2:
		return anchor >= 0 and anchor < anchors and target >= 0 and target < SEATS and target != actor
	if op == 3:
		return anchor >= 0 and anchor <= 2 and target == -1
	return op == 4 and anchor == -1 and target == -1

func _next_epoch() -> int:
	return 1 if epoch==Wire.MAX_U32 else epoch+1

func _stop_failed_round(reason: int) -> void:
	# This is a reliable decision of the current room owner, not a client death,
	# a vote, a failure encoded into chapter progress, or a write to a save.
	if not self_host or not roster_locked or reason<EndReason.EVERYONE_DOWN or reason>EndReason.READY_TIMEOUT:
		return
	if is_instance_valid(driver) and int(driver.get("phase"))==2:
		return
	var next:=_next_epoch()
	for peer in peers:
		# Multiple clients may already be disconnected in the same poll,
		# before their individual peer_disconnected callbacks arrive.
		if peer==1 or not multiplayer.get_peers().has(peer): continue
		var link:=network.get_peer(peer)
		if link!=null and link.get_state()==ENetPacketPeer.STATE_CONNECTED:
			return_to_lobby.rpc_id(peer,session,epoch,next,reason)
	_reset_for_lobby(next,reason)

@rpc("authority","call_remote","reliable",1)
func return_to_lobby(room: int, previous: int, next: int, reason: int) -> void:
	if self_host or my_seat<1 or room!=session or previous!=epoch or next!=_next_epoch():
		return
	if reason<EndReason.EVERYONE_DOWN or reason>EndReason.READY_TIMEOUT:
		return
	_reset_for_lobby(next,reason)

func _dispose_driver() -> void:
	running=false
	if is_instance_valid(driver):
		driver.process_mode=Node.PROCESS_MODE_DISABLED
		driver.queue_free()
	driver=null
	if DisplayServer.get_name()!="headless":
		Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func _reset_for_lobby(next: int, reason: int) -> void:
	_dispose_driver()
	epoch=next
	codec.admit_round(session,epoch)
	tick=0
	input_seq=0
	action_seq=0
	joined_at=0
	nobody_up_for=.0
	roster_locked=false
	ended_reason=reason
	for link in peers.values():
		link.ready=false
		link.last=-1
		link.action=0
		link.erase("action_at")
	lobby.show()
	var why: String
	match reason:
		EndReason.EVERYONE_DOWN: why="全员倒下，已经无人可操作绞车。"
		EndReason.LINK_LOST: why="有队友已断开，本局中止，断线不计死亡。"
		_: why="有队友未就绪，本局未开始。"
	_status(why+" 正在重置本关…")
	if self_host:_start.call_deferred()

func _lost_guest(peer: int) -> void:
	if not self_host:
		return
	pending.erase(peer)
	if not peers.has(peer):
		return
	peers.erase(peer)
	if running and driver:_sync_players()
	elif roster_locked:_stop_failed_round(EndReason.LINK_LOST)

func _lost_host() -> void:
	_dispose_driver()
	joined_at=0
	roster_locked=false
	lobby.show()
	if not status.text.contains("不一致") and not status.text.contains("满员"):
		_status("与房主的连接已断，不计关卡死亡。请返回标题重新加入，不保留原局与席位。")

func _copy_room():
	if internet and internet.ready and not internet.room.is_empty():
		DisplayServer.clipboard_set(internet.room)
		if driver:driver.shift.menu.confirm_copy()

func _poll_invitation():
	var now:=Time.get_ticks_msec()
	internet.pump((now-last_poll)*.001,multiplayer)
	last_poll=now
	if internet.problem!="":
		var reason:String=internet.problem
		_close()
		_dispose_driver()
		lobby.show()
		_status(reason+"  ·  请返回重试")
		return
	if not internet.ready:
		_status(internet.status)
	elif self_host and not running and not roster_locked and internet.room!="":
		_start()
	elif not self_host and network==null:
		if not _local_network(true,"127.0.0.1"):internet.fail("无法准备本机房间")

func _process(_dt: float) -> void:
	if internet:_poll_invitation()
	if network == null:
		return
	if not internet and not LanStream.pump(network,multiplayer):
		_lost_host()
		_close()
		return
	var now := Time.get_ticks_msec()
	if self_host:
		for id in peers.keys():
			if id!=1 and running and not peers[id].ready and now>peers[id].get("deadline",now):
				network.disconnect_peer(id)
		for peer in pending.keys():
			if int(pending[peer].until)<=now:
				pending.erase(peer)
				network.disconnect_peer(peer)
		if joined_at>0 and now-joined_at>30000 and roster_locked and not running:
			_stop_failed_round(EndReason.READY_TIMEOUT)
	elif joined_at>0 and now-joined_at>(30000 if roster_locked else 16000) and not running and (roster_locked or my_seat<0):
		joined_at=0
		if not status.text.contains("不一致") and not status.text.contains("满员"):
			_status("准备超时，请返回标题重新加入房间。")

func _input(event:InputEvent):
	if event is InputEventKey and event.pressed and not event.echo and event.ctrl_pressed and event.keycode==KEY_C and self_host and internet:
		_copy_room()
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if (not running and event.keycode==KEY_ESCAPE) or (running and event.keycode==KEY_Q and is_instance_valid(driver) and (bool(driver.get("front_modal")) or int(driver.get("phase"))==2)):
		get_viewport().set_input_as_handled()
		_leave()

func continue_mirror() -> void:
	if not self_host or not running or not driver or driver.phase!=2:return
	if peers.values().any(func(link):return not link.ready):return
	var ids := peers.keys().filter(func(id):return peers[id].ready)
	for id in ids:
		if id!=1:mirror_shift.rpc_id(id,ids)
	mirror_shift(ids)

@rpc("authority","reliable")
func mirror_shift(ids:Array) -> void:
	if network==null or not running:return
	_move_to_mirror.call_deferred(ids,true)

func _move_to_mirror(ids:Array,carry:bool):
	if not network:return
	var next=load("res://mirror_show/room.tscn").instantiate()
	next.name="MirrorRoom"
	next.inherited=carry
	next.forwarded=not carry
	next.members=ids
	next.host=self_host
	next.network=network
	next.internet=internet
	network=null
	internet=null
	_dispose_driver()
	lobby.hide()
	set_process(false)
	set_physics_process(false)
	set_process_unhandled_input(false)
	set_process_input(false)
	multiplayer.peer_connected.disconnect(_pending_guest)
	multiplayer.peer_disconnected.disconnect(_lost_guest)
	if multiplayer.peer_packet.is_connected(_room_announced):multiplayer.peer_packet.disconnect(_room_announced)
	multiplayer.server_disconnected.disconnect(_lost_host)
	multiplayer.connection_failed.disconnect(_lost_host)
	get_tree().root.add_child(next)
	get_tree().current_scene=next
	# Late unreliable frames still reference the previous RPC path.
	# Keep only its inert receiver until this ENet session is disposed.
	next.tree_exiting.connect(queue_free,CONNECT_ONE_SHOT)

func _leave() -> void:
	_close()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://office.tscn")

func _close() -> void:
	if internet:
		internet.close()
		internet=null
	running = false
	if network != null:
		LanStream.stop(network)
		network.close()
		network = null
		if is_inside_tree() and multiplayer.multiplayer_peer is ENetMultiplayerPeer:
			multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()

func _exit_tree() -> void:
	_close()
