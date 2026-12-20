extends RefCounted

# nohub handles short-lived, hidden invitations. noray assists with a direct
# UDP path and allocates a relay when the direct handshake times out.
const SERVICE = "foxssake.studio"
const GAME = "lc-extra-floor-19"
const SAFE = "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789_-"
const Wire = preload("res://office/wire.gd")
const HOST = 1
const REGISTER = 8809
const NEXT_DUTY := 7
var next_duty:=""
const TIMEOUT = 14.
# Existing snapshot/input clocks let us detect both directions independently.
# Keep the original 14 s disconnect deadline and cap relay allocations.
const WARN_AFTER = 1.2
const REPAIR_AFTER = 2.4
const REPAIR_SPACING = 4.5
const MAX_REPAIRS = 2
# Distinct room payloads keep standalone chapters out of the legacy Round.
const Route=preload("res://office/room_route.gd")
var invite_type:=Route.ROUND
# Only the menu's public join may dispatch a different known room type.
# Reconnects, the chapter 8 handoff and hosted rooms have a fixed protocol.
const AIRWELL_INVITE := Route.AIRWELL
const MIRROR_INVITE := Route.MIRROR
var discover_chapter := false
var lookup_sent := false
var pending_chapter := ""
var datagram_limit:=900
var notice = ""
var echo_stamp = -1
var last_echo = 0.
var repairs = 0
var repair_at = 0.
var probe = []
var challenge = PackedByteArray()
var retired = {}
var bootstrap_retry_at = -1.
var bootstrap_retries:=0
var attempt_started:=0.
var room = ""
var status = "正在查找公网房间服务"
var problem = ""
var host = false
var force_relay = false
var addr = ""
var elapsed = 0.
var ready = false
var resolve = -1
var sockets = []
var udp = PacketPeerUDP.new()
var oid = ""
var pid = ""
var remote = ""
var key = PackedByteArray()
var udp_ready = false
var next_register = 0.
var lobby_started = false
var lobby_hidden = false
var hub_ready = false
var connecting = false
var fallback = false
var direct_until = 0.
var direct = []
var relay = []
var candidates = {}
var routes = {}
var serial = 0
var nonce = 0
var last_rx = 0.
var last_seq = 0
var next_hello = 0.
var wire = Wire.new()
var rng = Crypto.new()
var rtt_ms = 0.
var path = ""
var jitter_ms = 0.
var server_clock = -1.
var frame_peak_ms = 0
var queue_peak = 0
var frame_sample = -1
var frame_until = 0
var queue_until = 0.

static func valid(text,n):
	if text.length()!=n: return false
	for c in text:
		if c not in SAFE: return false
	return true

func start(is_host,invite):
	host = is_host
	if not host:
		if not valid(invite,8): return ERR_INVALID_PARAMETER
		room = invite
	nonce = rng.generate_random_bytes(4).decode_u32(0) | 1
	resolve = IP.resolve_hostname_queue_item(SERVICE,IP.TYPE_IPV4)
	if resolve==IP.RESOLVER_INVALID_ID: return ERR_CANT_RESOLVE
	return OK

func fail(text):
	if problem.is_empty(): problem=text

# The public menu guest may retry registration twice inside the existing
# 26 second deadline. Never disturb a live room or resend a chapter lookup.
func _can_retry_bootstrap()->bool:
	if ready or lobby_started or connecting or remote!="" or problem!="":return false
	if discover_chapter and not host:
		return not lookup_sent and bootstrap_retries<2 and elapsed<18.
	return bootstrap_retries==0 and elapsed<12.

func retry_bootstrap(reason):
	if not _can_retry_bootstrap():
		fail(reason)
		return
	bootstrap_retries+=1
	bootstrap_retry_at=elapsed+(.8 if bootstrap_retries==1 else 1.4)
	status="房间服务暂时无响应，正在重试"
	for ch in sockets:
		ch.closed=true
		ch.tcp.disconnect_from_host()
	udp.close()
	addr=""
	oid=""
	pid=""
	udp_ready=false
	hub_ready=false
	lookup_sent=false
	next_register=0.

