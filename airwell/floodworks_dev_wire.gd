extends RefCounted
## 第9关房间协议。只处理数字帧，不接管RPC、角色或救援。
## 生产收包须先确认RPC房主/本链路身份；禁止从payload获取发件人身份。
const MAGIC: int = 0x39305746 # bytes "FW09"
const REVISION: int = 2
const CHAPTER: int = 9
const RESCUE_EXTENSION: int = 5
const STATE: int = 1
const CONTROL: int = 2
const MAX_U32: int = 0xffffffff
const SEATS: int = 4
const HEADER: int = 56
const ROW: int = 30
const CONTROL_SIZE: int = 34
const MIN_CM := Vector3i(-1600, -800, -24000)
const MAX_CM := Vector3i(3200, 1600, 2400)
const MAX_SPEED_CM: int = 3200
const KNOWN_BUTTONS: int = 0x3f # Sprint, crouch, brace, lamp, ascend, descend.
const KNOWN_DEATH: int = 3 # none / water / lethal fall / out of world.
const EMPTY_CHECKPOINT: int = 255
var last_tick: int = -1
var last_revision: int = -1
var accepted_session: int = 0
var accepted_epoch: int = 0

static func newer_u32(a: int, b: int) -> bool:
	var difference := (a - b) & MAX_U32
	return difference > 0 and difference < 0x80000000

static func valid_u32(n: int) -> bool:
	return n >= 0 and n <= MAX_U32

static func _axis_int(value: Variant) -> bool:
	return value is int and value >= -100 and value <= 100

static func _uint(sequence: Variant, maximum: int) -> bool:
	return sequence is int and sequence >= 0 and sequence <= maximum

static func _buffer(data: PackedByteArray = PackedByteArray()) -> StreamPeerBuffer:
	var b := StreamPeerBuffer.new()
	b.big_endian = false
	b.data_array = data
	return b

static func _put_type(b: StreamPeerBuffer, kind: int) -> void:
	b.put_u32(MAGIC)
	b.put_u8(REVISION)
	b.put_u8(CHAPTER)
	b.put_u8(kind)
	b.put_u8(0)

static func _type_is(b: StreamPeerBuffer, kind: int) -> bool:
	return b.get_u32() == MAGIC and b.get_u8() == REVISION and b.get_u8() == CHAPTER and b.get_u8() == kind and b.get_u8() == 0

static func _in_bounds(p: Vector3i) -> bool:
	return p.x >= MIN_CM.x and p.x <= MAX_CM.x and p.y >= MIN_CM.y and p.y <= MAX_CM.y and p.z >= MIN_CM.z and p.z <= MAX_CM.z

static func _speed_ok(v: Vector3i) -> bool:
	return absi(v.x) <= MAX_SPEED_CM and absi(v.y) <= MAX_SPEED_CM and absi(v.z) <= MAX_SPEED_CM

static func _cm(p: Vector3) -> Vector3i:
	return Vector3i(roundi(p.x * 100.), roundi(p.y * 100.), roundi(p.z * 100.))

static func _put_vec(b: StreamPeerBuffer, p: Vector3i) -> void:
	b.put_16(p.x)
	b.put_16(p.y)
	b.put_16(p.z)

static func _read_vec(b: StreamPeerBuffer) -> Vector3i:
	return Vector3i(b.get_16(), b.get_16(), b.get_16())

static func _sidecar_pair(data: PackedByteArray, epoch: int, tick: int, revision: int, anchors: int) -> bool:
	if anchors < 1 or anchors > 10 or data.size() != 56 + 3 * anchors:
		return false
	var b := _buffer(data)
	if b.get_u8() != 1 or b.get_u8() != RESCUE_EXTENSION or b.get_u8() != anchors:
		return false
	if b.get_u8() > 15:
		return false
	return b.get_u32() == epoch and b.get_u32() == revision and b.get_u32() == tick

