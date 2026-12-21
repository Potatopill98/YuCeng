extends SceneTree
## Headless regression for the room-code and fallback state machines.
const Route=preload("res://office/room_route.gd")
const Tunnel=preload("res://office/invite_tunnel.gd")
const Stream=preload("res://office/room_stream.gd")
const LanStream=preload("res://office/lan_stream.gd")
var checks:=0
var errors:=0

class Probe:
	extends "res://office/internet.gd"
	var commands:=[]
	var sent:=[]
	func command(_i,line):commands.append(line)
	func send_packet(target,kind,_token,_body=PackedByteArray()):sent.append([target,kind])

func check(ok:bool,label:String):
	checks+=1
	if not ok:
		errors+=1
		push_error(label)

func guest():
	var net=Probe.new()
	net.oid="guest"
	net.addr="203.0.113.2"
	net.remote="host"
	net.udp_ready=true
	net.hub_ready=true
	net.can_probe_lan=false
	net.nonce=37
	return net

func _initialize():
	var cards=[{friendly="VMware Network Adapter",addresses=["192.168.12.1"]},
		{friendly="Ethernet",addresses=["10.23.1.4","169.254.4.1"]},
		{friendly="WLAN",addresses=["172.20.10.9","::1","127.0.0.1"]}]
	check(Route.lan_addresses(cards)==["172.20.10.9","10.23.1.4"],"wireless first and physical fallback")
	check(Route.lan_addresses(cards.slice(0,1))==["192.168.12.1"],"virtual-only private network")
	check(not Route.local_v4("172.32.0.2") and not Route.local_v4("172.15.0.1"),"private address limits")
	var n=guest()
	n.setup()
	check(n.commands==["connect host"],"direct first")
	n.route_line("connect","192.168.2.3:2415")
	check(n.direct.is_empty(),"do not trust private endpoints in service data")
	n.elapsed=3.21
	n.setup()
	check(n.relay_requests==1 and "未分配" in n.timeout_reason(),"no offer")
	n.route_line("connect-relay","32100")
	check("无回包" in n.timeout_reason(),"no reply")
	n.elapsed=8.22
	n.setup()
	n.route_line("connect-relay","32101")
	n.route_line("connect","203.0.113.1:2770")
	n.sent.clear()
	n.setup()
	check(n.sent.size()==3 and n.relay_requests==2,"late direct and two relay offers")
	check(n.join_path([n.addr,32100])=="中继","older relay reply still recognized")
	n.elapsed=13.3
	n.setup()
	n.elapsed=19.
	n.setup()
	check(n.relay_requests==3 and n.commands.size()==4,"bounded retry count")
	n.poll(null,7.1)
	check("无回包" in n.problem,"overall time limit")
	var forced=guest()
	forced.force_relay=true
	forced.can_probe_lan=true
	forced.setup()
	forced.route_line("connect","203.0.113.1:2770")
	check(forced.relay_requests==1 and forced.direct.is_empty() and forced.local_attempts==0,"forced relay only")
	forced.ready=true
	forced.elapsed=9.
	forced.setup()
	check(forced.relay_requests==1,"stop reallocation after join")
	var local=guest()
	local.can_probe_lan=true
	local.local_until=2.
	local.local_challenge=PackedByteArray([1,2,3,4,5,6,7,8])
	var proof=PackedByteArray([2])+local.local_challenge
	var host=["10.5.0.4",Route.PORT]
	local._nearby_packet(host,37,PackedByteArray([2,0,0,0,0,0,0,0,0]))
	local._nearby_packet(["203.0.113.5",Route.PORT],37,proof)
	local._nearby_packet(host,38,proof)
	check(local.nearby.is_empty(),"reject stale or foreign discovery")
	local._nearby_packet(host,37,proof,true)
	check(local.local_hint==host and local.nearby.is_empty(),"discovery socket cannot admit a player")
	local._discover_nearby()
	check(local.sent.size()==1 and local.sent[0][0]==host,"recheck on the game socket")
	local._nearby_packet(host,37,proof)
	check(local.join_path(host)=="同网直连" and local.nearby==host,"verified host on LAN")
	var server=Probe.new()
	server.host=true
	server.addr=n.addr
	var first=[n.addr,31999]
	var second=[n.addr,32000]
	var peer={target=host,seq=4}
	server.routes[37]=peer
	server.route_line("connect-relay","31999")
	server.route_line("connect-relay","32000")
	check(server.remember_offer(peer,second,8,true) and server.remember_offer(peer,first,7,true),"out of order offers")
	check(not server.remember_offer(peer,first,7,true) and not server.confirms_offer(peer,first,7),"ignore stale input and duplicate hello")
	check(server.confirms_offer(peer,second,9) and server.confirms_offer(peer,first,9) and peer.target==host,"confirmation does not prematurely switch")
	server.elapsed=3.1
	check(not server.confirms_offer(peer,first,10),"expired offer")
	var early=Probe.new()
	early.discover_chapter=true
	early.room="ABCDEF12"
	early.can_probe_lan=false
	early.lobby_line(".1","")
	early.lobby_line(".1","")
	check(early.lookup_sent and early.commands==["lobby/join?4 ABCDEF12"],"lookup once before UDP")
	early.lobby_line(".4",Route.ROUND+"."+"g".repeat(21)+"."+"a".repeat(32))
	early.setup()
	check(early.local_started and not early.connecting and early.relay_requests==0,"local path before external UDP registration")
	early.nearby=host
	early.elapsed=.4
	early.setup()
	check(early.sent.size()==1 and early.sent[0][0]==host,"local HELLO without external UDP")
	early.oid="guest"
	early.udp_ready=true
	early.setup()
	check(early.connecting and early.commands.size()==2,"late registration opens WAN path")
	var limited=Probe.new()
	limited.host=true
	limited.oid="host"
	limited.hub_ready=true
	limited.lobby_started=true
	limited.lobby_hidden=true
	limited.elapsed=5.1
	limited.can_probe_lan=false
	limited.setup()
	check(not limited.ready,"no local-only host when port was busy")
	limited.can_probe_lan=true
	limited.setup()
	check(limited.ready and limited.limited_host,"local-only hosting clearly marked")
	limited.udp_ready=true
	limited.setup()
	check(not limited.limited_host and limited.ready,"upgrade when registration recovers")
	var peer_net:=ENetMultiplayerPeer.new()
	LanStream.attach(peer_net,false,"203.0.113.9")
	check(not peer_net.has_meta(LanStream.STATE),"never try arbitrary public TCP endpoints")
	LanStream.attach(peer_net,false,"192.168.1.5")
	check(peer_net.has_meta(LanStream.STATE) and LanStream.label(peer_net)=="局域网 UDP","private LAN defaults to UDP")
	LanStream.stop(peer_net)
	check(not peer_net.has_meta(LanStream.STATE),"cancellation clears pending TCP")
	for tag in [Route.AIRWELL,Route.MIRROR]:
		var pending=Probe.new()
		pending.room="ABCDEF12"
		pending.discover_chapter=true
		pending.lobby_line(".1","")
		pending.lobby_line(".4",tag+"."+"r".repeat(21)+"."+"b".repeat(32))
		var local_tunnel=Tunnel.new()
		check(local_tunnel.take_invitation(pending)==OK and not local_tunnel.udp_ready and local_tunnel.invite_type==tag,"handoff before UDP "+tag)
		local_tunnel.close()
		pending.close()
		var source=guest()
		source.discover_chapter=true
		source.regional=Stream.new()
		source.room="ABCDEF12"
		source.regional.control("OK ABCDEF12 "+tag+" "+"a".repeat(32),source,null)
		var tunnel=Tunnel.new()
		check(tunnel.take_invitation(source)==OK and tunnel.invite_type==tag and tunnel.regional.admitted and not source.regional,"transfer "+tag)
		tunnel.close()
		source.close()
	print("ROOM_JOIN checks=",checks," failures=",errors)
	quit(errors)