# The invite sockets only arrange new connections. Established players
# continue on authenticated UDP, with their own BYE and inactivity checks.
func service_lost(i):
	if not ready:
		retry_bootstrap("房间服务已断开，请重新连接")
		return
	if host and routes.is_empty() and room!="":
		fail("公网房间服务已断开，请重新建房")
		return
	sockets[i].closed=true
	sockets[i].tcp.disconnect_from_host()
	room=""

func command(i,line):
	if sockets.size()<=i or sockets[i].closed: return
	var tcp = sockets[i].tcp
	if tcp.get_status()==StreamPeerTCP.STATUS_CONNECTED:
		if tcp.put_data((line+"\n").to_ascii_buffer())!=OK: service_lost(i)

func connect_services():
	var state = IP.get_resolve_item_status(resolve)
	if state==IP.RESOLVER_STATUS_WAITING: return
	if state==IP.RESOLVER_STATUS_DONE: addr=IP.get_resolve_item_address(resolve)
	IP.erase_resolve_item(resolve)
	resolve=-1
	if addr.is_empty():
		retry_bootstrap("房间服务域名解析失败，请检查网络")
		return
	if udp.bind(0,"0.0.0.0")!=OK:
		fail("无法使用本机 UDP，请检查网络")
		return
	status="正在连接公网房间服务"
	for port in [8890,12980]:
		var tcp=StreamPeerTCP.new()
		sockets.append({tcp=tcp,started=false,closed=false,buffer=""})
		if tcp.connect_to_host(addr,port)!=OK:
			retry_bootstrap("暂时无法连接公网服务")
			return

func read_service(i):
	var ch=sockets[i]
	if ch.closed: return
	var tcp=ch.tcp
	tcp.poll()
	match tcp.get_status():
		StreamPeerTCP.STATUS_CONNECTING: return
		StreamPeerTCP.STATUS_CONNECTED:
			if not ch.started:
				ch.started=true
				tcp.set_no_delay(true)
				command(i,"register-host" if i==0 else "session/set-game?1 "+GAME)
		_:
			service_lost(i)
			return
	if ch.closed: return
	var size=tcp.get_available_bytes()
	if size<=0: return
	if size>8192: fail("房间服务响应异常"); return
	ch.buffer+=tcp.get_string(size)
	while not ch.closed and ch.buffer.contains("\n"):
		var line=ch.buffer.get_slice("\n",0)
		ch.buffer=ch.buffer.substr(line.length()+1)
		var fields=line.strip_edges().split(" ",false)
		if fields.size()<1: continue
		var arg=fields[1] if fields.size()>1 else ""
		if i==0: route_line(fields[0],arg)
		else: lobby_line(fields[0],arg)
	if ch.buffer.length()>2048: fail("房间响应过长")

func lobby_line(op,arg):
	if op.begins_with("!"):
		if host and ready: service_lost(1)
		elif host: fail("创建房间失败，请稍后重试")
		elif "Locked" in arg: fail("房间已满，请稍后再试")
		else: fail("找不到房间，请核对房间号和大小写。")
		return
	match op:
		".1":
			hub_ready=true
			if not host:
				status="正在准备公网连接" if discover_chapter else "正在核对房间号"
				if not discover_chapter:command(1,"lobby/join?4 "+room)
		".2":
			if not host or not valid(arg,8): fail("无法获取房间号"); return
			room=arg
			command(1,"lobby/hide?3 "+room)
		".3":
			if host and room!="": lobby_hidden=true
		".4":
			var parts=arg.split(".")
			if host or parts.size()!=3 or not valid(parts[1],21) or not valid(parts[2],32) or not parts[2].is_valid_hex_number():
				fail("版本不一致，请和房主使用同一版本。")
				return
			if parts[0]!=invite_type:
				if not discover_chapter or not Route.ROOMS.has(parts[0]):
					fail("房间类型不兼容，请和房主使用同一版试玩包。")
					return
				pending_chapter=parts[0]
			remote=parts[1]
			key=parts[2].hex_decode()