static func _write_row(b: StreamPeerBuffer, row: Dictionary) -> bool:
	if row.is_empty():
		for i in ROW:
			b.put_u8(0)
		return true
	var p = row.get("p", null)
	var v = row.get("v", null)
	var flags = row.get("flags", -1)
	var mode = row.get("mode", -1)
	var checkpoint = row.get("checkpoint", -1)
	var crouch = row.get("crouch_pct", -1)
	var grip = row.get("grip_cs", 0)
	var incarnation = row.get("incarnation", -1)
	var death_event = row.get("death_event", -1)
	var death_cause = row.get("death_cause", -1)
	var yaw = row.get("yaw_q", 99999)
	var pitch = row.get("pitch_q", 99999)
	if not (p is Vector3 and v is Vector3 and p.is_finite() and v.is_finite()):
		return false
	# Bounds before rounding also avoid giant finite floats converting to ints.
	if p.x < -16.01 or p.x > 32.01 or p.y < -8.01 or p.y > 16.01 or p.z < -240.01 or p.z > 24.01:
		return false
	if absf(v.x) > 32.01 or absf(v.y) > 32.01 or absf(v.z) > 32.01:
		return false
	var cm := _cm(p)
	var cms := _cm(v)
	if not _in_bounds(cm) or not _speed_ok(cms):
		return false
	if not _uint(flags, 7) or (flags & 1) == 0 or not _uint(mode, 3) or not _uint(crouch, 255):
		return false
	if not _uint(grip, 100) or (grip != 0 and mode != 0):
		return false
	if not _uint(checkpoint, 5) and checkpoint != EMPTY_CHECKPOINT:
		return false
	if not _uint(incarnation, MAX_U32) or incarnation == 0 or not _uint(death_event, MAX_U32):
		return false
	if not _uint(death_cause, KNOWN_DEATH) or ((death_event == 0) != (death_cause == 0)):
		return false
	if not (yaw is int and pitch is int and absi(yaw) <= 31416 and absi(pitch) <= 14900):
		return false
	b.put_u8(flags)
	b.put_u8(mode)
	b.put_u8(checkpoint)
	b.put_u8(crouch)
	b.put_u32(incarnation)
	b.put_u32(death_event)
	b.put_u8(death_cause)
	# Reuse the reserved seat byte for remaining post-climb centiseconds.
	b.put_u8(grip)
	_put_vec(b, cm)
	_put_vec(b, cms)
	b.put_16(yaw)
	b.put_16(pitch)
	return true

static func encode_frame(session: int, epoch: int, tick: int, revision: int,
	phase: int, ack: int, anchors: int, rows: Array, rescue: PackedByteArray,
	world_flags: int = 0, old_door_pct: int = 0, exit_gate_pct: int = 0,
	rope_revision: int = 0, flow_ms: int = 0, wind_ms: int = 0, receiver: int = 0,
	own_wet_threat: int = 0, own_pursuer: Vector3 = Vector3.ZERO) -> PackedByteArray:
	if not valid_u32(session) or session == 0 or not valid_u32(epoch) or epoch == 0:
		return PackedByteArray()
	if not valid_u32(tick) or not valid_u32(revision) or not _uint(phase, 2) or not valid_u32(ack) or rows.size() != SEATS:
		return PackedByteArray()
	if not _uint(world_flags,7) or not _uint(old_door_pct,255) or not _uint(exit_gate_pct,255):
		return PackedByteArray()
	if not _sidecar_pair(rescue, epoch, tick, revision, anchors) or not rows[0] is Dictionary or rows[0].is_empty():
		return PackedByteArray()
	if (int(rows[0].get("flags", 0)) & 3) != 3:
		return PackedByteArray()
	if not valid_u32(rope_revision) or not valid_u32(flow_ms) or not valid_u32(wind_ms) or receiver < 0 or receiver >= SEATS:
		return PackedByteArray()
	if not rows[receiver] is Dictionary or rows[receiver].is_empty() or not _uint(own_wet_threat,2):
		return PackedByteArray()
	var eye := Vector3i.ZERO
	if own_wet_threat > 0:
		if int(rows[receiver].get("mode",0)) != 1 or not own_pursuer.is_finite():
			return PackedByteArray()
		if own_pursuer.x < -16.01 or own_pursuer.x > 32.01 or own_pursuer.y < -8.01 or own_pursuer.y > 16.01 or own_pursuer.z < -240.01 or own_pursuer.z > 24.01:
			return PackedByteArray()
		eye = _cm(own_pursuer)
		if not _in_bounds(eye):
			return PackedByteArray()
	var b := _buffer()
	_put_type(b, STATE)
	b.put_u32(session)
	b.put_u32(epoch)
	b.put_u32(tick)
	b.put_u32(revision)
	b.put_u16(rescue.size())
	b.put_u8(SEATS)
	b.put_u8(phase)
	b.put_u32(ack)
	b.put_u8(world_flags)
	b.put_u8(old_door_pct)
	b.put_u8(exit_gate_pct)
	b.put_u8(0)
	b.put_u32(rope_revision)
	b.put_u32(flow_ms)
	b.put_u32(wind_ms)
	b.put_u8(receiver)
	b.put_u8(own_wet_threat)
	_put_vec(b,eye)
	for row in rows:
		if not row is Dictionary or not _write_row(b, row):
			return PackedByteArray()
	b.put_data(rescue)
	return b.data_array

