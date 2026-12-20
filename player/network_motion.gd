extends RefCounted
## Guest-side motion only. The authority never accepts positions from this
## component. The caller steps the real chapter controller once per physics tick.
const MAX_SAVED := 128
const DEAD_ZONE := .038
const HARD_LIMIT := 1.55
const SILENCE := .48
var clock := 0.
var last_frame := -1.
var last_server := -1.
var last_ack := 0
var rtt_ms := 0.
var jitter_ms := 0.
var error_m := 0.
var resets := 0
var correction := Vector3.ZERO
var shifted := Vector3.ZERO
var saved := {}
var streams := {}
var stalled := false
var synced := false
var _contacts=preload("res://office/peer_collision.gd").new()
var _capsules:Dictionary={}
var _proxies:Dictionary={}
var _last_ack_time:=-1.
var _display_clock:=-1.
var _anchor := Vector3.INF
var _label:Label
var _next_update := 0.
var _held := false

# Peer capsules only interact with the speculative local body. Use the
# latest confirmed poses for contacts, never the delayed render positions.
func obstacles(body:CharacterBody3D,me:int,others:Dictionary) -> void:
	if not _capsules.is_empty() and _capsules.get(me)!=body:clear_contacts()
	_capsules[me]=body
	for id in _proxies.keys():
		if others.has(id):continue
		_contacts.remove_member(id,_proxies[id])
		_proxies[id].queue_free()
		_proxies.erase(id)
		_capsules.erase(id)
	var active:Dictionary={}
	active[me]={}
	for id in others:
		if id==me:continue
		if not _proxies.has(id):
			var proxy=preload("res://player/motion.gd").new()
			body.get_parent().add_child(proxy)
			_proxies[id]=proxy
			_capsules[id]=proxy
		var actor=_proxies[id]
		actor.position=others[id][0]
		actor.resize(others[id][1])
		active[id]={}
	_contacts.prepare(_capsules,active)
	_contacts.record_motion(_capsules)

func clear_contacts() -> void:
	if _capsules.is_empty():return
	_contacts.clear(_capsules)
	for actor in _proxies.values():
		if is_instance_valid(actor):actor.queue_free()
	_capsules.clear()
	_proxies.clear()

func reset_local() -> void:
	clear_contacts()
	saved.clear()
	correction=Vector3.ZERO
	shifted=Vector3.ZERO
	_anchor=Vector3.INF
	last_ack=0
	_last_ack_time=-1.
	synced=false
	error_m=0.

func reset() -> void:
	reset_local()
	streams.clear()
	last_frame=-1.
	last_server=-1.
	_display_clock=-1.
	stalled=false
	rtt_ms=0.
	jitter_ms=0.

func advance(dt:float) -> void:
	clock+=dt
	if last_frame>=0. and clock-last_frame>SILENCE and not stalled:
		stalled=true
		reset_local()
		streams.clear()

func snapshot(server_time:float) -> void:
	if server_time<last_server-.001:reset()
	if last_frame>=0. and not stalled and server_time>last_server:
		var delta:=absf((clock-last_frame)-(server_time-last_server))
		jitter_ms=lerpf(jitter_ms,minf(250.,1000.*delta),.16)
	if stalled:_display_clock=-1.
	last_frame=clock
	last_server=server_time
	stalled=false

# Store the post-step position for the command sent in this tick. Stamps
# can wrap; dictionary order is transmission order, independent of the key.
func remember(sequence:int,position:Vector3) -> void:
	if sequence<=0 or stalled or not synced:return
	if _last_ack_time<0.:_last_ack_time=clock
	if saved.size()>=MAX_SAVED:saved.erase(saved.keys()[0])
	saved[sequence]=[position,shifted,clock]