func route_line(op,arg):
	match op:
		"set-oid":
			if valid(arg,21): oid=arg
			else: fail("公网服务返回了无效地址")
		"set-pid":
			if arg.length()<=256: pid=arg
		"connect":
			var ip=arg.get_slice(":",0)
			var port=int(arg.get_slice(":",1))
			if not ip.is_valid_ip_address() or port<1024 or port>65535: return
			var first=int(ip.get_slice(".",0))
			if first==0 or first==10 or first==127 or first>=224 or ip.begins_with("169.254.") or ip.begins_with("192.168."): return
			if first==172 and int(ip.get_slice(".",1)) in range(16,32): return
			var target=[ip,port]
			if host:
				if candidates.size()<10:
					candidates[str(target)]={target=target,until=elapsed+5.,next=0.}
			elif not ready and not fallback:
				direct=target
		"connect-relay":
			var port=int(arg)
			if port>=1024 and port<=65535:
				var target=[addr,port]
				if host:
					# Keep a separate short-lived offer for every participant.
					if candidates.size()<10 or candidates.has(str(target)):
						candidates[str(target)]={target=target,until=elapsed+8.,next=0.,via_relay=true}
				elif not ready and fallback:
					relay=target
				elif ready and repairs>0:
					probe=target
					challenge=rng.generate_random_bytes(8)
					next_hello=elapsed
		"error","fail":
			if not host and not ready: fail("房主已离开或房间不可用")

func request_relay():
	fallback=true
	status="直连未完成，正在接入中继"
	command(0,"connect-relay "+remote)

func setup():
	if pending_chapter!="":return # Do not send a legacy HELLO before switching rooms.
	if pid!="" and elapsed>=next_register:
		next_register=elapsed+(10. if udp_ready else .62)
		send_to([addr,REGISTER],pid.to_ascii_buffer())
	if oid=="" or not hub_ready: return
	if host:
		# Create/hide and register the same UDP socket concurrently. The invite
		# is not shown or accepted by the game until both have succeeded.
		if not lobby_started:
			lobby_started=true
			status="正在生成房间号"
			key=rng.generate_random_bytes(16)
			command(1,"lobby/create?2 "+invite_type+"."+oid+"."+key.hex_encode())
		if lobby_hidden and udp_ready: ready=true
		return
	# The lobby can reply before the routing service even assigns an ID.
	# Keep bootstrap retries available until UDP registration is confirmed.
	if discover_chapter and not lookup_sent:
		if not udp_ready or pid=="":return
		lookup_sent=true
		status="正在核对房间号"
		command(1,"lobby/join?4 "+room)
		return
	if not udp_ready or remote=="" or ready: return
	if not connecting:
		connecting=true
		direct_until=elapsed+3.2
		status="正在连接房主"
		if force_relay: request_relay()
		else: command(0,"connect "+remote)
	if not fallback and elapsed>=direct_until: request_relay()
	if elapsed>=next_hello:
		next_hello=elapsed+.24
		var target=relay if not relay.is_empty() else direct
		if not target.is_empty(): send_packet(target,Wire.HELLO,nonce)

# A client may receive snapshots while the host hears none of its controls.
# Only a changed echo of an input timestamp confirms the upstream is alive.
func check_link():
	var silent=elapsed-minf(last_rx,last_echo)
	if silent<WARN_AFTER:
		notice=""
		repairs=0
		probe=[]
		challenge.clear()
		return
	if silent>TIMEOUT:
		fail("与房主失去连接，请重新加入")
		return
	notice="网络波动，正在恢复连接"
	if silent<REPAIR_AFTER: return
	if repairs<MAX_REPAIRS and elapsed>=repair_at and remote!="" and not sockets.is_empty() and not sockets[0].closed:
		repairs+=1
		repair_at=elapsed+REPAIR_SPACING
		next_register=elapsed
		command(0,"connect-relay "+remote)
	if repairs==0: return
	notice="网络波动，正在尝试中继"
	if not probe.is_empty() and elapsed>=next_hello:
		next_hello=elapsed+.24
		send_packet(probe,Wire.HELLO,nonce,challenge)

