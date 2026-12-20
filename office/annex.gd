extends "res://interior.gd"

# Object 5 remains reserved for revives in the base floors. All three annexes
# use the same world coordinates for gaze selection and host reach checks.
var chapter
var screens={}
var bulbs=[]
var racks=[]
var labels=[]
var traces=[]
var shutters=[]
var barriers=[]
var gate_lamps=[]
var powered=true
var trace_cache=-1
var last_zone=-1
const CREAM_TILE="bfb9a6"
const JADE="274744"
const GOLD="ecbf74"
const PAPER="fff1bf"

static func point(f,obj):
	if f==0:
		if obj<10: return Vector3(-22+(obj-7.5)*1.04,1.37,11.28)
		return Vector3(22+(obj-12)*1.01,1.37,11.28)
	if f==1:
		if obj<=8: return Vector3((obj-7)*12,1.44,-21 if obj!=7 else -29)
		if obj==15: return Vector3(0,1.47,-14.1)
		return Vector3((obj-11.5)*1.29,1.38,-22.96)
	var cx=[-17,17,0][int((obj-6)/9.)]
	var cell=(obj-6)%9
	return Vector3(cx+(cell%3-1)*.66,2.16-floori(cell/3.)*.65,1.35 if cx!=0 else 11.15)

static func close(p,f,obj):
	var d=point(f,obj)-p
	if f==1 and obj==15: return absf(d.x)<1.68 and d.z>0. and d.z<2.5
	return absf(d.x)<1.9 and d.z<0. and d.z> -2.45

func focus(b,p,cam):
	var pick=-1
	var best=.72
	for obj in range(6,15 if chapter==0 else 16 if chapter==1 else 33):
		if not b.near(p,obj): continue
		var aim=-cam.global_basis.z.dot((point(chapter,obj)-cam.position).normalized())
		if aim>best:
			best=aim
			pick=obj
	return pick

func make(level,f):
	grain=level.grain
	font=level.font
	heavy=level.heavy
	chapter=f
	stage=root3(self,Vector3.ZERO)
	match chapter:
		0: substation()
		1: basement()
		2: exchange()
	batch_static()
	level.blocks.append_array(blocks)

func slab(x,z,w,d,tint=JADE,height=3.56):
	box(stage,Vector3(x,height*.5,z),Vector3(w,height,d),tint,0,true)
	box(stage,Vector3(x,.15,z),Vector3(w+.024,.29,d+.024),DARK,4)
	box(stage,Vector3(x,1.05,z),Vector3(w+.035,.068,d+.035),GOLD,4)

func floor_at(x,z,w,d,tone="877f6b"):
	box(stage,Vector3(x,-.11,z),Vector3(w,.22,d),tone,1,true)
	box(stage,Vector3(x,3.65,z),Vector3(w,.21,d),"968e7c",3)

func tube(x,z,hue="caffed",energy=1.65):
	box(stage,Vector3(x,3.35,z),Vector3(2.16,.16,.42),DARK,4)
	for i in [-1,1]:
		box(stage,Vector3(x,3.23,z+i*.108),Vector3(2,.08,.055),hue,-1,false,2.6)
	light(stage,Vector3(x,2.99,z),hue,energy,7.7)

func board(x,y,z,w,txt,rot=0.,tint=PAPER):
	var base=root3(stage,Vector3(x,y,z),rot)
	box(base,Vector3.ZERO,Vector3(w,.55,.078),BLACK,4)
	box(base,Vector3(0,-.245,.047),Vector3(w-.11,.022,.011),GOLD,-1,false,.7)
	var card=label(base,Vector3(0,.015,.052),txt,.00315,tint,true)
	card.pixel_size=minf(.00315,(w-.18)/maxi(1,txt.length())/80.)
	return card