# Reapply unconfirmed displacement, not a second physics or trigger step.
# Subtract corrections already consumed since the acknowledged sample.
func confirm(sequence:int,position:Vector3,vertical:=false) -> void:
	if not position.is_finite():return
	if not synced:
		synced=true
		_anchor=position
		return
	if sequence==last_ack or not saved.has(sequence):return
	var recovering:=missing_echo()
	var sample:Array=saved[sequence]
	last_ack=sequence
	_last_ack_time=clock
	var span:=1000.*maxf(0.,clock-float(sample[2]))
	rtt_ms=span if rtt_ms==0. else lerpf(rtt_ms,span,.15)
	var delta:Vector3=position-sample[0]-(shifted-sample[1])
	for k in saved.keys():
		saved.erase(k)
		if k==sequence:break
	if not vertical and absf(delta.y)<.85:delta.y=0.
	error_m=delta.length()
	if recovering or error_m>HARD_LIMIT or (not vertical and absf(delta.y)>=.85):
		resets+=1
		reset_local()
		synced=true
		_anchor=position
	else:
		correction=delta if error_m>DEAD_ZONE else Vector3.ZERO

func missing_echo() -> bool:
	return _last_ack_time>=0. and clock-_last_ack_time>maxf(1.25,rtt_ms*.002+.25)

func needs_anchor() -> bool:
	return _anchor.is_finite()

func anchor() -> Vector3:
	var p:=_anchor
	_anchor=Vector3.INF
	return p

# Always sweep the live capsule. Never tween its transform through geometry.
func adjust(body:CharacterBody3D,dt:float) -> void:
	if correction.length_squared()<.000004:return
	var before:=body.position
	var push:=(correction*(1.-exp(-14.*dt))).limit_length(dt*5.5)
	var hit:=body.move_and_collide(push)
	var amount:=body.position-before
	shifted+=amount
	correction-=amount
	if hit and correction.dot(hit.get_normal())<0.:
		correction=correction.slide(hit.get_normal())

# Rendering only. A short adaptive delay absorbs irregular arrivals, without
# extrapolating an avatar through a door. Discontinuities bypass the buffer.
func push(id:int,p:Vector3,cut:=false) -> void:
	var q:Array=streams.get(id,[])
	if cut or (not q.is_empty() and p.distance_to(q[-1][1])>1.65):q.clear()
	if not q.is_empty() and q[-1][0]==last_server:q.pop_back()
	q.append([last_server,p])
	if q.size()>12:q.pop_front()
	streams[id]=q

func sample(id:int,fallback:Vector3) -> Vector3:
	if not streams.has(id):return fallback
	var q:Array=streams[id]
	if q.size()==1:return q[0][1]
	var delay:=clampf(.065+jitter_ms*.0015,.065,.145)
	_display_clock=maxf(_display_clock,minf(last_server,last_server+maxf(0.,clock-last_frame)-delay))
	var t:=_display_clock
	while q.size()>2 and q[1][0]<=t:q.pop_front()
	var a:Vector3=q[0][1]
	var b:Vector3=q[1][1]
	return a.lerp(b,clampf((t-q[0][0])/maxf(.001,q[1][0]-q[0][0]),0.,1.))

func monitor(owner:Node,route:String) -> void:
	var key:=Input.is_key_pressed(KEY_F8)
	if key and not _held:
		if not is_instance_valid(_label):
			var layer:=CanvasLayer.new()
			layer.layer=90
			owner.add_child(layer)
			_label=Label.new()
			layer.add_child(_label)
			_label.hide()
			_label.add_theme_font_size_override("font_size",16)
			_label.add_theme_constant_override("outline_size",6)
			_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
			_label.grow_horizontal=Control.GROW_DIRECTION_BEGIN
			_label.offset_right=-18.
			_label.offset_top=12.
		_label.visible=not _label.visible
		_next_update=0.
	_held=key
	if not is_instance_valid(_label) or not _label.visible or clock<_next_update:return
	_next_update=clock+.25
	_label.text="%s   回执 %s   抖动 %d ms   偏差 %.2f m   %s" % [
		route,("%d ms"%roundi(rtt_ms)) if rtt_ms>0 else "…",roundi(jitter_ms),error_m,
		"等待同步" if stalled or missing_echo() else "F8"]