func switch_path(r,sender):
	# Only switch after a complete round trip. This INPUT confirms the move
	# to the host; normal steering repeats it if the first datagram is lost.
	path="中继"
	routes[nonce].target=sender
	probe=[]
	challenge.clear()
	steer(r)

func send_to(target,data):
	if udp.set_dest_address(target[0],target[1])==OK: udp.put_packet(data)

func send_packet(target,kind,token,body=PackedByteArray()):
	if target.is_empty() or key.is_empty(): return
	serial+=1
	var packet=PackedByteArray()
	packet.resize(12)
	packet.encode_u32(0,0x36434c00|kind)
	packet.encode_u32(4,token)
	packet.encode_u32(8,serial)
	packet.append_array(body)
	packet.append_array(rng.hmac_digest(HashingContext.HASH_SHA256,key,packet).slice(0,16))
	send_to(target,packet)

# Keep the local frame and UDP queue peaks separate from the RTT estimate.
# Samples stay in memory; no room numbers, addresses, or keys are logged.
func record_frame():
	var now=Time.get_ticks_msec()
	var gap=now-frame_sample
	if frame_sample>=0 and (now>=frame_until or gap>=frame_peak_ms):
		frame_peak_ms=gap
		frame_until=now+5000
	frame_sample=now

func diagnostics():
	var link="" if host else "抖动 %dms   "%roundi(jitter_ms)
	return link+"收包峰 %d   本机帧峰 %dms"%[queue_peak,frame_peak_ms]

func record_state(clock):
	# Relative variation, not clock synchronisation or inferred packet loss.
	var sent=clock-server_clock
	var received=elapsed-last_rx
	if server_clock>=0. and sent>0. and sent<.5 and received<.5:
		jitter_ms=lerpf(jitter_ms,minf(250.,absf(received-sent)*1000.),.14)
	elif sent<0. or received>=.5:
		jitter_ms=0.
	server_clock=clock

# Display only. Travel toward, never beyond, an authoritative position.
# Pace 20 Hz updates at normal movement speed instead of jumping a metre on
# a single late sprint update. Larger teleports and falls remain immediate.
func follow_confirmed(from:Vector3,to:Vector3,dt:float,player:Dictionary,escape:bool) -> Vector3:
	if dt<=0.: return from
	var speed:float=(8. if escape else 4.92) if player.fast else lerpf(4.2 if escape else 2.68,1.34,player.crouch)
	var gap=from.distance_to(to)
	# A sliding runner is marked crouching, not sprinting. At 20 Hz their
	# confirmed travel is ~35 cm per update versus ~7 cm for a crouch walk.
	# Let the display catch up without extrapolating or masking hard resets.
	if escape and not player.fast and player.crouch>0. and gap<1.5:
		speed=lerpf(speed,6.95,smoothstep(.14,.33,gap))
	if gap>maxf(1.5,speed*.46) or dt>.15 or player.down: return to
	var reserve=minf(.012,jitter_ms*.00028)
	var rate=speed*1.04+maxf(0.,gap-speed*(.05+reserve))*12.
	return from.move_toward(to,minf(gap*dt/(dt+reserve),minf(rate,speed*2.6)*dt))

