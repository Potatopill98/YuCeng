extends Node
## Chapter 10 uses the same ENet traffic over the LAN or invitation tunnel.
const Tunnel=preload("res://office/invite_tunnel.gd")
const LanStream=preload("res://office/lan_stream.gd")
const Picker=preload("res://office/chapter_picker.gd")
const Route=preload("res://office/room_route.gd")
const PORT=Route.PORT
var loading={}
const META=Picker.MIRROR_META
const BUILD="mirror10-r4"
const Game=preload("res://mirror_show/show.tscn")
var network:ENetMultiplayerPeer
var internet
var host=false
var forwarded=false
var inherited=false
var members=[1]
var pending={}
var waiting=[]
var starting=false
var running=false
var stopped=false
var epoch=0
var until=0
var last=0
var crew
var g
var lobby=CanvasLayer.new()
var status=Label.new()
var address=""
var fingerprint=""

func _ready():
	_build_lobby()
	last=Time.get_ticks_msec()
	fingerprint=BUILD
	for file in ["network_motion.gd","room.gd","crew.gd","patrol.gd","show.gd","acts.gd","corridor.gd","layout.gd","dressing.gd"]:
		var path=("res://player/" if file=="network_motion.gd" else "res://mirror_show/")+file
		if not FileAccess.file_exists(path):
			var remap=ConfigFile.new()
			if remap.load(path+".remap")==OK:path=remap.get_value("remap","path",path)
		fingerprint+=FileAccess.get_sha256(path)
	fingerprint=fingerprint.sha256_text()
	if forwarded:
		_listen()
		_connected()
		return
	if inherited:
		_listen()
		status.text="整队转入镜厅，等待队友…"
		if host:
			waiting=members.duplicate()
			waiting.erase(1)
			until=Time.get_ticks_msec()+30000
			if waiting.is_empty():start()
		else:arrived.rpc_id(1,fingerprint)
		_refresh()
		return
	var tree=get_tree()
	var boot=tree.get_meta(META,{})
	tree.remove_meta(META)
	if not boot.has("host"):fail("请从主菜单选择第 10 关创建或加入房间。");return
	host=boot.host
	address=boot.address
	if boot.local:
		if not host and not local_ip(address):fail("请输入房主的局域网 IPv4 地址。");return
		if not host and boot.get("prepared") is ENetMultiplayerPeer:
			network=boot.prepared
			_listen()
			_connected()
		elif _connect() and host:start()
	else:
		internet=Tunnel.new()
		internet.invite_type=Tunnel.MIRROR_INVITE
		if not host and boot.get("prepared") is Tunnel:internet=boot.prepared
		internet.force_relay="--mirror-relay" in OS.get_cmdline_user_args()
		if host and not _connect():return
		if internet.remote=="" and internet.open(host,address,network.host.get_local_port() if host else 0)!=OK:
			fail("房间服务暂不可用，请返回重试。")
		else:status.text="正在连接公网房间服务…"
	_refresh()

static func local_ip(s):
	if not s.is_valid_ip_address() or ":" in s:return false
	var parts=s.split(".")
	if parts.size()!=4:return false
	var b=int(parts[1])
	return s=="127.0.0.1" or parts[0]=="10" or (parts[0]=="192" and b==168) or (parts[0]=="172" and b>=16 and b<=31) or (parts[0]=="169" and b==254)

func _connect():
	network=ENetMultiplayerPeer.new()
	var err
	if host:
		if internet:network.set_bind_ip(Tunnel.LOCAL)
		err=network.create_server(0 if internet else PORT,6 if internet else LanStream.TRANSPORT_CAP,3)
	elif internet:
		var tmp=PacketPeerUDP.new()
		if tmp.bind(0,Tunnel.LOCAL)!=OK:fail("本机网络端口不可用");return false
		internet.endpoint=tmp.get_local_port()
		tmp.close()
		network.set_bind_ip(Tunnel.LOCAL)
		err=network.create_client(Tunnel.LOCAL,internet.bridge.get_local_port(),3,0,0,internet.endpoint)
		if err==OK:internet.bridge.connect_to_host(Tunnel.LOCAL,internet.endpoint)
	else:err=network.create_client(address,PORT,3)
	if err!=OK:fail("连接失败，请检查网络或房间端口。");return false
	if not internet:LanStream.attach(network,host,address,3)
	_listen()
	multiplayer.multiplayer_peer=network
	return true