func button(at,id,cap):
	var housing=root3(stage,at)
	box(housing,Vector3(0,0,-.13),Vector3(.85,.72,.22),"1d2e2c",4)
	box(housing,Vector3(0,0,-.018),Vector3(.74,.61,.032),STEEL,4)
	for s in [-1,1]:
		for v in [-1,1]: box(housing,Vector3(.331*s,.26*v,.002),Vector3(.035,.036,.026),DARK)
	box(housing,Vector3(0,0,.02),Vector3(.576,.43,.064),BLACK,-1,false,.35)
	screens[id]=label(housing,Vector3(0,0,.06),cap,.0027 if cap.length()<3 else .00182,PAPER,true)

func cabinet(x,z,yaw):
	var a=root3(stage,Vector3(x,0,z),yaw)
	box(a,Vector3(0,1.28,0),Vector3(1.52,2.56,.76),"50645c",4,true)
	for s in [-1,1]:
		box(a,Vector3(s*.375,1.3,.4),Vector3(.73,2.46,.06),"697b74",4)
		for k in 6: box(a,Vector3(s*.375,2.38-.052*k,.438),Vector3(.56,.026,.017),DARK)
		box(a,Vector3(s*.19,1.34,.46),Vector3(.06,.25,.09),DARK,4)
		box(a,Vector3(s*.375,1.8,.438),Vector3(.32,.167,.008),CREAM_TILE)

func substation():
	for s in [-1,1]:
		floor_at(17.75*s,16,20.5,12)
		slab(17.75*s,10.23,20.5,.21,CREAM_TILE)
		slab(17.75*s,21.88,20.5,.24,CREAM_TILE)
		slab(27.87*s,16,.26,12,CREAM_TILE)
		slab(7.64*s,21,.22,2)
		slab(15.65*s,14.28,.36,8.25)
		for j in 3: cabinet(s*19,16.05+j*1.54,-s*PI*.5)
		for z in [14.,19.34]:
			tube(10*s,z)
			tube(22*s,z,"ffd6a0")
		tube(16*s,20.)
		tube(26*s,14.)
		for j in 3:
			beam(stage,Vector3(8*s,3.03,17+j*.2),Vector3(27*s,3.03,17+j*.2),.071,"955b41")
		for k in [-1,1]:
			board(s*11.7,2.43,15,3.1,"检修光栅    /    低头通过",k*PI*.5)
		for z in [10.55,21.6]: slab(s*11.7,z,.29,.31,DARK,2.66)
		shutters.append(box(stage,Vector3(11.7*s,1.35,16),Vector3(.04,.052,11),"ff7651",-1,false,2.1))
		# A standing capsule hits the whole field. A crouched one is 1.29 m tall.
		barriers.append(hit(stage,Vector3(11.7*s,2.47,16),Vector3(.13,2.24,11.6),false))
		for z in [12.,15.,18.,21.]: gate_lamps.append(light(stage,Vector3(s*11.7,1.33,z),"ff7856",.37,2.36))
		board(s*15.65,2.27,16.4,3.5,"←  配电" if s<0 else "电报  →",-s*PI*.5)
		board(s*22,2.8,11.08,5.87,"西   /   牵引配电    04 – W" if s<0 else "东   /   末班电报    04 – E")
		slab(s*22,10.78,5.9,.73,"324946",2.55)
		board(s*22,.62,11.22,5.62,"每扳一档，左右联动。四灯齐亮方可送电。" if s<0 else "先放带。纸带从末端卷回，回电也从末字开始。")
		board(s*22,2.32,21.67,4.6,"南闸   /   回到候车厅",PI)
	for j in 4:
		var at=point(0,6+j)
		button(at,6+j,str(j+1))
		bulbs.append(oval(stage,at+Vector3.UP*.665,Vector3(.31,.31,.21),MINT,-1,1.75))
	for j in 5: button(point(0,10+j),10+j,["放带","梅","兰","竹","菊"][j])
	labels.append(board(22,2.06,11.2,5.3,"电报室    /    纸带未装入"))
	
func sync_gate(b):
	var active=not b.restored()
	if active==powered: return
	powered=active
	for field in barriers: field.collision_layer=1 if powered else 0
	for mesh in shutters: mesh.visible=powered
	for lamp in gate_lamps: lamp.visible=powered

