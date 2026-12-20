extends RefCounted
## Local text only. Both the solo scene and each crew member use the first chapter HUD.
const Rules := preload("res://airwell/floodworks_more_rules.gd")
const VALVES := ["01","02","03"]
const ROUTE := [
	["沿折返梯登上 A 塔","Take the stairs to tower A"],
	["A 塔  /  等风带垂下","A  /  Wait for slack flags"],
	["从 B 塔内侧上楼","Take the inner stairs at B"],
	["B 塔  /  右侧有避风廊","B  /  Shelter to the right"],
	["绕到 C 塔背面上楼","Take the stairs behind C"],
	["C 塔  /  留意风向反转","C  /  Watch for reversed flow"],
	["转动 03 泄压轮","Open exhaust wheel 03"],
]

static func show_status(room, model:Rules, inside:bool, action:String, notice:String) -> void:
	var en:bool=room.local_words.english
	var pad:bool=room.controls.source_pad
	var state:Array=room.flow.valve_state
	var down:=model.mode==Rules.Mode.DOWN
	var swim:=model.mode==Rules.Mode.SWIM
	var land:=model.mode==Rules.Mode.LAND
	var goal:String
	var keys:=""
	if not state[0]:
		goal="Reverse fan 01" if en else "给 01 风机换向"
	elif not state[1]:
		goal="Stop fan 02" if en else "关闭 02 风机"
	elif not inside:
		goal="Pass the shift exit" if en else "穿过人员清退口"
	elif model.gate:
		goal="Leave through the clearance door" if en else "从清退门离开"
	elif swim:
		goal="Find a ladder" if en else "找梯子上岸"
	else:
		goal=ROUTE[clampi(model.checkpoint+1,0,6)][int(en)]
	var guided:bool=room.guidance
	var alpha:=1. if guided else (0. if room.guidance_touched else clampf(9.-float(room.active_time),0.,1.))
	if swim:
		goal="Face the pale rungs to climb out" if en else "游向浅色梯档，面向梯子上岸"
		if pad:
			keys="RS dive   Hold A to rise   X climb" if en else "按下右摇杆 下潜    按住 A 上浮    X 攀梯"
		else:
			keys=("WASD  Swim    Ctrl  Dive    Hold Space  Rise    E  Climb    F  Torch    V  View" if en else "WASD  游泳     Ctrl  下潜     按住空格  上浮     E  攀梯     F  手电     V  视角")
			keys+=("     H  Hide hints" if guided else "     H  Show hints") if en else ("     H  关闭提示" if guided else "     H  开启提示")
		alpha=1. if not room.guidance_touched or guided else 0.
	elif land:
		if guided and model.in_shelter(room.player.position):
			goal=(("Bypass open" if en else "旁通已开，后两台风机已减速") if model.bypass else ("Stand on yellow until green" if en else "站上黄板，等绿灯亮起"))
		elif guided and absf(room.player.position.z-Rules.VENT_Z)<6. and room.player.position.y>Rules.C3_Y-.4 and not model.gate:
			goal="Crouch under the steam or wait" if en else "蹲下穿过白汽，或等喷口停歇"
		if not guided:
			goal=("Valves    %d / 3" if en else "风机回执    %d / 3") % (int(state[0])+int(state[1])+int(model.gate))
		if pad:
			keys="LS move   A jump   LB brace   Y torch   RB view" if en else "左摇杆 移动   A 跳跃   LB 扶稳   Y 手电   RB 视角"
		else:
			keys=room.live_hud.control_line(guided,en,true,"Alt  Brace" if en else "Alt  扶稳")
	if not guided and land and (notice.begins_with("B 塔") or notice.begins_with("C 塔") or notice.begins_with("沿折返") or notice.begins_with("找到 03")):notice=""
	room.live_hud.present_live({
		"progress_labels":VALVES,"progress_done":int(state[0])+int(state[1])+int(model.gate),
		"objective":"" if down else goal,"reticle":not down,
		"action":action,"action_key":"X" if pad else "E","notice":notice,"controls":keys if alpha>0. else "","controls_alpha":alpha,
		"stamina":clampf(float(room.player.gait.stamina),0.,1.) if land else 1.,
		"crouched":land and room.player.gait.crouch>.43,"crouch_text":"Crouched" if en else "潜行",
	})
