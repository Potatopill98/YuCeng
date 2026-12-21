extends RefCounted
## Optional private regional transport. The game still owns all gameplay,
## the four-player limit and the authenticated datagram protocol.
const CONFIG="yuceng-relay.json"
const ROUTER="regional"
const PORT=443
const PACKET_CAP=1450
const QUEUE_CAP=65536
var ws:=WebSocketPeer.new()
var login:=""
var admitted:=false
var frames:=[]
var members:={}

static func config_path()->String:
	var override:=OS.get_environment("YUCENG_RELAY_CONFIG")
	if override!="":return override
	if OS.has_feature("editor"):return ""
	var file:=OS.get_executable_path().get_base_dir().path_join(CONFIG)
	return file if FileAccess.file_exists(file) else ""

func start(file:String,net)->Error:
	var src:=FileAccess.open(file,FileAccess.READ)
	if src==null or src.get_length()>4096:return ERR_FILE_CANT_READ
	var cfg=JSON.parse_string(src.get_as_text())
	if not cfg is Dictionary:return ERR_INVALID_DATA
	var host:=str(cfg.get("host",""))
	var port:=int(cfg.get("port",PORT))
	var token:=str(cfg.get("token",""))
	if host.is_empty() or host.length()>253 or port<1 or port>65535:return ERR_INVALID_PARAMETER
	for c in host:
		if c not in "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.-":return ERR_INVALID_PARAMETER
	if token.length()<24 or token.length()>96 or not net.valid(token,token.length()):return ERR_INVALID_PARAMETER
	var options:=TLSOptions.client()
	if cfg.get("private_ca",false)==true:
		var ca:=X509Certificate.new()
		if ca.load(file.get_base_dir().path_join("yuceng-room.crt"))!=OK:return ERR_INVALID_DATA
		options=TLSOptions.client(ca,"room.yuceng.test")
	ws.max_queued_packets=256
	ws.outbound_buffer_size=QUEUE_CAP
	ws.inbound_buffer_size=QUEUE_CAP*2
	login="YC1 "+token+(" HOST "+net.invite_type if net.host else " JOIN "+net.room)
	return ws.connect_to_url("wss://%s:%d/room"%[host,port],options)

func control(line:String,net,r):
	var msg:=line.split(" ",false)
	if msg.size()==2 and msg[0]=="ERR":
		var errors:={"FULL":"房间已满，最多四人","MISSING":"房间不存在或房主已退出","AUTH":"专属中继配置不匹配","BUSY":"专属中继繁忙，请稍后重试"}
		net.fail(errors.get(msg[1],"专属中继未能建立连接"))
		return
	if not admitted:
		if msg.size()!=4 or msg[0]!="OK" or not net.valid(msg[1],8) or not net.valid(msg[3],32) or not msg[3].is_valid_hex_number():
			net.fail("专属中继响应无效")
			return
		if not net.host and msg[1]!=net.room:
			net.fail("房间号不匹配")
			return
		if msg[2]!=net.invite_type:
			if net.host or not net.discover_chapter or not net.Route.ROOMS.has(msg[2]):
				net.fail("房间类型不兼容，请使用同一版试玩包")
				return
			net.pending_chapter=msg[2]
		net.key=msg[3].hex_decode()
		net.room=msg[1]
		net.udp_ready=true # The invitation transport is ready for chapter handoff.
		net.hub_ready=true
		net.lookup_sent=true
		net.remote=ROUTER
		net.status="专属中继已连接，正在同步房间"
		net.ready=net.host
		admitted=true
		return
	if not net.host or msg.size()!=2 or not msg[1].is_valid_int():return
	var id:=int(msg[1])
	if id<2 or id>2147483647:return
	var target:=[ROUTER,id]
	if msg[0]=="ENTER" and members.size()<3:
		members[id]=true
		net.candidates[str(target)]={target=target,until=net.elapsed+20.,next=net.elapsed+21.}
	elif msg[0]=="LEFT":
		members.erase(id)
		net.candidates.erase(str(target))
		for token in net.routes.keys():
			if net.routes[token].target==target:net.drop(r,token)

func poll(net,r):
	ws.poll()
	if not net.ready and net.elapsed>26.:
		net.fail("专属中继同步超时，请核对地址和全队配置")
		return
	if ws.get_ready_state()==WebSocketPeer.STATE_CONNECTING:return
	if not login.is_empty() and ws.get_ready_state()==WebSocketPeer.STATE_OPEN:
		if ws.send_text(login)!=OK:net.fail("专属中继登录失败")
		login=""
	for i in mini(64,ws.get_available_packet_count()):
		var data:=ws.get_packet()
		if ws.was_string_packet():
			control(data.get_string_from_ascii(),net,r)
			if not net.problem.is_empty():return
		elif admitted and data.size()>=32 and data.size()<=PACKET_CAP+4:
			var id:=data.decode_u32(0)
			if (id==1 and not net.host) or (net.host and members.has(id)):
				frames.append([[ROUTER,id],data.slice(4)])
	if ws.get_ready_state()!=WebSocketPeer.STATE_OPEN:
		net.fail("专属中继连接中断，请重新加入" if admitted else "专属中继连接失败，请检查地址及证书")

func send(target,data:PackedByteArray):
	if not admitted or target.size()!=2 or target[0]!=ROUTER or data.size()>PACKET_CAP:return
	if ws.get_ready_state()!=WebSocketPeer.STATE_OPEN:return
	# Drop superseded snapshots instead of letting a slow TCP link build a backlog.
	if ws.get_current_outbound_buffered_amount()>QUEUE_CAP/2:return
	var frame:=PackedByteArray()
	frame.resize(4)
	frame.encode_u32(0,target[1])
	frame.append_array(data)
	ws.put_packet(frame)

func close():
	if ws.get_ready_state()==WebSocketPeer.STATE_OPEN:ws.close()
	login=""
	frames.clear()
	members.clear()
