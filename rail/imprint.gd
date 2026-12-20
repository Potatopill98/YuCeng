extends RefCounted

# The windows can lie; the punched stub and the player's own view never do.
# All animation is a reading of service.stamp / peer.marked. It must still make
# sense to a player who joined after the speakers changed their story.
const S=preload("res://rail/service.gd")
const FLOOR=preload("res://rail/emulsion.gdshader")
const PALE=Color("b9f6de")
const GOLD=Color("ffc773")
const ALARM=Color("ff946c")
var roll=ShaderMaterial.new()
var windows=[]
var projectors=[]
var boards=[]
var photo_gates=[]
var phase=-1
var stamp=-90.
var warned=false
var stage=-1
var armed=false
var copied=false
var progress=0.
var serial_key=-1
var skin_key=-1
var proof
var safelight=0.
var sample_age=0.

func bench(b,a):
	if b.phase!=S.CHECK or a.p.z<10.8 or a.p.z>15.4 or absf(absf(a.p.x)-22.)>4.: return 0
	return -1 if a.p.x<0 else 1

# Both service rooms teach the same physical action without risking a real
# ticket. The west sample is local, while east reads the host's actual tape.
# The latter only reveals already played characters, in their original order.
func exposed_tape(b,t):
	if b.playback<0.: return ""
	var seen=clampi(floori((t-b.playback)/1.2)+1,0,4)
	var line=""
	for i in 4: line+=("  "+b.KEYS[b.signal_key(i)] if i<seen else "  ·")
	return line

func bench_card(u,game,b,a,which):
	var top=172
	var heavy=game.level.heavy
	var west=which<0
	var training=west and b.lights==15
	var peeled=training and sample_age>=S.PEEL_FOR
	var title="负片试照    /    西线" if west else "电报纸带    /    东线"
	var body=""
	var hint=""
	if west:
		if training:
			body="047    /    "+("试揭完成" if peeled else "副联未揭")
			hint="原票还在，只揭掉副联。" if peeled else "熄灯，按住 Ctrl 试揭副联"
		else:
			for i in 4: body+=("  ●" if b.lights&(1<<i) else "  ○")
			hint="扳一档，左右同翻。四灯全亮。"
	elif b.playback<0.:
		body="纸带未动"
		hint="放带收四字，倒序回电。"
	elif b.heard==4:
		body="回电已收"
		hint="广播可以改口，存根不会。"
	else:
		body="收报"+exposed_tape(b,game.game.time_passed) if b.peeling(a) else "背印    /    遇光消失"
		hint="从末字开始回电。" if b.peeling(a) else "熄灯蹲下，透看原纸带。"
	u.bar(40,top,337,88,Color("e4dcc2f3"))
	u.bar(40,top,6,88,u.SEAL if training and not peeled else u.INK)
	u.letters(60,top+30,title,21,u.INK,heavy)
	u.stroke(60,top+42,360,top+42,u.RULE)
	u.letters(60,top+72,body,22,u.SEAL,heavy)
	var baseline=top+97
	u.bar(40,baseline,347,40,Color("0b1618df"))
	u.letters(54,baseline+27,hint,20,PALE,heavy)
	if training and not peeled and sample_age>0.: u.bar(40,baseline+37,347*sample_age/S.PEEL_FOR,3,PALE)

func register_counter(plaque):
	windows.append(plaque.get_child(-1))