func read_packets(r):
	var count=udp.get_available_packet_count()
	if elapsed>=queue_until or count>queue_peak:
		queue_peak=count
		queue_until=elapsed+5.
	for i in mini(64,count):
		var data=udp.get_packet()
		var sender=[udp.get_packet_ip(),udp.get_packet_port()]
		if sender==[addr,REGISTER]:
			if data==PackedByteArray([79,75]): udp_ready=true
			continue
		if key.is_empty() or data.size()<28 or data.size()>datagram_limit: continue
		if (data.decode_u32(0)&0xffffff00)!=0x36434c00: continue
		var kind=data[0]
		var token=data.decode_u32(4)
		var seq=data.decode_u32(8)
		if host:
			if not ready or (not routes.has(token) and not candidates.has(str(sender))): continue
		elif token!=nonce: continue
		elif ready and kind==Wire.PUNCH:
			# The direct path may still deliver newer states while controls
			# are lost. Echoes are scoped to this offer, not the state clock.
			if sender!=probe or data.size()!=36: continue
		elif seq<=last_seq: continue
		elif ready:
			if sender!=routes[nonce].target and (kind!=Wire.STATE or sender!=probe): continue
		elif sender!=direct and sender!=relay: continue
		var signed_part=data.slice(0,data.size()-16)
		var mac=rng.hmac_digest(HashingContext.HASH_SHA256,key,signed_part).slice(0,16)
		if not rng.constant_time_compare(mac,data.slice(data.size()-16)): continue
		var body=signed_part.slice(12)
		if host:
			client_packet(r,kind,token,seq,sender,body)
		elif kind==Wire.PUNCH:
			if ready and sender==probe and challenge.size()==8 and body==challenge:
				switch_path(r,sender)
		elif kind==NEXT_DUTY:
			if ready and r!=null and r.in_runout and r.outcome==r.WON and body.size()==8:
				var code:=body.get_string_from_ascii()
				if valid(code,8):
					next_duty=code
					return
		elif kind==Wire.FULL:
			fail("房间已满，最多四人")
		elif kind==Wire.BYE:
			fail("房主已结束值班")
		elif kind==Wire.STATE:
			if accept_datagram(sender,seq,body):continue
			if not wire.accept_state(r,body): continue
			record_state(r.time_passed)
			last_seq=seq
			last_rx=elapsed
			var stamp=body.decode_u32(0)
			if stamp!=echo_stamp:
				echo_stamp=stamp
				last_echo=elapsed
			if not ready:
				ready=true
				path="中继" if sender==relay else "直连"
				routes[nonce]={target=sender}
			elif sender!=routes[nonce].target:
				# A previous host implementation answers directly with STATE.
				switch_path(r,sender)
			rtt_ms=wire.ping_ms

func accept_datagram(_sender,_seq,_body)->bool:
	return false

func client_packet(r,kind,token,seq,sender,body):
	if token==0: return
	if kind==Wire.HELLO and not routes.has(token):
		if not body.is_empty() or retired.has(token) or candidates.get(str(sender),{}).get("until",-1.)<elapsed: return
		if r.peers.size()>=4:
			send_packet(sender,Wire.FULL,token)
			return
		var id=2
		while r.peers.has(id): id+=1
		routes[token]={target=sender,id=id,seen=elapsed,seq=seq,ack=0,stamp=0,notes=[],note_ack=0}
		r.add_player(id)
		r.notify("P%d 已加入值班组" % (r.peers[id].slot+1),"chime")
		if room!="" and r.peers.size()==4: command(1,"lobby/lock?5 "+room)
		return
	if not routes.has(token): return
	var peer=routes[token]
	if kind==Wire.HELLO:
		# Do not move a player on the service message or on a one-way HELLO.
		# A slow relay HELLO can trail several live direct inputs; its own
		# sequence is replay-checked separately. A new INPUT must still be fresh.
		var offer=candidates.get(str(sender),{})
		if body.size() not in [0,8]: return
		if sender==peer.target or not offer.get("via_relay",false) or offer.until<elapsed: return
		if seq<=peer.get("offer_seq",0) or seq+128<peer.seq: return
		for other in routes.values():
			if other.target==sender: return
		peer.offer=sender
		peer.offer_seq=seq
		peer.offer_until=elapsed+3.
		if body.is_empty(): send_packet(sender,Wire.STATE,token,wire.state(r,peer))
		else: send_packet(sender,Wire.PUNCH,token,body)
		return
	if seq<=peer.seq: return
	var switching=peer.target!=sender
	if switching and (kind!=Wire.INPUT or peer.get("offer",[])!=sender or peer.offer_until<elapsed or seq<=peer.offer_seq): return
	if kind==Wire.BYE:
		drop(r,token)
		return
	if kind!=Wire.INPUT or not wire.accept_input(r,peer,body): return
	if switching:
		peer.target=sender
		peer.offer=[]
	peer.seq=seq
	peer.seen=elapsed

