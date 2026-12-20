extends RefCounted
## Move an already settled crew into a fresh chapter room. The old Round stays
## live until the new invitation is ready. Never carry gameplay packets across.
const Tunnel=preload("res://office/invite_tunnel.gd")
var pending:Tunnel
var active:=false
var sent_at:=0
var repeat_at:=0
var message:=""

func start(r):
	if active:return
	active=true
	message="正在准备换气层房间…"
	if r.internet:
		pending=Tunnel.new()
		if pending.open(true,"",0)!=OK:cancel("建房失败，按 Enter 重试")

func cancel(reason:=""):
	if pending:pending.close()
	pending=null
	active=false
	sent_at=0
	repeat_at=0
	message=reason

func tick(r,dt:float)->bool:
	var now:=Time.get_ticks_msec()
	if not r.host:
		if r.internet:return r.internet.next_duty!=""
		if not r.next_duty:return false
		# Let ENet flush confirmation before disposing of the old peer.
		if not sent_at:sent_at=now
		return now-sent_at>=350
	if not active:return false
	if pending:
		pending.poll(null,dt)
		if pending.problem!="":
			cancel("房间服务暂不可用，按 Enter 重试")
			return false
		if not pending.ready:return false
		if not Tunnel.valid(pending.room,8):
			cancel("未取得房间号，按 Enter 重试")
			return false
	if not sent_at:
		sent_at=now
		message="正在通知队友前往换气层…"
		if not pending:
			r.shift_announced=true
			r.sync_progress()
	if not pending:
		var waiting:=false
		for id in r.peers:
			if id==r.me or r.shift_acks.has(id):continue
			waiting=true
			if now>=repeat_at and id in r.multiplayer.get_peers():r.next_shift.rpc_id(id)
		if not waiting:return true
		if now>=repeat_at:repeat_at=now+250
		# A stalled or disconnected client can rejoin using the host address.
		return now-sent_at>=6000
	if now>=repeat_at:
		r.internet.announce_shift(pending.room)
		repeat_at=now+100
	return now-sent_at>=1250

func take_tunnel():
	var prepared=pending
	pending=null
	active=false
	return prepared