func build(g):
	roll.shader=FLOOR
	roll.set_shader_parameter("grain",g.grain)
	roll.set_shader_parameter("center",S.TRACK_Z)
	roll.set_shader_parameter("shade",S.SHADE)
	for side in [-1,1]:
		var patch=MeshInstance3D.new()
		patch.mesh=QuadMesh.new()
		patch.mesh.size=Vector2(S.FAR_EDGE-S.NEAR_EDGE,S.HALL_S-S.HALL_N)
		patch.material_override=roll
		patch.cast_shadow=0
		g.add_child(patch)
		patch.position=Vector3(side*(S.NEAR_EDGE+S.FAR_EDGE)*.5,.029,(S.HALL_N+S.HALL_S)*.5)
		patch.rotation.x=-PI*.5
		photo_gates.append(patch)
		# Keep the reader above head height. Its arrow is visible looking
		# down either side of the lane from the receipt machine.
		var bridge=g.root3(g.stage,Vector3(side*6.32,2.81,S.TRACK_Z),-side*PI*.5)
		for edge in [-1,1]:
			g.beam(bridge,Vector3(edge*.84,.14,0),Vector3(edge*.84,.84,0),.021,g.STEEL)
		g.box(bridge,Vector3.ZERO,Vector3(2.33,.51,.27),g.DARK,4)
		g.box(bridge,Vector3(0,.013,.143),Vector3(2.21,.414,.028),g.BLACK,4)
		boards.append(g.label(bridge,Vector3(0,.013,.164),"齿孔内避光",.00328,g.AMBER,true))
		for edge in [-1,1]:
			g.box(bridge,Vector3(edge*.995,0,.161),Vector3(.048,.332,.014),g.MINT,-1,false,.67)
		g.box(bridge,Vector3(0,-.286,0),Vector3(2.16,.078,.221),g.STEEL,4)
		projectors.append(g.box(bridge,Vector3(0,-.289,.117),Vector3(2.11,.062,.027),g.AMBER,-1,false,.72))
		g.label(bridge,Vector3(0,0,-.151),"熄灯  /  蹲下揭副联",.00234,g.AMBER,true).rotation.y=PI
	# The original before it leaves the slot. Printing happens under the lip,
	# behind the player-facing edge, so do not overdraw the steel insert.
	proof=g.label(g,Vector3(0,1.206,-2.752),"047",.00045,g.INK,true)
	proof.rotation.x=-PI*.5+.15
	proof.hide()

func display(g,b,state,forgery,soft):
	var key=b.serial[0]*1000+b.serial[1]
	var style=b.phase+8*int(forgery)+16*b.later+32*int(soft)+64*state+256*int(copied)
	if key==serial_key and style==skin_key: return
	serial_key=key
	skin_key=style
	var tint=GOLD if soft else ALARM
	var active=b.phase==S.REFUND
	for patch in photo_gates: patch.visible=b.phase in [S.ENTRY,S.CHECK,S.PRINTING,S.REFUND]
	for i in 2:
		var sign=boards[i]
		var lens=projectors[i]
		lens.visible=active
		var shown=state if active else S.SHUT
		sign.text=["熄灯走齿孔","快门上弦","正在复印"][shown]
		sign.modulate=[PALE,GOLD,tint][shown]
		if b.phase==S.RUN: sign.text="回南闸封窗"
		elif b.phase==S.BOARD: sign.text="北站台乘车"
		elif copied: sign.text="熄灯蹲下揭票"
		lens.material_override=g.material(["63c1b8","ffbb53","f59a53" if soft else "fe6831"][shown],-1,.91)
		var window=windows[i*2]
		window.text="047    /    票号  "+b.bill(i) if b.phase in [S.CHECK,S.PRINTING,S.REFUND] else ("RETURN   /   WEST" if i==0 else "RETURN   /   EAST")
		window.modulate=PALE if i==0 else GOLD
		if active and copied:
			window.text="存根曝光  /  熄灯蹲下揭票"
			window.modulate=tint
		elif active and i==(1-b.later if forgery else b.later):
			window.text="广播请退    "+b.bill(i)
			window.modulate=GOLD
	windows[1].text="人工复核  /  只认打孔存根"
	if b.phase==S.PRINTING or active:
		windows[1].text="先印 "+b.bill(1-b.later)+"     后印 "+b.bill(b.later)
	windows[1].modulate=PALE
	proof.text="047  /  后 "+b.bill(b.later)
	roll.set_shader_parameter("softness",float(soft))
	roll.set_shader_parameter("fringe",0.)