func admit_round(session: int, epoch: int) -> bool:
	# Only call after reliable authoritative START/RESUME for verified manifest.
	# A snapshot alone cannot silently replace a room or reset the presentation.
	if not valid_u32(session) or session == 0 or not valid_u32(epoch) or epoch == 0:
		return false
	if accepted_session == session and accepted_epoch == epoch:
		return true
	accepted_session = session
	accepted_epoch = epoch
	last_tick = -1
	last_revision = -1
	return true

func decode_frame(data: PackedByteArray, anchors: int, rescue_script: Script, expected_receiver: int = -1) -> Dictionary:
	if accepted_session == 0 or accepted_epoch == 0 or rescue_script == null or not rescue_script.can_instantiate():
		return {}
	if anchors < 1 or anchors > 10 or data.size() != HEADER + SEATS * ROW + 56 + anchors * 3:
		return {}
	var b := _buffer(data)
	if not _type_is(b, STATE):
		return {}
	var session := b.get_u32()
	var epoch := b.get_u32()
	var stamp := b.get_u32()
	var revision := b.get_u32()
	var side_len := b.get_u16()
	var seats := b.get_u8()
	var phase := b.get_u8()
	var ack := b.get_u32()
	var world_flags := b.get_u8()
	var old_door_pct := b.get_u8()
	var exit_gate_pct := b.get_u8()
	var pad := b.get_u8()
	var rope_revision := b.get_u32()
	var flow_clock := b.get_u32()*.001
	var wind_clock := b.get_u32()*.001
	var receiver := b.get_u8()
	var own_wet_threat := b.get_u8()
	var own_pursuer := _read_vec(b)
	if pad != 0 or world_flags > 7 or receiver >= SEATS or (expected_receiver >= 0 and receiver != expected_receiver) or own_wet_threat > 2:
		return {}
	if (own_wet_threat != 0 and not _in_bounds(own_pursuer)) or (own_wet_threat == 0 and own_pursuer != Vector3i.ZERO):
		return {}
	if session != accepted_session or epoch != accepted_epoch or seats != SEATS or phase > 2 or side_len != 56 + anchors * 3:
		return {}
	if last_tick >= 0 and not newer_u32(stamp, last_tick):
		return {}
	if last_revision >= 0 and revision != last_revision and not newer_u32(revision, last_revision):
		return {}
	var rows: Array[Dictionary] = []
	for slot in range(SEATS):
		var start := HEADER + slot * ROW
		var flags := b.get_u8()
		var mode := b.get_u8()
		var checkpoint := b.get_u8()
		var crouch := b.get_u8()
		var incarnation := b.get_u32()
		var death_event := b.get_u32()
		var death_cause := b.get_u8()
		var grip := b.get_u8()
		var p := _read_vec(b)
		var v := _read_vec(b)
		var yaw := b.get_16()
		var pitch := b.get_16()
		if flags == 0:
			if slot == 0:
				return {}
			for index in range(start, start + ROW):
				if data[index] != 0:
					return {}
			rows.append({})
			continue
		if flags > 7 or (flags & 1) == 0 or (slot == 0 and (flags & 3) != 3):
			return {}
		if mode > 3 or (checkpoint > 5 and checkpoint != EMPTY_CHECKPOINT) or incarnation == 0 or grip > 100 or (grip != 0 and mode != 0):
			return {}
		if death_cause > KNOWN_DEATH or ((death_event == 0) != (death_cause == 0)):
			return {}
		if not _in_bounds(p) or not _speed_ok(v) or absi(yaw) > 31416 or absi(pitch) > 14900:
			return {}
		rows.append({flags=flags, mode=mode, checkpoint=checkpoint, crouch_pct=crouch, grip_cs=grip, incarnation=incarnation,
			death_event=death_event, death_cause=death_cause, p=Vector3(p)*.01, v=Vector3(v)*.01,
			yaw_q=yaw, pitch_q=pitch})
	if rows[receiver].is_empty() or (own_wet_threat > 0 and rows[receiver].mode != 1):
		return {}
	var rescue := data.slice(HEADER + SEATS * ROW)
	if not _sidecar_pair(rescue, epoch, stamp, revision, anchors):
		return {}
	# Fresh parser: its tick cursor is scratch until both representations agree.
	var parser = rescue_script.new()
	if not parser.has_method("validate_snapshot"):
		return {}
	var proof = parser.validate_snapshot(rescue, epoch, anchors)
	if not proof is Dictionary or proof.is_empty():
		return {}
	for slot in range(SEATS):
		var present := not rows[slot].is_empty()
		var connected := present and bool(rows[slot].flags & 2)
		if present != bool(proof.roster[slot][0]) or connected != bool(proof.roster[slot][1]):
			return {}
		if int(proof.roster[slot][2]) > 0 and (not present or rows[slot].death_event == 0):
			return {}
	var rescue_row: Array = [epoch,revision,rope_revision]
	for body in proof.roster:
		var cm := _cm(body[5])
		rescue_row.append([body[0],body[1],body[2],body[3],body[4],cm.x,cm.y,cm.z])
	rescue_row.append_array(proof.ropes)
	rows[receiver].wet_threat = own_wet_threat
	if own_wet_threat > 0:
		rows[receiver].pursuer = Vector3(own_pursuer)*.01
	last_tick = stamp
	last_revision = revision
	return {session=session, epoch=epoch, tick=stamp, revision=revision, phase=phase, ack=ack,
		players=rows, rescue_row=rescue_row, world_flags=world_flags, old_door_pct=old_door_pct,
		exit_gate_pct=exit_gate_pct, flow_clock=flow_clock, wind_clock=wind_clock, receiver=receiver}

