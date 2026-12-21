extends RefCounted
## An optional fallback for explicit private-IP LAN rooms. ENet still
## owns the entire session, including RPCs, seats and chapter handoffs.
const Route=preload("res://office/room_route.gd")
const LOCAL="127.0.0.1"
const STATE=&"yc_lan_link"
const USED=&"yc_lan_tcp"
const START_AFTER=1500
# Three guests can each have one half-open UDP attempt and one live
# transport, plus a full round of replacements before ENet times out.
const TRANSPORT_CAP=12
const MAX_FRAME=1500
const MAX_BUFFER=65536
const REQUEST="YC12-LAN?"
const ACCEPT="YC12-LAN!"
var listeners:Array[TCPServer]=[]
var clients:=[]
var destination:=""
var channels:=0
var start_at:=0
var host:=false
var attempted:=false

class Link:
	var tcp:StreamPeerTCP
	var udp:PacketPeerUDP
	var rx:=PackedByteArray()
	var tx:=PackedByteArray()
	var expiry:=0
	var initialized:=false
	func _init(peer:StreamPeerTCP,now:int):
		tcp=peer
		expiry=now+3500
	func close():
		if udp:udp.close()
		tcp.disconnect_from_host()

# Keep the transport on the ENet peer, which moves between the office,
# airwell and mirror scenes. Never start a TCP listener for a public room.
static func attach(net:ENetMultiplayerPeer,server:bool,address:String,count:=0,loopback_only:=false):
	if net.has_meta(STATE):return
	if not server and address!=LOCAL and not Route.local_v4(address):return
	var state=new()
	state.host=server
	state.channels=count
	state.destination=address
	state.start_at=Time.get_ticks_msec()+START_AFTER
	if server:
		var ips:=[LOCAL]
		if not loopback_only:ips.append_array(Route.lan_addresses().slice(0,2))
		for ip in ips:
			var listener:=TCPServer.new()
			if listener.listen(Route.PORT,ip)==OK:state.listeners.append(listener)
		if state.listeners.is_empty():return
	net.set_meta(STATE,state)

static func label(net)->String:
	return "局域网 TCP" if net and net.get_meta(USED,false) else "局域网 UDP"

static func stop(net):
	if not net or not net.has_meta(STATE):return
	var state=net.get_meta(STATE)
	for listener in state.listeners:listener.stop()
	for link in state.clients:link.close()
	net.remove_meta(STATE)

static func pump(net,api)->bool:
	if not net or not net.has_meta(STATE):return true
	var state=net.get_meta(STATE)
	return state._tick(net,api,Time.get_ticks_msec())

func _tick(net:ENetMultiplayerPeer,api:SceneMultiplayer,now:int)->bool:
	if host:
		for server in listeners:
			if not server.is_connection_available():continue
			var peer:=server.take_connection()
			if not peer:continue
			var ip:=peer.get_connected_host()
			if clients.size()>=6 or (ip!=LOCAL and not Route.local_v4(ip)):
				peer.disconnect_from_host()
				continue
			clients.append(Link.new(peer,now))
	elif not net.get_meta(USED,false):
		# Never replace a working UDP session. A late UDP success while
		# TCP is handshaking wins without creating a second game seat.
		if net.get_connection_status()!=MultiplayerPeer.CONNECTION_CONNECTING:
			stop(net)
			return true
		if now<start_at:return true
		if not attempted:
			attempted=true
			var peer:=StreamPeerTCP.new()
			if peer.connect_to_host(destination,Route.PORT)==OK:clients.append(Link.new(peer,now))
	for i in range(clients.size()-1,-1,-1):
		var link:Link=clients[i]
		if _pump_link(link,net,now):continue
		clients.remove_at(i)
		var port:=link.udp.get_local_port() if link.udp and link.udp.is_bound() else 0
		link.close()
		if host and port!=0:
			# A lost TCP client must not keep its ENet seat until timeout.
			for id in api.get_peers():
				if not Route.connected(api,net,id):continue
				var p:=net.get_peer(id)
				if p.get_remote_address()!=LOCAL or p.get_remote_port()!=port:continue
				# Signal the ENet peer so SceneMultiplayer also clears its
				# internal RPC recipient list before the room broadcasts.
				net.disconnect_peer(id,true)
				if api.get_peers().has(id):net.peer_disconnected.emit(id)
				break
		elif not host and net.get_meta(USED,false):return false
	return true

func _open_local(link:Link,net:ENetMultiplayerPeer)->bool:
	link.udp=PacketPeerUDP.new()
	if link.udp.bind(0,LOCAL)!=OK:return false
	if host:
		if link.udp.connect_to_host(LOCAL,Route.PORT)!=OK:return false
		link.tx.append_array(ACCEPT.to_ascii_buffer())
	else:
		if net.get_connection_status()!=MultiplayerPeer.CONNECTION_CONNECTING:return false
		var reserve:=PacketPeerUDP.new()
		if reserve.bind(0,LOCAL)!=OK:return false
		var local_port:=reserve.get_local_port()
		reserve.close()
		if link.udp.connect_to_host(LOCAL,local_port)!=OK:return false
		net.close()
		net.set_bind_ip(LOCAL)
		net.set_meta(USED,true)
		if net.create_client(LOCAL,link.udp.get_local_port(),channels,0,0,local_port)!=OK:return false
	return true

func _pump_link(link:Link,net:ENetMultiplayerPeer,now:int)->bool:
	if now>link.expiry:return false
	var tcp:=link.tcp
	if tcp.poll()!=OK:return false
	if tcp.get_status()==StreamPeerTCP.STATUS_CONNECTING:return true
	if tcp.get_status()!=StreamPeerTCP.STATUS_CONNECTED:return false
	if not link.initialized:
		link.initialized=true
		tcp.set_no_delay(true)
		if not host:link.tx=REQUEST.to_ascii_buffer()
	var available:=mini(tcp.get_available_bytes(),MAX_BUFFER-link.rx.size())
	if available>0:
		var result:=tcp.get_partial_data(available)
		if result[0]!=OK:return false
		link.rx.append_array(result[1])
	if not link.udp:
		var preface:PackedByteArray=(REQUEST if host else ACCEPT).to_ascii_buffer()
		if link.rx.size()>=preface.size():
			if link.rx.slice(0,preface.size())!=preface or not _open_local(link,net):return false
			link.rx=link.rx.slice(preface.size())
			link.expiry=now+14000
	if link.udp:
		var offset:=0
		for i in 64:
			if link.rx.size()-offset<2:break
			var length:=link.rx.decode_u16(offset)
			if length<2 or length>MAX_FRAME:return false
			if link.rx.size()-offset<length+2:break
			offset+=2
			if link.udp.put_packet(link.rx.slice(offset,offset+length))!=OK:return false
			offset+=length
			link.expiry=now+14000
		if offset>0:link.rx=link.rx.slice(offset)
		for i in mini(64,link.udp.get_available_packet_count()):
			var data:=link.udp.get_packet()
			if data.size()<2 or data.size()>MAX_FRAME:continue
			var at:=link.tx.size()
			if at+2+data.size()>MAX_BUFFER:return false
			link.tx.resize(at+2)
			link.tx.encode_u16(at,data.size())
			link.tx.append_array(data)
	if not link.tx.is_empty():
		var written:=tcp.put_partial_data(link.tx)
		if written[0]!=OK:return false
		link.tx=link.tx.slice(written[1])
	return true