func drop(r,token):
	var peer=routes[token]
	if room!="" and r.peers.size()==4: command(1,"lobby/unlock?6 "+room)
	routes.erase(token)
	# A delayed HELLO must not resurrect a departed player in an empty slot.
	retired[token]=elapsed+TIMEOUT
	r._left(peer.id)

func poll(r,dt):
	elapsed+=dt
	if bootstrap_retry_at>=0.:
		if elapsed<bootstrap_retry_at: return
		bootstrap_retry_at=-1.
		attempt_started=elapsed
		sockets.clear()
		IP.clear_cache(SERVICE)
		resolve=IP.resolve_hostname_queue_item(SERVICE,IP.TYPE_IPV4)
		if resolve==IP.RESOLVER_INVALID_ID: fail("房间服务域名解析失败，请检查网络")
	if resolve>=0: connect_services()
	if not ready and elapsed>26.:
		if not udp_ready and pid!="": fail("未收到 UDP 回应，请尝试更换网络")
		elif discover_chapter and not lookup_sent: fail("公网注册超时，请用原房间号重试")
		elif fallback: fail("直连和中继均超时，请尝试更换网络")
		else: fail("连接超时，请检查网络或让好友重新开房")
	if problem!="" or addr=="": return
	for i in sockets.size(): read_service(i)
	if problem!="" or addr=="": return
	read_packets(r)
	setup()
	# Process any buffered registration response before deciding it stalled.
	if addr!="" and elapsed-attempt_started>=8. and _can_retry_bootstrap():
		retry_bootstrap("房间服务握手超时")
		return
	if not ready: return
	if host:
		if not retired.is_empty():
			for token in retired.keys():
				if elapsed>retired[token]: retired.erase(token)
		for k in candidates.keys():
			var candidate=candidates[k]
			if elapsed>candidate.until:
				candidates.erase(k)
			elif elapsed>=candidate.next:
				candidate.next=elapsed+.35
				send_packet(candidate.target,Wire.PUNCH,0)
		for token in routes.keys():
			if elapsed-routes[token].seen>TIMEOUT: drop(r,token)
	else: check_link()

func announce_shift(code:String):
	if not host or not ready or not valid(code,8):return
	for token in routes:
		send_packet(routes[token].target,NEXT_DUTY,token,code.to_ascii_buffer())

func snapshot(r):
	for token in routes:
		var peer=routes[token]
		send_packet(peer.target,Wire.STATE,token,wire.state(r,peer))

func steer(r):
	if ready: send_packet(routes[nonce].target,Wire.INPUT,nonce,wire.input(r))

func notify(message,clip,location):
	wire.note_id+=1
	for peer in routes.values():
		if peer.notes.size()>=8: peer.notes.pop_front()
		peer.notes.append([wire.note_id,message,clip,location])

func close():
	if resolve>=0: IP.erase_resolve_item(resolve)
	resolve=-1
	for token in routes:
		for i in 3: send_packet(routes[token].target,Wire.BYE,token)
	if host and room!="": command(1,"lobby/delete?7 "+room)
	for ch in sockets: ch.tcp.disconnect_from_host()
	sockets.clear()
	routes.clear()
	udp.close()
