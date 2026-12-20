extends RefCounted

# Internet packets contain bounded numeric fields, never serialized game objects.
# Inputs and world snapshots supersede older packets. Interactions / notices
# repeat until the other end acknowledges them, including across lost frames.
const HELLO=1
const INPUT=2
const STATE=3
const BYE=4
const FULL=5
const PUNCH=6
const SOUNDS=["","chime","print","phone","punch","motor","lost","relay"]
var note_id=0
var last_note=0
var epoch=1
var ping_ms=0.
var last_ping_stamp=0
var sent_stamp=0
var action_id=0
var pending=[]

func queue_action(object,value):
	if pending.size()>=4: return
	action_id+=1
	pending.append([action_id,object,value])

func restart():
	epoch+=1
	pending.clear()

func angle(v):
	return roundi(wrapf(v,-PI,PI)*10000.)

func input(r):
	var b=StreamPeerBuffer.new()
	sent_stamp=Time.get_ticks_msec()&0xffffffff
	b.put_u32(sent_stamp)
	b.put_u32(last_note)
	b.put_u32(epoch)
	var item=[0,0,-1] if pending.is_empty() else pending[0]
	b.put_u32(item[0])
	b.put_u8(item[1])
	b.put_8(item[2])
	b.put_8(roundi(r.local_axis.x*100))
	b.put_8(roundi(r.local_axis.y*100))
	b.put_16(angle(r.local_yaw))
	b.put_16(angle(r.local_pitch))
	b.put_u8(int(r.local_fast)+2*int(r.local_lit)+4*int(r.local_wipe)+8*int(r.local_sneak))
	b.put_u16(r.local_jump)
	return b.data_array

func accept_input(r,peer,data):
	if data.size()!=27: return false
	var b=StreamPeerBuffer.new()
	b.data_array=data
	peer.stamp=b.get_u32()
	var notes=b.get_u32()
	while not peer.notes.is_empty() and peer.notes[0][0]<=notes: peer.notes.pop_front()
	if b.get_u32()!=epoch: return true
	var request=b.get_u32()
	var object=b.get_u8()
	var value=b.get_8()
	var axis=Vector2(b.get_8(),b.get_8())*.01
	var yaw=b.get_16()*.0001
	var pitch=clampf(b.get_16()*.0001,-1.49,1.49)
	var flags=b.get_u8()
	r.controls[peer.id]=[axis.limit_length(),yaw,bool(flags&1),bool(flags&2),r.time_passed,pitch,bool(flags&4),bool(flags&8),b.get_u16(),peer.stamp]
	if request>peer.ack and r.action_queue.size()<24:
		peer.ack=request
		if object>(32 if r.rail or r.late_floor()>0 else 8) or (not r.garage and not r.bath and not r.rail and r.late_floor()==0 and object<3 and value not in [0,1]): return true
		if object==r.HELP and not r.peers.has(value): return true
		r.action_queue.append([peer.id,object,value])
	return true

# Only extension 4 uses centimeters. All other room bytes remain unchanged.
func put_xz(b,v,wide=false):
	if wide:
		b.put_16(clampi(roundi(v.x*100.),-32768,32767))
		b.put_16(clampi(roundi(v.z*100.),-32768,32767))
	else:
		b.put_16(roundi(v.x*1000))
		b.put_16(roundi(v.z*1000))

func xz(b,wide=false):
	var unit=.01 if wide else .001
	return Vector3(b.get_16()*unit,0,b.get_16()*unit)