func update_rail(b,t):
	for i in 4:
		bulbs[i].visible=bool(b.lights&(1<<i))
		screens[6+i].modulate=Color(MINT if bulbs[i].visible else PAPER)
	var step=floori((t-b.playback)/1.2)
	var tape="回电    "
	for j in 4: tape+=("  "+b.KEYS[b.signal_key(3-j)] if j<b.heard else "  ·")
	if b.playback<0.: tape="电报室    /    等待放带"
	elif step in range(4): tape="收报   %d / 4     【 %s 】"%[step+1,b.KEYS[b.signal_key(step)]]
	elif b.heard==4: tape="东线    /    回电已收"
	labels[0].text=tape


var tags=[]
var tag_back_mats=[]
var uniforms=[]
var laundry
var return_coat
var door_beacon_mat
var door_beacon_light

func _enamel(parent,x,y,z,w,txt,rot=0.,tint=PAPER,h=.46):
	var base=root3(parent,Vector3(x,y,z),rot)
	box(base,Vector3.ZERO,Vector3(w,h,.062),"7a6544",4)
	box(base,Vector3(0,0,.027),Vector3(w-.056,h-.056,.018),"172b29",4)
	for sy in [-1.,1.]:
		box(base,Vector3(0,sy*(h*.5-.026),.037),Vector3(w-.048,.014,.008),"a98e60",4)
	for sx in [-1.,1.]:
		for sy in [-1.,1.]:
			box(base,Vector3(sx*(w*.5-.056),sy*(h*.5-.056),.040),Vector3(.021,.021,.011),"bda06d",4)
	var card=label(base,Vector3(0,0,.048),txt,.00285,tint,true)
	card.pixel_size=minf(.00285,(w-.22)/maxi(1,txt.length())/78.)
	return card

func _basement_tube(x,z,hue="d8f0dd",energy=1.08):
	var pl=root3(stage,Vector3(x,3.38,z))
	for s in [-1,1]:
		box(pl,Vector3(s*.84,.14,0),Vector3(.028,.28,.028),STEEL,4)
	box(pl,Vector3.ZERO,Vector3(2.14,.11,.36),"212a29",4)
	box(pl,Vector3(0,-.06,0),Vector3(2.04,.025,.28),"394846",4)
	for i in [-1,1]:
		box(pl,Vector3(0,-.095,i*.088),Vector3(1.94,.045,.042),hue,-1,false,1.85)
	return light(pl,Vector3(0,-.36,0),hue,energy,7.2)

func hanging_coat(parent,at,tint):
	var coat=root3(parent,at)
	for side in [-1,1]:
		beam(coat,Vector3(0,.66,0),Vector3(.37*side,.39,0),.024,"a48554")
		var arm=box(coat,Vector3(.378*side,.04,0),Vector3(.185,.796,.226),tint)
		arm.rotation.z=.18*side
		box(coat,Vector3(.43*side,-.29,0),Vector3(.2,.088,.245),"b89358").rotation.z=.18*side
		box(coat,Vector3(.165*side,-.277,.145),Vector3(.225,.232,.044),"283a37")
		box(coat,Vector3(.165*side,-.16,.172),Vector3(.23,.052,.021),STEEL,4)
		box(coat,Vector3(.115*side,.39,.148),Vector3(.13,.245,.067),DARK).rotation.z=-.59*side
	beam(coat,Vector3(0,.65,0),Vector3(0,1.03,0),.020,STEEL)
	box(coat,Vector3(0,-.04,0),Vector3(.643,1.015,.276),tint)
	# Subtle stitched yoke & reflective chest strip matching Workwear language.
	box(coat,Vector3(0,.34,.142),Vector3(.63,.16,.016),"263d3a")
	box(coat,Vector3(0,.185,.146),Vector3(.649,.095,.020),"c29a58")
	box(coat,Vector3(0,-.04,.148),Vector3(.024,1.03,.026),BLACK)
	box(coat,Vector3(0,0,.172),Vector3(.51,.20,.022),"141d1c",4)
	return coat

