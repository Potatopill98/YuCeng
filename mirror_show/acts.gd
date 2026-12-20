extends Node

const Hall=preload("res://mirror_show/hall.gd")
const Focus=preload("res://player/focus.gd")
const TITLE=["一幕   镜 中 加 演","二幕   空 座 席","三幕   无 尽 回 廊","终幕   停 电","尾声   更 衣 室"]
const ROWS=["甲","乙","丙","丁"]
# Keep authored maze seeds and colour palettes independent of act order.
const HALL_IDS=[0,1,3,1,0]
var corridor
var ending
const OUT=-1
var stage=0
var stations={}
var code=[]
var seats={}
var elapsed=0.
var keypad=false
var input=""
var patrol=preload("res://mirror_show/patrol.gd").new()

func cue(g,text,duration=3.):
	g.last_note=text
	g.until=g.clock+duration

func initialise():
	code=[1,2,3,4,5,6,7,8,9]
	code.shuffle()
	code.resize(4)

func station(cell,kind,title,note,value):
	stations[cell]={"kind":kind,"title":title,"note":note,"value":value,"cell":cell}

func furnish(map):
	var w=map.width
	if stage==1:
		for i in 4:
			var cell=[w*2,w*8,w*9-1,w*3-1][i]
			station(cell,"seat","票 座    /    "+ROWS[i],"镜 里 的 座 号",code[i])

func enter(g,number,restore=false):
	g.program.hide()
	stage=number
	keypad=false
	input=""
	elapsed=0.
	if number==1 and not restore:seats.clear()
	stations.clear()
	var old=g.hall
	g.remove_child(old)
	old.queue_free()
	g.layout=g.Layout.new()
	var map=g.layout
	var hall_id=HALL_IDS[stage]
	corridor=null
	ending=null
	if stage==1:map.maze(hall_id)
	elif stage==4:
		map.width=5
		map.depth=4
		map.start=2
		map.finish=12
		ending=preload("res://mirror_show/dressing.gd").new()
	elif stage!=0:
		corridor=preload("res://mirror_show/corridor.gd").new()
		corridor.design(map,stage==3)
	g.hall=Hall.new()
	g.add_child(g.hall)
	if stage==0:
		g.hall.setup(g.rig.grain,g.low)
		map.build(g.hall)
	else:g.hall.setup(g.rig.grain,g.low,map.width,map.depth,hall_id)
	if stage==1:
		furnish(map)
		map.render(g.hall,stations)
		for st in stations.values():
			var row=code.find(st.value)
			if seats.has(row):stamp(st,row)
	elif stage==4:ending.build(g)
	elif stage!=0:corridor.build(g,stage==3)
	if stage!=0:g.hall.finish()
	g.reflection.show()
	g.reflection.head_tilt=0.
	g.eye.fov=71.
	g.rig.beam.light_energy=g.beam_power
	g.rig.beam.spot_range=g.beam_range
	g.desk.apply(false)
	g.change(g.SEARCH)
	g.history.clear()
	g.hop=false
	g.actor.cancel_intent()
	g.actor.spawn_at(map.center(map.start),true)
	g.yaw=0.
	g.pitch=.0
	g.eye.rotation=Vector3(0,g.yaw,0)
	g.eye.position=Vector3.UP*1.598
	g.rig.boom.last=Vector3.INF
	g.vision.end_body_tracking()
	g.double.visible=stage==0
	g.face.conceal()
	if g.double.get_parent()!=g:g.double.reparent(g)
	g.layers(g.double,16 if stage==0 else (32 if stage==1 else 1))
	g.double.rotation=Vector3.ZERO
	g.double.head_tilt=0.
	g.double.held_lit=false
	patrol.reset(g)
	g.sound.reset_stage(stage)
	g.next_tap=g.clock+.4
	g.focus=null
	if not brief().is_empty():cue(g,brief(),5.8)
	g.display()

func stamp(st,row):
	st.sign.text=ROWS[row]+" 排   /   已登记"
	st.sign.modulate=Color("80ffd5")

func target(g):
	if keypad or (ending and ending.time>=0.):return null
	if Focus.reachable(g.actor,g.yaw,g.pitch,g.hall.gate,2.24):return OUT
	for st in stations.values():
		if not seats.has(code.find(st.value)) and Focus.reachable(g.actor,g.yaw,g.pitch,st.at,2.29):return st.cell
	return null

