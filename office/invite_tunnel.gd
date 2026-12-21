extends "res://office/internet.gd"
## Authenticated invitation transport for the existing chapter ENet room.
## Only the fixed, local ENet endpoint can exchange gameplay datagrams.
## The existing ENet channels own delivery, ordering, and the chapter handshake.
const LOCAL := "127.0.0.1"
var endpoint:=0
var bridge:PacketPeerUDP
var next_ping:=0.
var closed_ports:Array[int]=[]

func _init():
	invite_type=AIRWELL_INVITE
	datagram_limit=1450

# Move the already registered sockets before any gameplay handshake.
# Keep the same public UDP mapping and do not redeem the invitation twice.
func take_invitation(source)->Error:
	if source.host or not source.lookup_sent or source.key.size()!=16 or source.remote=="" or source.ready or source.connecting or source.problem!="" or not Route.ROOMS.has(source.pending_chapter):
		return ERR_INVALID_PARAMETER
	bridge=PacketPeerUDP.new()
	if bridge.bind(0,LOCAL)!=OK:return ERR_CANT_CREATE
	invite_type=source.pending_chapter
	room=source.room
	nonce=source.nonce
	addr=source.addr
	oid=source.oid
	pid=source.pid
	remote=source.remote
	key=source.key
	elapsed=source.elapsed
	next_register=source.next_register
	route_retry_at=source.route_retry_at
	route_retries=source.route_retries
	lookup_sent=source.lookup_sent
	can_probe_lan=source.can_probe_lan
	regional=source.regional
	source.regional=null
	udp_ready=source.udp_ready
	hub_ready=source.hub_ready
	sockets=source.sockets
	udp=source.udp
	source.sockets=[]
	source.udp=PacketPeerUDP.new()
	source.pending_chapter=""
	source.key=PackedByteArray()
	status="已识别房间，正在连接房主"
	return OK

func open(as_host:bool,code:String,local_port:int)->Error:
	endpoint=local_port
	if not as_host:
		bridge=PacketPeerUDP.new()
		if bridge.bind(0,LOCAL)!=OK:return ERR_CANT_CREATE
	return start(as_host,code)

func pump(dt:float,api:SceneMultiplayer=null):
	poll(null,dt)
	if host and not closed_ports.is_empty() and api!=null:
		_release_bridges(api)
	if not ready or problem!="":return
	for token in routes:
		var row:Dictionary=routes[token]
		var socket:PacketPeerUDP=row.socket
		for i in mini(48,socket.get_available_packet_count()):
			var payload:=socket.get_packet()
			if socket.get_packet_ip()!=LOCAL or socket.get_packet_port()!=endpoint:continue
			if payload.size()>=2 and payload.size()<=1400:
				send_packet(row.target,Wire.STATE if host else Wire.INPUT,token,payload)
	if not host and elapsed>=next_ping:
		next_ping=elapsed+.7
		send_packet(routes[nonce].target,Wire.INPUT,nonce)

func accept_datagram(sender,seq,body)->bool:
	if not ready:
		if not body.is_empty():return true
		ready=true
		path=join_path(sender)
		routes[nonce]={target=sender,socket=bridge}
	if routes[nonce].target!=sender:return true
	last_seq=seq
	last_rx=elapsed
	if body.is_empty():last_echo=elapsed
	elif endpoint>0 and body.size()>=2:bridge.put_packet(body)
	return true

func switch_path(_r,sender):
	probe=[]
	challenge.clear()
	path="中继"
	routes[nonce].target=sender
	send_packet(sender,Wire.INPUT,nonce)

func client_packet(_r,kind,token,seq,sender,body):
	if endpoint==0 or token==0 or retired.has(token):return
	if not routes.has(token):
		if kind!=Wire.HELLO or not body.is_empty() or candidates.get(str(sender),{}).get("until",-1.)<elapsed:return
		if routes.size()>=3:
			send_packet(sender,Wire.FULL,token)
			return
		var socket:=PacketPeerUDP.new()
		if socket.bind(0,LOCAL)!=OK:return
		socket.connect_to_host(LOCAL,endpoint)
		routes[token]={target=sender,socket=socket,seq=-1,seen=elapsed}
	var peer:Dictionary=routes[token]
	if seq<=peer.seq:return
	if peer.target!=sender:
		if kind==Wire.HELLO and body.size() in [0,8] and remember_offer(peer,sender,seq,body.is_empty()):
			if body.is_empty():send_packet(sender,Wire.STATE,token)
			else:send_packet(sender,Wire.PUNCH,token,body)
			return
		if kind!=Wire.INPUT or not confirms_offer(peer,sender,seq):return
		peer.target=sender
		peer.erase("offers")
	peer.seq=seq
	if kind==Wire.BYE:
		drop(null,token)
		return
	if kind!=Wire.INPUT and kind!=Wire.HELLO:return
	peer.seen=elapsed
	if body.is_empty():send_packet(sender,Wire.STATE,token)
	elif kind==Wire.INPUT and body.size()>=2:peer.socket.put_packet(body)

# A WAN BYE (or a route timeout) closes the local bridge. Its ENet peer
# otherwise waits for a second, independent timeout on a dead loopback port.
func _release_bridges(api:SceneMultiplayer):
	var net=api.multiplayer_peer as ENetMultiplayerPeer
	if net==null:return
	for id in api.get_peers():
		if not Route.connected(api,net,id):continue
		var link=net.get_peer(id)
		if link.get_remote_port() not in closed_ports:continue
		net.disconnect_peer(id,true)
		# Forced disconnects do not signal the scene's multiplayer adapter.
		if api.get_peers().has(id):net.peer_disconnected.emit(id)
	closed_ports.clear()

func drop(_r,token):
	if host:closed_ports.append(routes[token].socket.get_local_port())
	routes[token].socket.close()
	routes.erase(token)
	retired[token]=elapsed+TIMEOUT

func close():
	for row in routes.values():row.socket.close()
	if bridge!=null:bridge.close()
	super.close()