func _basement_slab(x,z,w,d,tint="7e8276",height=3.56):
	# Glazed teal tile wainscoting (k=2) on lower 1.32m + weathered plaster upper (k=0),
	# matching Ch1 / Ch7 municipal corridor craft.
	box(stage,Vector3(x,height*.5,z),Vector3(w,height,d),tint,2,true)
	box(stage,Vector3(x,.13,z),Vector3(w+.026,.26,d+.026),"1b2424",4)
	box(stage,Vector3(x,1.32,z),Vector3(w+.036,.065,d+.036),"8d754e",4)

func basement():
	floor_at(0,-22.15,31,17.5,"6b7167")
	# Reinforced concrete ceiling beams & wall pilasters for real architectural depth.
	for z in [-15.2,-19.4,-23.6,-27.8]:
		box(stage,Vector3(0,3.46,z),Vector3(30.4,.28,.34),"586058",0)
		for sx in [-1,1]:
			box(stage,Vector3(sx*15.16,1.76,z),Vector3(.38,3.52,.42),"55605a",2)
	for s in [-1,1]:
		_basement_slab(s*15.35,-22.15,.3,17.5)
		_basement_slab(s*6.15,-20.46,.39,8.34,"747e72")
		_basement_slab(s*9.04,-26.34,6.24,.33,"5d695f")
		# Preserve exact cabinet positions (ThreeStitches lore coat hangs on left -5.48,-16.917).
		for j in 4:
			cabinet(s*14.69,-15.74-1.61*j,-s*PI*.5)
			if j<2: cabinet(s*5.48,-17.68-j*1.63,-s*PI*.5)
		for z in [-17.,-24.6,-28.6]:
			_basement_tube(s*10,z,"d4edd9" if z>-27 else "f5c994",.96 if z>-27 else .84)
		for j in 4:
			beam(stage,Vector3(s*(7+j*.29),2.97,-30.69),Vector3(s*(7+j*.29),2.97,-13.68),.076,"6b4436")
			for cz in [-15.2,-19.4,-23.6,-27.8]:
				box(stage,Vector3(s*(7+j*.29),3.12,cz),Vector3(.18,.26,.07),"293332",4)
		for z in [-19.,-28.]:
			# Overhead industrial garment rail with matte-toned hanging uniforms.
			beam(stage,Vector3(6.38*s,2.76,z),Vector3(14.56*s,2.76,z),.028,STEEL)
			for j in 4:
				var coat=root3(stage,Vector3(s*(7.3+.86*j),2.73,z),.21*j)
				beam(coat,Vector3.ZERO,Vector3(0,-.26,0),.013,STEEL)
				var hue=["5a5244","6d6454","3f5454","635c4b"][j]
				box(coat,Vector3(0,-.74,0),Vector3(.50,1.02,.125),hue)
				for side in [-1,1]:
					box(coat,Vector3(side*.31,-.57,0),Vector3(.155,.67,.145),hue).rotation.z=side*.19
				box(coat,Vector3(0,-.52,.072),Vector3(.49,.054,.014),"a58756")
	_basement_slab(0,-13.54,31,.24)
	_basement_slab(0,-30.74,31,.24)
	_basement_slab(0,-23.58,8.46,1.08,"4b5c58",2.59)
	# Overhead conduit tucked along ceiling flank to south door solenoid lock (no center header glare).
	beam(stage,Vector3(-2.4,3.22,-23.2),Vector3(-2.4,3.22,-13.95),.038,"8f764e")
	beam(stage,Vector3(-2.4,3.22,-13.95),Vector3(0.,3.22,-13.95),.038,"8f764e")
	beam(stage,Vector3(0.,3.22,-13.95),Vector3(0.,2.45,-13.95),.036,"8f764e")
	_basement_tube(0,-16.8,"d6eedb",.86)
	for sx in [-2.6,2.6]:
		_basement_tube(sx,-20.4,"f8dfae",.92)
	_basement_tube(0,-27.16,"cfe8dc",.92)
	# Heavy riveted green-steel South Return Door with Ch1 enamel transom & solenoid lock lamp.
	_enamel(stage,0,2.76,-13.94,3.12,"返 院   /   南 门",PI,PAPER,.44)
	box(stage,Vector3(0,1.22,-13.82),Vector3(2.68,2.44,.54),"263433",4,true)
	box(stage,Vector3(0,1.18,-14.08),Vector3(2.38,2.30,.08),"334d47",4)
	for sx in [-1.,1.]:
		box(stage,Vector3(sx*.60,1.18,-14.12),Vector3(1.06,2.14,.04),"28403c",4)
		box(stage,Vector3(sx*1.26,1.18,-14.10),Vector3(.12,2.36,.12),"4d5753",4)
	box(stage,Vector3(0.,1.06,-14.17),Vector3(1.75,.075,.07),"a88b5a",4)
	# Solenoid lock status indicator mounted right above the door lintel.
	box(stage,Vector3(0.,2.38,-14.12),Vector3(.38,.16,.11),"1d2626",4)
	door_beacon_mat=StandardMaterial3D.new()
	door_beacon_mat.albedo_color=Color("d95335")
	door_beacon_mat.roughness=.32
	door_beacon_mat.emission_enabled=true
	door_beacon_mat.emission=Color("d95335")
	door_beacon_mat.emission_energy_multiplier=1.2
	var door_beacon=box(stage,Vector3(0.,2.38,-14.18),Vector3(.26,.09,.04),"d95335",-1,false,1.2)
	door_beacon.material_override=door_beacon_mat
	door_beacon_light=light(stage,Vector3(0.,2.34,-14.42),"e06544",.42,3.4)
	labels.append(_enamel(stage,0,1.56,-14.15,2.08,"尚 未 开 启",PI,"f0c48a",.36))
	labels.append(_enamel(stage,0,2.92,-22.98,6.8,"047   /   地 下 洗 印 室",0.,PAPER,.48))
	labels.append(_enamel(stage,0,.58,-22.97,7.5,"照胸牌，只收 047   /   交回中央衣架取钥匙",0.,"e4d5aa",.38))
	laundry=root3(self,Vector3.ZERO)
	# Three Inspection Coat Alcoves (West/North/East).
	for j in 3:
		var v=point(1,6+j)
		var unit=root3(stage,v-Vector3(0,1.44,.69))
		box(unit,Vector3(0,1.32,0),Vector3(2.14,2.64,.30),"1c3432",2,true)
		box(unit,Vector3(0,.05,.38),Vector3(2.04,.10,.76),"36413f",4)
		for side in [-1,1]:
			box(unit,Vector3(.92*side,1.28,.36),Vector3(.072,2.56,.70),"3c4846",4)
			box(unit,Vector3(.92*side,2.47,.66),Vector3(.11,.11,.11),"a6895a",4)
		beam(unit,Vector3(-.92,2.47,.66),Vector3(.92,2.47,.66),.034,"b09261")
		# Warm local inspection sconce inside each alcove.
		box(unit,Vector3(0,2.56,.54),Vector3(.58,.07,.14),"222d2c",4)
		box(unit,Vector3(0,2.51,.54),Vector3(.46,.03,.08),"ffdca0",-1,false,1.55)
		light(unit,Vector3(0,2.24,.72),"ffd699",.55,3.6)
		_enamel(stage,v.x,2.89,v.z-.04,2.34,["西   /   01","北   /   03","东   /   02"][j],0.,PAPER,.40)
		var coat=hanging_coat(laundry,v,"2f4c46")
		uniforms.append(coat)
		var bmat:=StandardMaterial3D.new()
		bmat.albedo_color=Color("1f3632")
		bmat.roughness=.46
		bmat.emission_enabled=true
		bmat.emission=Color("2d5e52")
		bmat.emission_energy_multiplier=.04
		var back=box(coat,Vector3(0,0,.184),Vector3(.46,.16,.008),"1f3632",-1,false,.05)
		back.material_override=bmat
		tag_back_mats.append(bmat)
		tags.append(label(coat,Vector3(0,0,.197),"···",.00186,MINT,true))
	# Round 0 Central Oak & Brass Return Counter + Gantry (Ch1 night_counter language!).
	box(laundry,Vector3(0.,.44,-22.72),Vector3(5.6,.88,.58),"5e3f2b",0)
	box(laundry,Vector3(0.,.90,-22.70),Vector3(5.72,.075,.66),"9e744e",0)
	box(laundry,Vector3(0.,.86,-22.37),Vector3(5.66,.022,.022),"b49662",4)
	for sx in [-2.68,2.68]:
		beam(laundry,Vector3(sx,.92,-22.76),Vector3(sx,2.46,-22.76),.036,"364240")
		box(laundry,Vector3(sx,2.45,-22.76),Vector3(.11,.11,.11),"a88b5a",4)
	beam(laundry,Vector3(-2.71,2.43,-22.76),Vector3(2.71,2.43,-22.76),.040,"b5945d")
	return_coat=hanging_coat(laundry,Vector3(-.645,1.39,-22.76),"2f4c46")
	label(return_coat,Vector3(0,0,.197),"047",.00186,MINT,true)
	_enamel(laundry,-2.05,1.72,-22.96,1.52,"回   收   架",0.,PAPER,.38)
	_enamel(laundry,2.05,1.72,-22.96,1.52,"工 号  047",0.,"f0d79a",.38)
	# Flanking linen sorting shelves.
	for j in 2:
		var x=4.69*(-1 if j==0 else 1)
		hit(stage,Vector3(x,1.21,-23.62),Vector3(1.16,2.42,1.16))
		box(laundry,Vector3(x,1.20,-23.62),Vector3(1.12,2.40,1.08),"2d3d3c",4)
		for shelf in 4:
			var sy=.36+shelf*.56
			box(laundry,Vector3(x,sy,-23.22),Vector3(1.04,.05,.46),"7d6245",0)
			box(laundry,Vector3(x+(shelf%2-.5)*.14,sy+.14,-23.22),Vector3(.68,.21,.36),["4c5f5d","7b715c","3d5552","666052"][shelf],0)
		_enamel(laundry,x,2.53,-22.98,1.36,"待洗工装" if j==0 else "已验封存",0.,PAPER,.34)
	var details=preload("res://courtyard/finishes.gd")
	details.new(self,laundry,"SortingDesk").laundry()
	details.new(self,laundry,"DryingNegatives").darkroom(self)