func label(cell):
	if cell==null:return ""
	if cell==OUT:return ["","拨号","推开镜门","进入员工通道","照镜子"][stage]
	return "抄下座号"

func key(g,k):
	g.until=0.
	if k==KEY_ESCAPE:
		keypad=false
		input=""
	elif k==KEY_BACKSPACE:input=input.left(maxi(0,input.length()-1))
	elif k>=KEY_0 and k<=KEY_9 and input.length()<4:input+=str(k-KEY_0)
	elif k>=KEY_KP_0 and k<=KEY_KP_9 and input.length()<4:input+=str(k-KEY_KP_0)
	elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_E]:
		if input=="%d%d%d%d"%[code[0],code[1],code[2],code[3]]:
			keypad=false
			if g.crew:g.crew.use(OUT,input)
			else:enter(g,2)
		else:
			input=""
			g.sound.cue("tap")
			cue(g,"号码不符。按甲乙丙丁重排。")
	g.display()

func interact(g,cell):
	if cell==OUT:
		if stage==1 and seats.size()==4:
			g.until=0.
			keypad=true
			input=""
			g.actor.cancel_intent()
			g.hop=false
			g.display()
			return
		if stage==1:
			cue(g,"还没有凑齐所有座号。")
			g.sound.cue("tap")
		elif stage==4:ending.start(g)
		elif stage==3 and g.phase!=g.PURSUIT:cue(g,"身后的门还没关。")
		else:enter(g,stage+1)
		return
	var st=stations[cell]
	match st.kind:
		"seat":
			var row=code.find(st.value)
			if seats.has(row):return
			seats[row]=st.value
			stamp(st,row)
			if g.program.visible:g.program.queue_redraw()
			g.sound.cue("end")
			cue(g,"%s排   %d 号     /     已抄在票背"%[ROWS[row],st.value],1.9)
func brief():
	match stage:
		1:return "在验票口按甲乙丙丁输入座号。" if seats.size()==4 else "对着座席镜按 E 抄号，按 Tab 查看票背。"
		4:return "靠近更衣镜，按 E 整理工装。"
	return ""

func ticket():
	var out=""
	for i in 4:out+=ROWS[i]+str(seats.get(i,"—"))+"   "
	return out

func objective():
	match stage:
		1:return "寻找座席记录    %d / 4"%seats.size() if seats.size()<4 else "前往验票口"
		2:return "找到第 XII 场"
		3:return "F  打开手电" if corridor.dark and not get_parent().rig.visible_torch else ("穿过 XX 号转角" if corridor.dark else "前往安全出口")
		4:return "整理工装"
	return ""

func pursuit(g,dt):
	var victim=g.crew.prey() if g.crew else g.actor
	if not victim:return
	var goal=Vector3(victim.position.x,0,victim.position.z)
	var next=g.layout.next_point(g.double.position,goal)
	var dir=g.double.position.direction_to(next)
	var speed=2.25
	if stage==3:
		# Lose ground at bends, then gain it back on a clear straight.
		var alignment=dir.dot(g.double.basis.z)
		var gap=g.double.position.distance_to(goal)
		var pace=lerpf(3.47,4.83,smoothstep(5.,12.,gap))
		speed=lerpf(2.7,pace,smoothstep(.2,.98,alignment))
	g.double.position=g.double.position.move_toward(next,dt*speed)
	g.double.rotation.y=lerp_angle(g.double.rotation.y,atan2(dir.x,dir.z),minf(1.,dt*11.))
	g.double.head_tilt=.055*sin(1.7*g.since)+.145
	g.face.reveal(1.,.19+.51*smoothstep(.3,2.2,g.since))
	g.double.animate(dt,g.rig,false,stage==3)
	if g.double.position.distance_to(victim.position)<.93 and g.can_touch(victim):
		catch_victim(g,victim)

func catch_victim(g,victim):
	if g.crew:
		g.crew.catch_peer(victim)
		return
	keypad=false
	input=""
	g.program.hide()
	g.change(g.CAUGHT)
	g.double.show()
	g.sound.cue("grab")
	g.rig.kit.hide_kit()
	g.rig.figure.hide()
	g.rig.beam.hide()
	g.layers(g.double,8)
	g.double.reparent(g.eye)

func update(g,dt):
	elapsed+=dt
	if stage==1:
		g.hall.seats_ready(seats.size()==4)
		patrol.update(g,dt)
	if stage==2:corridor.walk(g,dt)
	if stage==3:corridor.run(g,dt)
	if stage==4:ending.update(g,dt)
