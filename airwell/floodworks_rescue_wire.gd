extends RefCounted
## Numeric Airwell sidecar for a future existing-Round floor extension.
## This does not open sockets, change HELLO, register a room, change old frame
## formats, or accept a responder's peer identity from a payload.
const FLOOR := 5
const REVISION := 1
const SEATS := 4
const MAX_ANCHORS := 10
const HEAD_BYTES := 16
const SEAT_BYTES := 10
const ANCHOR_BYTES := 3
const FIRST_ACTION := 20
const LAST_ACTION := 22
const FREE := 0
const ADRIFT := 1
const ON_BANK := 5
var last_tick:=-1
var last_epoch:=-1
var last_revision:=-1

static func pack_intent(operation:int,anchor:int,target:int) -> Vector2i:
	if operation<0 or operation>2 or anchor<0 or anchor>=MAX_ANCHORS or target<0 or target>=SEATS:
		return Vector2i(-1,-1)
	return Vector2i(FIRST_ACTION+operation,(anchor<<2)|target)

static func read_intent(object:int,value:int) -> Vector3i:
	if object<FIRST_ACTION or object>LAST_ACTION or value<0 or value>=MAX_ANCHORS*4:
		return Vector3i(-1,-1,-1)
	return Vector3i(object-FIRST_ACTION,value>>2,value&3)

static func pack_snapshot(row:Array,stamp:int) -> PackedByteArray:
	var count:=row.size()-7
	if count<1 or count>MAX_ANCHORS or int(row[0])<=0 or stamp<0 or stamp>0xffffffff:
		return PackedByteArray()
	var blob:=StreamPeerBuffer.new()
	blob.put_u8(REVISION)
	blob.put_u8(FLOOR)
	blob.put_u8(count)
	var active:=0
	for i in SEATS:
		if row[3+i][0]: active|=1<<i
	blob.put_u8(active)
	blob.put_u32(int(row[0]))
	blob.put_u32(int(row[1]))
	blob.put_u32(stamp)
	for i in SEATS:
		var seat:Array=row[3+i]
		if seat.size()!=8: return PackedByteArray()
		if int(seat[2])<0 or int(seat[2])>ON_BANK or int(seat[3]) < -1 or int(seat[3])>=count:
			return PackedByteArray()
		blob.put_u8(int(seat[0])+2*int(seat[1])+(int(seat[2])<<2))
		blob.put_u8(int(seat[3])+1)
		blob.put_u16(int(seat[4])&65535)
		for field in range(5,8):
			var cm:=int(seat[field]) if int(seat[2])!=FREE else 0
			if cm< -32768 or cm>32767: return PackedByteArray()
			blob.put_16(cm)
	for i in count:
		var cord:Array=row[7+i]
		if cord.size()!=3: return PackedByteArray()
		if int(cord[0])< -1 or int(cord[0])>=SEATS or int(cord[1])< -1 or int(cord[1])>=SEATS or int(cord[2])<0 or int(cord[2])>3:
			return PackedByteArray()
		blob.put_u8(int(cord[0])+1)
		blob.put_u8(int(cord[1])+1)
		blob.put_u8(int(cord[2]))
	return blob.data_array

# Sump numbers 3..6 correspond to the four additional winches.
# The final horizontal lift reaches .40 m beyond the near lip.
static func _valid_recovery(p:Vector3,anchor:int,count:int) -> bool:
	if p.z<= -23.:
		return p.x>=-12. and p.x<=25. and p.z>=-224. and p.y>=-5. and p.y<=11.6
	if count!=7 or p.y< -1. or p.y>.30:return false
	var pools=preload("res://airwell/floodworks_more_rules.gd").INTAKE
	for i in pools.size():
		if anchor>=0 and anchor!=i+3:continue
		var bounds:Rect2=pools[i]
		if anchor>=0:bounds.size.y+=.42
		if bounds.grow(.011).has_point(Vector2(p.x,p.z)):return true
	return false

func validate_snapshot(data:PackedByteArray,expected_epoch:int,expected_anchors:int) -> Dictionary:
	if expected_epoch<=0 or expected_anchors<1 or expected_anchors>MAX_ANCHORS:
		return {}
	if data.size()!=HEAD_BYTES+SEAT_BYTES*SEATS+ANCHOR_BYTES*expected_anchors:
		return {}
	var read:=StreamPeerBuffer.new()
	read.data_array=data
	if read.get_u8()!=REVISION or read.get_u8()!=FLOOR or read.get_u8()!=expected_anchors:
		return {}
	var mask:=read.get_u8()
	if mask>15: return {}
	var epoch:=read.get_u32()
	var version:=read.get_u32()
	var stamp:=read.get_u32()
	if epoch!=expected_epoch: return {}
	if last_epoch==epoch and last_tick>=0:
		var change:int=(stamp-last_tick)&0xffffffff
		if change==0 or change>=0x80000000: return {}
		if last_revision>=0 and ((version-last_revision)&0xffffffff)>=0x80000000: return {}
	var model:=[]
	for i in SEATS:
		var flags:=read.get_u8()
		var present:=bool(flags&1)
		var connected:=bool(flags&2)
		var phase:=flags>>2
		var anchor:=read.get_u8()-1
		var generation:=read.get_u16()
		var position:=Vector3(read.get_16(),read.get_16(),read.get_16())*.01
		if present!=bool(mask&(1<<i)) or (connected and not present) or phase>ON_BANK or anchor>=expected_anchors:
			return {}
		if not present and (phase!=FREE or anchor>=0):
			return {}
		if phase<=ADRIFT and anchor>=0: return {}
		if phase>ADRIFT and anchor<0: return {}
		if phase!=FREE and not _valid_recovery(position,anchor,expected_anchors):
			return {}
		model.append([present,connected,phase,anchor,generation,position])
	var cords:=[]
	var target_set:=0
	var operator_set:=0
	for i in expected_anchors:
		var op:=read.get_u8()-1
		var victim:=read.get_u8()-1
		var stage:=read.get_u8()
		if op>=SEATS or victim>=SEATS or stage>3: return {}
		if victim<0:
			if op>=0 or stage!=0: return {}
		else:
			if op==victim or not model[victim][0] or model[victim][3]!=i or (target_set&(1<<victim))!=0:
				return {}
			target_set|=1<<victim
			if stage==3 and (model[victim][2]!=ON_BANK or op!=-1): return {}
			if stage<3 and (model[victim][2]>=ON_BANK or op<0): return {}
		if op>=0:
			if not model[op][0] or model[op][2]!=FREE or (operator_set&(1<<op))!=0:
				return {}
			operator_set|=1<<op
		cords.append([op,victim,stage])
	for i in SEATS:
		if model[i][3]>=0 and (target_set&(1<<i))==0: return {}
	last_tick=stamp
	last_epoch=epoch
	last_revision=version
	return {epoch=epoch,revision=version,tick=stamp,roster=model,ropes=cords}