func update_yard(b):
	if not b.rear: return
	var unlocked:bool=b.done()
	labels[0].text="门 栓 已 开" if unlocked else "尚 未 开 启"
	labels[0].modulate=Color("99f4cf" if unlocked else "f0c48a")
	if door_beacon_mat:
		var dc:=Color("72f2c4" if unlocked else "d95335")
		door_beacon_mat.albedo_color=dc
		door_beacon_mat.emission=dc
		door_beacon_mat.emission_energy_multiplier=2.0 if unlocked else 1.2
	if door_beacon_light:
		door_beacon_light.light_color=Color("72f2c4" if unlocked else "e06544")
		door_beacon_light.light_energy=.85 if unlocked else .40
	labels[1].text="047   /   地 下 洗 印 室"
	labels[2].text="照胸牌，只收 047   /   交回中央衣架取钥匙"
	for j in 3:
		var revealed:bool=bool(b.found&(1<<j))
		var ratio:float=b.exposure_ratio(j) if b.has_method("exposure_ratio") else (1. if revealed else 0.)
		if revealed:
			tags[j].text=b.TAGS[posmod(j-b.offset,3)]+" "+b.SYMBOLS[b.clothes[j]]
			tags[j].modulate=Color("a3f5d1" if j==b.offset else "e7dbb4")
		elif ratio>.08:
			tags[j].text="显 影 中"
			tags[j].modulate=Color("ffe2a4").lerp(Color("a3f5d1"),ratio)
		else:
			tags[j].text="· · ·"
			tags[j].modulate=Color("88a39a")
		if j<tag_back_mats.size():
			var bm:StandardMaterial3D=tag_back_mats[j]
			bm.emission=Color("3a7c69" if revealed else "2e5c52")
			bm.emission_energy_multiplier=.55 if revealed else .04+ratio*.45
		uniforms[j].visible=j!=b.offset or (b.carrier<0 and not b.delivered)
	return_coat.visible=b.delivered