static func encode_controls(packet: Dictionary) -> PackedByteArray:
	for label in ["session","epoch","link_generation","seq"]:
		if not _uint(packet.get(label, -1), MAX_U32) or packet[label] == 0:
			return PackedByteArray()
	var x = packet.get("x", 101)
	var z = packet.get("z", 101)
	var yaw = packet.get("yaw_q", 99999)
	var pitch = packet.get("pitch_q", 99999)
	var buttons = packet.get("buttons", -1)
	var jump = packet.get("jump_serial", -1)
	if not _axis_int(x) or not _axis_int(z) or not _uint(buttons, KNOWN_BUTTONS) or not _uint(jump, 65535):
		return PackedByteArray()
	if not (yaw is int and pitch is int and absi(yaw) <= 31416 and absi(pitch) <= 14900):
		return PackedByteArray()
	var b := _buffer()
	_put_type(b, CONTROL)
	for label in ["session","epoch","link_generation","seq"]:
		b.put_u32(packet[label])
	b.put_8(x)
	b.put_8(z)
	b.put_16(yaw)
	b.put_16(pitch)
	b.put_u8(buttons)
	b.put_u8(0)
	b.put_u16(jump)
	return b.data_array

static func decode_controls(data: PackedByteArray, session: int, epoch: int,
	link_generation: int, last_seq: int) -> Dictionary:
	# expected values come from admitted sender, never from the packet.
	if data.size() != CONTROL_SIZE or session == 0 or epoch == 0 or link_generation == 0:
		return {}
	var b := _buffer(data)
	if not _type_is(b, CONTROL):
		return {}
	if b.get_u32() != session or b.get_u32() != epoch or b.get_u32() != link_generation:
		return {}
	var seq := b.get_u32()
	if seq == 0 or (last_seq >= 0 and not newer_u32(seq, last_seq)):
		return {}
	var x := b.get_8()
	var z := b.get_8()
	var yaw := b.get_16()
	var pitch := b.get_16()
	var buttons := b.get_u8()
	var reserved := b.get_u8()
	var jump := b.get_u16()
	if not _axis_int(x) or not _axis_int(z) or absi(yaw) > 31416 or absi(pitch) > 14900 or buttons > KNOWN_BUTTONS or reserved != 0:
		return {}
	return {seq=seq, axis=(Vector2(x,z)*.01).limit_length(1.), yaw=yaw*.0001,
		pitch=pitch*.0001, buttons=buttons, jump_serial=jump}