func _listen():
	multiplayer.server_relay=false
	multiplayer.peer_connected.connect(_joined)
	multiplayer.peer_disconnected.connect(_gone)
	multiplayer.connected_to_server.connect(_connected)
	multiplayer.server_disconnected.connect(_lost)
	multiplayer.connection_failed.connect(_lost)
	if not host:until=Time.get_ticks_msec()+16000

func _build_lobby():
	Route.connecting(self,lobby,status,leave)

func copy():
	if internet and host and not internet.room.is_empty():
		DisplayServer.clipboard_set(internet.room)
		if g:g.desk.menu.confirm_copy()

func _refresh():
	if stopped:return
	if starting:status.text="正在加载镜厅…"

func _joined(id):
	if not host or stopped:return
	Route.announce(multiplayer,id,Route.MIRROR)
	if finishing() or members.size()+loading.size()>=4:
		reject.rpc_id(id,"房间已结算或已满员。")
		pending[id]=Time.get_ticks_msec()+600
	else:pending[id]=Time.get_ticks_msec()+10000

func _connected():
	hello.rpc_id(1,fingerprint)

@rpc("any_peer","reliable")
func hello(version:String):
	var id=multiplayer.get_remote_sender_id()
	if not host or not pending.has(id):return
	if version!=fingerprint:
		reject.rpc_id(id,"游戏版本不一致，请使用同一版。")
		return
	if not running or finishing() or members.size()+loading.size()>=4:
		reject.rpc_id(id,"房间正在转场、已结算或满员，请稍后再试。")
		return
	pending.erase(id)
	loading[id]=Time.get_ticks_msec()+30000
	prepare.rpc_id(id,epoch,members+[id],g.false_star,g.acts.code)

@rpc("authority","reliable")
func reject(reason:String):
	fail(reason)

func _publish():
	if not network or stopped:return
	_refresh()
	for id in members:
		if id!=1 and Route.connected(multiplayer,network,id):roster_changed.rpc_id(id,members)

@rpc("authority","reliable")
func roster_changed(ids:Array):
	if host:return
	members=ids
	if running:
		crew.sync_roster()
		return
	until=0
	status.text="同版核对完成    /    "+(internet.path if internet else "局域网")
	_refresh()

@rpc("any_peer","reliable")
func arrived(version:String):
	var id=multiplayer.get_remote_sender_id()
	if not host or not inherited or id not in waiting:return
	if version!=fingerprint:
		fail("队友的镜厅版本不同，请使用同一版。")
		return
	waiting.erase(id)
	if waiting.is_empty():
		_publish()
		start()

func start():
	if not host or stopped or starting or running or not waiting.is_empty():return
	epoch+=1
	waiting=members.duplicate()
	waiting.erase(1)
	until=Time.get_ticks_msec()+30000
	var star=[-2,0,2].pick_random()
	var code=range(1,10)
	code.shuffle()
	code.resize(4)
	for id in members:
		if id!=1:prepare.rpc_id(id,epoch,members,star,code)
	prepare(epoch,members,star,code)
	if waiting.is_empty():commit(epoch)

@rpc("authority","reliable")
func prepare(round_id:int,ids:Array,star:int,code:Array):
	if starting or running or stopped:return
	epoch=round_id
	members=ids
	starting=true
	_refresh()
	crew=preload("res://mirror_show/crew.gd").new()
	crew.name="Ensemble"
	add_child(crew)
	g=Game.instantiate()
	g.name="Show"
	g.crew=crew
	crew.room=self
	crew.g=g
	add_child(g)
	g.false_star=star
	g.acts.code=code
	g.set_physics_process(false)
	g.set_process_input(false)
	g.hide()
	g.sound.hold(true)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	crew.mount()
	if not host:
		until=Time.get_ticks_msec()+30000
		loaded.rpc_id(1,epoch)