func exchange():
	# The two side passages join behind the printer, so the operator can
	# take a short route to either terminal or walk the full circuit.
	for s in [-1,1]:
		floor_at(16.96*s,4.25,13.12,8.5)
		floor_at(13.62*s,14.24,19.8,11.48)
		slab(s*15.43,.27,16.3,.33)
		slab(s*23.4,10,.24,20)
		slab(s*12.64,3.44,.32,6.22,"716854")
		slab(s*12.64,13.41,.32,8.8,"716854")
		slab(s*7.37,9.66,.26,2.97)
		for j in 5:
			cabinet(22.74*s,2.1+1.58*j,-s*PI*.5)
			cabinet(10.96*s,10.14+1.56*j,-s*PI*.5)
		for j in 3:
			cabinet((14.22+j*1.59)*s,11.42,0)
			cabinet((17.8+j*1.59)*s,15.44,PI)
		for x in [9.8,18.3]:
			for z in [3.4,8.1,17.88]: tube(s*x,z,"b7e7cb")
		board(12.39*s,1.98,2.39,3.93,"A    /    西档案室" if s<0 else "B    /    东文印室",-s*PI*.5)
		board(12.4*s,1.44,2.39,3.91,"机房走廊    /    黄灯预告，红灯停步",-s*PI*.5)
		board(12.4*s,2.24,12.61,4.61,"总台背面    /    C 会议室",-s*PI*.5)
		for z in [7.71,13.86,18.04]:
			shutters.append(light(stage,Vector3(15.3*s,2.56,z),"ff5233",0.,7.3))
		for j in 3:
			beam(stage,Vector3(s*(14.1+j*.26),3.03,.56),Vector3(s*(14.1+j*.26),3.03,19.8),.08,"6c4940")
	floor_at(0,14.24,7.44,11.48)
	slab(0,19.86,47,.23)
	slab(0,10.61,14.74,.72)
	tube(0,13.34)
	for s in [-1,1]:
		tube(s*4.95,17.62,"ffd6a0")
		shutters.append(light(stage,Vector3(4.77*s,2.72,15.22),"ff5233",0.,7.3))
		board(s*5.79,2.43,19.63,3.34,"总 台    /    由 两 侧 返 回",PI)
	for j in 3:
		var v=point(2,10+j*9)
		slab(v.x,v.z-.56,4.36,.96,"25403e",3.42)
		labels.append(board(v.x,2.98,v.z,4.25,["A    西档案室","B    东文印室","C    北会议室"][j]))
		board(v.x,.34,v.z,4.25,"左进右出    /    旋转方片接通信号")
		for i in 9:
			var at=point(2,6+j*9+i)
			box(stage,at,Vector3(.629,.614,.104),DARK,4)
			var row=[]
			for d in 4:
				var dir=Vector3(sin(d*PI*.5),cos(d*PI*.5),0)
				var bit=box(stage,at+dir*.155+Vector3.BACK*.073,Vector3(.105,.34,.023),PAPER,-1,false,.67)
				bit.rotation.z=-d*PI*.5
				row.append(bit)
			traces.append(row)
			screens[6+j*9+i]=label(stage,at+Vector3(.21,-.202,.08),str(i+1),.00139,"d0c49d",true)
		for s in [-1,1]:
			racks.append(label(stage,v+Vector3(s*1.351,0,.08),"送  →" if s<0 else "→  收",.00248,GOLD,true))