func state(r,peer):
	var b=StreamPeerBuffer.new()
	# Preserve the 32-bit echo field and the non-playing heartbeat. A progress
	# snapshot can be emitted between packet receipt and the physics step.
	var own=r.peers[peer.id]
	b.put_u32(own.get("motion_ack",peer.stamp) if r.outcome==0 else peer.stamp)
	b.put_u32(epoch)
	b.put_u32(peer.ack)
	b.put_u8(peer.id)
	b.put_u8(r.peers.size())
	b.put_float(r.time_passed)
	b.put_float(r.awake_at)
	b.put_float(r.alarm_until)
	b.put_u16(mini(65535,r.noise_count))
	put_xz(b,r.keeper_pos)
	b.put_16(angle(r.keeper_heading))
	b.put_u8(r.outcome)
	b.put_u8(r.code+2*int(r.reported)+4*int(r.garage)+(r.traffic.phase<<3)+32*int(r.traffic.checkpoint)+64*int(r.bath)+128*int(r.rail))
	var choices=r.chosen.size()
	for i in r.chosen.size(): choices |= r.chosen[i]<<(i+2)
	var extension=r.late_floor()
	b.put_u8(choices|(extension<<5))
	for field in r.late_snapshot(): b.put_float(field)
	if r.rail:
		for field in r.service.pack(): b.put_float(field)
	if r.bath:
		for field in r.ritual.pack(): b.put_float(field)
	if r.garage:
		put_xz(b,r.traffic.position)
		b.put_16(angle(r.traffic.heading))
		for f in [r.traffic.speed,r.traffic.footprints,r.traffic.horn_at,r.traffic.cart_at]: b.put_float(f)
	for id in r.peers:
		var a=r.peers[id]
		b.put_u8(id)
		b.put_u8(a.slot)
		put_xz(b,a.p,extension==4)
		b.put_16(angle(a.yaw))
		b.put_16(angle(a.pitch))
		b.put_u8(int(a.lit)+2*int(a.down)+4*int(a.fast)+8*int(a.get("marked",false))+16*int(a.air))
		b.put_u8(roundi(a.stamina*255))
		b.put_u16(roundi(clampf(a.alt,0.,8. if extension==4 else 4.)*1000.))
		if a.down: b.put_float(a.get("fell_at",-10.))
		b.put_u8(roundi(a.crouch*255))
	b.put_u8(r.carbon)
	if not peer.notes.is_empty():
		var event=peer.notes[0]
		b.put_u32(event[0])
		b.put_u8(maxi(0,SOUNDS.find(event[2])))
		put_xz(b,event[3],extension==4)
		b.put_16(roundi(event[3].y*1000))
		b.put_data(event[1].left(120).to_utf8_buffer())
	return b.data_array

