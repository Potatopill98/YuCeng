extends RefCounted
## Physical WASD and logical modifier keys for ordinary local ground intent.
## The scene still decides when movement is allowed. No input events, simulation,
## networking, or chapter interactions are owned by this sampler.

var axis := Vector2.ZERO
var sneak := false
var fast := false

func sample_ground_keyboard(allowed: bool, allow_slide := false) -> void:
	axis = Vector2.ZERO
	sneak = false
	fast = false
	if not allowed: return
	axis.x = float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
	axis.y = float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W))
	sneak = Input.is_key_pressed(KEY_CTRL)
	fast = Input.is_key_pressed(KEY_SHIFT) and (allow_slide or not sneak)
	axis = axis.normalized()