func update_exchange(b,t,soft):
	var watch=b.patrol(t)
	for lamp in shutters:
		lamp.light_color=Color("ff865a" if soft else "ff402b") if watch==2 else Color(GOLD)
		lamp.light_energy=0. if watch==0 else (2.2 if watch==1 or soft else 4.2)
	var key=b.turns+(b.zone<<18)+(b.wired<<20)+(b.phase<<22)
	if trace_cache==key: return
	trace_cache=key
	for j in 3:
		var active=b.zone==j and b.phase==b.READY and b.wired==j
		labels[j].text=["A    西档案室","B    东文印室","C    北会议室"][j]+("    /    已通" if b.wired>j else "    /    断线" if active else "    /    待登记")
		racks[j*2].position.y=point(2,6+j*9+b.PATHS[j][0]).y
		racks[j*2+1].position.y=point(2,6+j*9+b.PATHS[j][-1]).y
		var lit=b.live() if active else 0
		for i in 9:
			var ports=b.ports(j,i) if active else 10
			for d in 4:
				var mesh=traces[j*9+i][d]
				mesh.visible=bool(ports&(1<<d))
				mesh.material_override=material(MINT if b.wired>j or lit&(1<<i) else GOLD if active else "415554",-1,1.35 if b.wired>j or lit&(1<<i) else .45)


