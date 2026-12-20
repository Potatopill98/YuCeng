extends RefCounted
## Local preview input. No project InputMap aliases or preferences.
var index:=-1
var source_pad:=false
var left:=Vector2.ZERO
var right:=Vector2.ZERO
var brace:=false
var dpad:=Vector2.ZERO
var held_dpad:= [false,false,false,false]

func wipe()->void:
	left=Vector2.ZERO
	right=Vector2.ZERO
	dpad=Vector2.ZERO
	brace=false
	held_dpad=[false,false,false,false]

func axis(device:int,number:int,raw:float)->void:
	if not is_finite(raw):return
	if index<0 and absf(raw)>.22:index=device
	if index!=device:return
	var value:=clampf(raw,-1.0,1.0)
	if absf(value)>.22:source_pad=true
	match number:
		JOY_AXIS_LEFT_X:left.x=value
		JOY_AXIS_LEFT_Y:left.y=value
		JOY_AXIS_RIGHT_X:right.x=value
		JOY_AXIS_RIGHT_Y:right.y=value

func button(device:int,number:int,pressed:bool)->bool:
	if index<0 and pressed:index=device
	if index!=device:return false
	if pressed:source_pad=true
	if number==JOY_BUTTON_LEFT_SHOULDER:brace=pressed
	match number:
		JOY_BUTTON_DPAD_LEFT:held_dpad[0]=pressed
		JOY_BUTTON_DPAD_RIGHT:held_dpad[1]=pressed
		JOY_BUTTON_DPAD_UP:held_dpad[2]=pressed
		JOY_BUTTON_DPAD_DOWN:held_dpad[3]=pressed
	dpad=Vector2(float(held_dpad[1])-float(held_dpad[0]),float(held_dpad[3])-float(held_dpad[2]))
	return true

func dead(v:Vector2,limit:float)->Vector2:
	var length:=v.length()
	if length<=limit:return Vector2.ZERO
	return v.normalized()*clampf((length-limit)/(1.0-limit),0.0,1.0)

func move_vector()->Vector2:
	return dpad.limit_length() if dpad.length_squared()>.01 else dead(left,.22)

func look_vector()->Vector2:
	return dead(right,.24)