func update(g,game,dt):
	var r=game.game
	var b=r.service
	var a=r.peers[r.me]
	var t=r.time_passed
	var age=t-b.stamp
	var state=b.shutter(t)
	var active=b.phase==S.REFUND
	var soft=g.lighting.reduced or g.lighting.cotton
	var marked=active and a.get("marked",false)
	var altered=active and age>=S.FLIP_AT
	if phase!=b.phase or stamp!=b.stamp:
		phase=b.phase
		stamp=b.stamp
		warned=altered
		copied=marked
		stage=-1
		progress=0.
		armed=false
	proof.visible=g.receipt.visible and age>=S.READ-.1
	if not active:
		# The dormant strip still leads from the validation window to both
		# booths. No phase clock runs after a refund or a return to the gate.
		safelight=0.
		if bench(b,a)==-1 and b.lights==15:
			if sample_age<S.PEEL_FOR:
				sample_age=sample_age+dt if b.peeling(a) else 0.
				if sample_age>=S.PEEL_FOR: g.sound("chime",null,-17.).pitch_scale=1.27
		else: sample_age=0.
		roll.set_shader_parameter("winding",0.)
		roll.set_shader_parameter("exposing",0.)
		display(g,b,state,false,soft)
		return
	if copied!=marked:
		copied=marked
		progress=0.
		g.sound("rail_rip" if copied else "chime",null,-12.).pitch_scale=.71 if copied else 1.27
	if not warned and altered:
		warned=true
		g.sound("phone",Vector3(0,2.8,-2.6),-11.).pitch_scale=.64
	if stage!=state:
		if state==S.WINDING: g.sound("relay",null,-13.).pitch_scale=.57
		elif state==S.EXPOSING: g.sound("punch",null,-11.).pitch_scale=.68
		stage=state
	var danger=b.exposed(a,t)
	var acting=b.peeling(a) if copied else danger
	if not acting: progress=0.
	else: progress=minf(.96,progress+dt/(S.PEEL_FOR if copied else S.EXPOSE_FOR))
	armed=danger
	var drive=fposmod(age-S.ROLL_START,S.CYCLE) if age>=S.ROLL_START else -1.
	var close_at=S.WIND_TIME+S.OPEN_TIME
	var raised=smoothstep(.0,S.WIND_TIME,drive)*(1.-smoothstep(close_at,close_at+.69,drive))
	var expose=smoothstep(S.WIND_TIME-.19,S.WIND_TIME+.24,drive)*(1.-smoothstep(close_at,close_at+.43,drive))
	safelight=(.22*raised+.78*expose)*(.26 if soft else .63)
	roll.set_shader_parameter("winding",raised)
	roll.set_shader_parameter("exposing",expose)
	display(g,b,state,altered,soft)

func hud(u,game):
	var r=game.game
	var b=r.service
	var a=r.peers[r.me]
	var t=r.time_passed
	var age=t-b.stamp
	var live=b.phase==S.REFUND
	var which=bench(b,a)
	if which!=0:
		bench_card(u,game,b,a,which)
		return
	if not live and not (b.phase in [S.CHECK,S.PRINTING] and (game.guidance or b.phase==S.PRINTING)): return
	var marked=live and a.get("marked",false)
	var heavy=game.level.heavy
	var phase_ink=u.SEAL if marked else u.INK
	var tint=GOLD if game.cotton or game.level.lighting.reduced else ALARM
	# Physical stock on the left. The contradictory loudspeaker is separate
	# so it can never overwrite the actual record, even at small resolutions.
	var y=172.
	u.bar(40,y,348,90,Color("e4dcc2f3"))
	u.bar(40,y,6,90,phase_ink)
	for i in 6: u.draw_circle(Vector2(377,y+9.+14.*i),3.,Color("49463b"))
	u.letters(61,y+30,"047    /    "+("打孔存根" if live else "待复核"),21,phase_ink,heavy)
	u.stroke(60,y+42,358,y+42,u.RULE)
	var line="○  %d        △  %d"%b.serial
	if live:
		var ends=["西","东"]
		line="先  "+ends[1-b.later]+b.bill(1-b.later)+"     后  "+ends[b.later]+b.bill(b.later)
	u.letters(61,y+73,line,21,u.INK,heavy)
	if not live: return
	var text=""
	var color=PALE
	if marked:
		text="存根曝光  /  "+("F 关手电，再按住 Ctrl" if a.lit else "揭票中，按住 Ctrl" if b.peeling(a) else "按住 Ctrl 揭掉副联")
		color=tint
	elif armed:
		text="手电照穿了票！  F 关灯" if a.lit else "正在复印！  Ctrl 蹲下"
		color=tint
	elif b.photo_floor(a.p) and b.sheltered(a) and not a.lit:
		text="已遮光    /    存根完好"
	elif b.shutter(t)==S.WINDING:
		text="快门上弦    /    熄灯走齿孔"
		color=GOLD
	elif b.shutter(t)==S.EXPOSING:
		text="快门已开    /    熄灯走齿孔"
		color=tint
	else:
		text="F 熄灯，再走齿孔或蹲行" if a.lit else "沿齿孔走，或按住 Ctrl 蹲行"
	var top=y+99
	u.bar(40,top,359,43,Color("101a1bdd"))
	u.letters(55,top+29,text,21,color,heavy)
	if progress>0.: u.bar(40,top+40,359*progress,3,color)
	if age>=S.FLIP_AT and age<S.FLIP_AT+4.19 and b.mistakes==0:
		u.bar(578,153,444,49,Color("101a1bec"))
		u.letters(800,186,"站内广播    /    047，改退  "+b.bill(b.broadcast(t)),23,GOLD,heavy,.5)