func rear_map(u,g,b):
	u.map_paper("04   家属院   /   "+"地下洗印室")
	var origin=Vector2(616,858)
	var scale_m:=18.2
	for i in 19: u.bar(334+i*30,248,1,464,Color("8769421a"))
	for i in 16: u.bar(334,248+i*30,554,1,Color("8769421a"))
	for part in blocks:
		u.draw_rect(Rect2(origin+part.position*scale_m,part.size*scale_m),Color(u.INK,.78))
	for i in [6,7,8,11,15]:
		var v=point(1,i)
		var at=origin+Vector2(v.x if i!=11 else 0.,v.z)*scale_m
		var active:bool=(i==15 and b.done()) or (b.round_idx==0 and i==11 and b.carrier>=0)
		u.bar(at.x-42,at.y-14,84,28,u.SEAL if active else u.INK)
		u.letters(at.x,at.y+6,("西架" if i==6 else "北架" if i==7 else "东架" if i==8 else "南门返院" if i==15 else "回收架"),17,u.WHITE,u.song,.5)
	for id in g.game.peers:
		var a=g.game.peers[id]
		var pos=origin+Vector2(a.p.x,a.p.z)*scale_m
		var tone:=Color("00795b") if id==g.game.me else Color("336285")
		var yaw:float=g.game.local_yaw if id==g.game.me else a.yaw
		u.draw_circle(pos,8,u.WHITE)
		u.draw_circle(pos,6.2,u.SEAL if a.down else tone)
		u.draw_line(pos,pos+Vector2(-sin(yaw),-cos(yaw))*16,tone,3.2,true)
		u.letters(pos.x+10,pos.y+16,"P%d"%(a.slot+1),15,u.INK,u.mono)
	u.stroke(928,235,928,711,u.RULE)
	u.letters(956,274,"胸牌拓印",28,u.SEAL,u.song)
	for i in 3:
		var line=b.record(i) if b.found&(1<<i) else ["西架","北架","东架"][i]+"    —  待照"
		u.letters(958,334+i*48,line,21,u.INK,u.book)
	u.stroke(956,496,1290,496,u.RULE)
	var notes:=["按 F 手电照胸牌一秒显字。","只取 047，步行交回中央架。","跑跳会让工装滑回原架。"]
	for i in notes.size():
		u.letters(958,538+i*40,notes[i],19,u.DIM,u.book)
	u.letters(958,690,"谁把那件工装又送来洗了？",19,u.SEAL,u.pen)
	u.bar(309,733,980,1,u.INK)
	u.letters(310,771,g.task_text(),20,u.INK,u.song)
	u.letters(1290,771,"Tab 收起",20,u.INK,u.book,1.)