@rpc("any_peer","reliable")
func loaded(round_id:int):
	if not host or epoch!=round_id:return
	var id=multiplayer.get_remote_sender_id()
	if running and loading.has(id):
		loading.erase(id)
		if finishing():
			reject.rpc_id(id,"本关已经结算。")
			return
		members.append(id)
		crew.sync_roster()
		for peer in members:
			if peer!=1 and peer!=id and Route.connected(multiplayer,network,peer):roster_changed.rpc_id(peer,members)
		join_live.rpc_id(id,epoch,members,crew.progress())
		return
	if not starting or not waiting.has(id):return
	waiting.erase(multiplayer.get_remote_sender_id())
	if not waiting.is_empty():return
	for peer in members:
		if peer!=1:commit.rpc_id(peer,epoch)
	commit(epoch)

@rpc("authority","reliable")
func join_live(round_id:int,ids:Array,state:Dictionary):
	if host or epoch!=round_id or not starting:return
	members=ids
	crew.sync_roster()
	crew.catch_up(state)
	commit(round_id)

@rpc("authority","reliable")
func commit(round_id:int):
	if not starting or epoch!=round_id:return
	until=0
	starting=false
	running=true
	lobby.hide()
	g.desk.menu.attach_room(self,host)
	g.show()
	g.sound.hold(false)
	g.set_process_input(true)
	g.set_physics_process(true)
	if not g.testing:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func _gone(id):
	if not host or stopped:return
	pending.erase(id)
	loading.erase(id)
	if id not in members or finishing():return
	members.erase(id)
	waiting.erase(id)
	if running:
		crew.sync_roster()
		_publish.call_deferred()
	elif waiting.is_empty():
		if starting:
			for peer in members:
				if peer!=1:commit.rpc_id(peer,epoch)
			commit(epoch)
		else:start()

func _clear_game():
	until=0
	running=false
	waiting.clear()
	starting=false
	if is_instance_valid(g):
		crew.contacts.clear(crew.bodies)
		g.stop_sound()
		g.process_mode=Node.PROCESS_MODE_DISABLED
		g.queue_free()
		crew.queue_free()
	g=null
	crew=null
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	lobby.show()

# Once the host has committed the ending, everyone keeps their own receipt.
func finishing():
	return running and is_instance_valid(g) and (g.performing() or g.phase==g.ESCAPED)

func _lost():
	fail("与房主的连接已断开。")

func fail(reason):
	if stopped or finishing():return
	stopped=true
	_clear_game()
	_close_network()
	status.text=reason

func _process(_dt):
	if stopped:return
	if not internet and not LanStream.pump(network,multiplayer):
		_lost()
		return
	var now=Time.get_ticks_msec()
	if internet:
		internet.pump((now-last)*.001,multiplayer)
		last=now
		if finishing():return
		if internet.problem!="":fail(internet.problem);return
		if not internet.ready:status.text=internet.status
		elif host and not inherited and not running and not starting and not internet.room.is_empty():
			start()
		elif not host and network==null:_connect()
	for peer in loading.keys():
		if now>loading[peer]:
			loading.erase(peer)
			network.disconnect_peer(peer)
	for id in pending.keys():
		if now>pending[id]:
			pending.erase(id)
			network.disconnect_peer(id)
	if until>0 and now>until:fail("等待连接或加载超时。")

func _input(event):
	if host and internet and event is InputEventKey and event.pressed and not event.echo and event.ctrl_pressed and event.keycode==KEY_C:
		copy()
		get_viewport().set_input_as_handled()

func _unhandled_input(event):
	if running or not event is InputEventKey or not event.pressed or event.echo:return
	match event.keycode:
		KEY_ESCAPE:leave()
		KEY_C:
			if event.ctrl_pressed:copy()

func leave():
	stopped=true
	if is_instance_valid(g):g.stop_sound()
	get_tree().set_meta(Picker.PREVIEW_RETURN,Picker.Catalog.index_of(10))
	get_tree().change_scene_to_file("res://office.tscn")

func _exit_tree():
	stopped=true
	_close_network()

func _close_network():
	if internet:
		internet.close()
		internet=null
	if network:
		LanStream.stop(network)
		network.close()
		if multiplayer.multiplayer_peer==network:multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
		network=null