func accept_state(r,data):
	if data.size()<37: return false
	var b=StreamPeerBuffer.new()
	b.data_array=data
	var stamp=b.get_u32()
	var round_id=b.get_u32()
	var ack=b.get_u32()
	var me=b.get_u8()
	var count=b.get_u8()
	var time=b.get_float()
	var awake=b.get_float()
	var alarm=b.get_float()
	var noises=b.get_u16()
	var keeper=xz(b)
	var heading=b.get_16()*.0001
	var outcome=b.get_u8()
	var flag=b.get_u8()
	var answers=b.get_u8()
	if count<2 or count>4 or me<2 or me>4 or outcome>2 or data.size()<37+count*15: return false
	if not is_finite(time) or not is_finite(awake) or not is_finite(alarm): return false
	var garage=bool(flag&4)
	var phase=(flag>>3)&3
	var saved=bool(flag&32)
	var vehicle=[]
	var bath=bool(flag&64)
	var water=[]
	var rail=bool(flag&128)
	var train=[]
	var extension=answers>>5
	var late=[]
	if extension>4 or (extension>0 and (rail or bath or garage)): return false
	if extension>0:
		var rule=load(r.late_path(extension))
		if b.get_available_bytes()<rule.SIZE*4+count*15: return false
		for i in rule.SIZE: late.append(b.get_float())
		if not rule.valid(late): return false
	if rail:
		if garage or bath or b.get_available_bytes()<r.Service.SIZE*4+count*15: return false
		for i in r.Service.SIZE:
			var value=b.get_float()
			if not is_finite(value): return false
			train.append(value)
		if train[0]<0 or train[0]>r.Service.BOARD or train[1] not in [0.,1.] or train[7] not in [0.,1.,2.]: return false
	if bath:
		if garage or b.get_available_bytes()<52+count*15: return false
		for i in 13:
			var value=b.get_float()
			if not is_finite(value): return false
			water.append(value)
		if water[11]<0 or water[11]>42 or water[12]<0 or water[12]>3: return false
		for i in 3:
			if (int(water[11])>>(2*i))&3==3: return false
		if water[0]<0 or water[0]>4 or water[1]<0 or water[1]>2 or water[9]<-1 or water[9]>2: return false
	if garage:
		if b.get_available_bytes()<22+count*15: return false
		vehicle=[xz(b),b.get_16()*.0001]
		for i in 4:
			var f=b.get_float()
			if not is_finite(f): return false
			vehicle.append(f)
	var chosen=[]
	for i in (answers&3): chosen.append((answers>>(i+2))&1)
	var states={}
	for i in count:
		if b.get_available_bytes()<16: return false
		var id=b.get_u8()
		var slot=b.get_u8()
		if id<1 or id>4 or slot>3 or states.has(id): return false
		var pos=xz(b,extension==4)
		var yaw=b.get_16()*.0001
		var pitch=b.get_16()*.0001
		var bits=b.get_u8()
		states[id]={marked=bool(bits&8),slot=slot,p=pos,yaw=yaw,pitch=pitch,lit=bool(bits&1),down=bool(bits&2),fast=bool(bits&4),stamina=b.get_u8()/255.,grace=0.,air=bool(bits&16)}
		states[id].alt=minf(b.get_u16()*.001,8. if extension==4 else 4.)
		if states[id].down:
			if b.get_available_bytes()<4: return false
			var fell=b.get_float()
			if not is_finite(fell) or fell< -10. or fell>time+.1: return false
			states[id].fell_at=fell
		states[id].crouch=b.get_u8()/255.
	if not states.has(me) or not states.has(1) or b.get_available_bytes()<1: return false
	var carbon=b.get_u8()
	if carbon>31: return false
	r.carbon=carbon
	# A host can repeat the same acknowledgement across several snapshots.
	# Only a new echoed stamp measures a fresh RTT. Compare in uint32 space.
	var now=Time.get_ticks_msec()&0xffffffff
	var stamp_delta=(stamp-last_ping_stamp)&0xffffffff
	var sample=(now-stamp)&0xffffffff
	if stamp!=0 and sample<0x80000000 and (last_ping_stamp==0 or (stamp_delta>0 and stamp_delta<0x80000000)):
		last_ping_stamp=stamp
		ping_ms=minf(sample,3000.) if ping_ms==0. else lerpf(ping_ms,minf(sample,3000.),.15)
	if epoch!=round_id:
		epoch=round_id
		pending.clear()
	while not pending.is_empty() and pending[0][0]<=ack: pending.pop_front()
	var report=bool(flag&2)
	var different=not r.ready_to_play or r.outcome!=outcome or r.chosen!=chosen or r.noise_count!=noises or r.reported!=report or r.code!=(flag&1)
	states[me].motion_ack=stamp
	r.me=me
	r.receive(states,keeper,heading,time,awake,alarm,vehicle,water,train)
	if different or r.late_floor()!=extension or r.rail!=rail or r.bath!=bath or r.garage!=garage or r.traffic.phase!=phase or r.traffic.checkpoint!=saved:
		r.progress(chosen,flag&1,report,outcome,noises,garage,phase,saved,bath,water,train,extension,late)
	elif extension>0:
		r.late_rules().unpack(late)
	if b.get_available_bytes()>=12:
		var event=b.get_u32()
		var sound=b.get_u8()
		var loc=xz(b,extension==4)
		loc.y=b.get_16()*.001
		if event>last_note and sound<SOUNDS.size():
			last_note=event
			r.announce(b.get_utf8_string(b.get_available_bytes()).left(120),SOUNDS[sound],loc)
	return true
