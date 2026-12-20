extends RefCounted
# Authoritative extension 4. One breach, one hunter, one set of flap clocks.
# Omitted from other chapters and never stepped by a guest.
const Route=preload("res://runout/breach/route.gd")
const FoldSpan=preload("res://runout/breach/fold_span.gd")
const STARTS=[Vector3(0,0,1.25),Vector3(1.25,0,1.95),Vector3(-1.25,0,1.95),Vector3(0,0,2.13)]
const CASE=Vector3(-3.42,0.,-3.)
const EXAMINE=17
const STATION=760.
const WARNING=1.07
# One authority clock drives the warning, revealed actor and contact.
# The opening grace is short and local; the long chase pace stays relentlessly close.
const APPEAR=1.35
const CONTACT_OPEN=2.45
const BREAK_WARN="封舱失效 · 全速按住 Shift 撤离"
const SIZE=21
const SCHEMA=1901.
const RELEASE=18
const CART=41.
const CARTS=[41.,464.,606.,698.]
const PIPE=148.
const PIPES=[148.,506.,620.]
const LOCK=200.
const TREAD_IN:=183.5
const TREAD_OUT:=187.6
const BLEED:=437.0
const BLEEDS:=[437.0,662.0]
const VENT_HALF:=3.4
const FAN=266.
const BELT=338.
const BELTS=[338.,568.]
const RACKS=[384.,399.]
const SEAL=742.
# The load bay exposes two voluntary run lines; neither touches the old exit route.
const DAMP_START=411.1
const DAMP_END=418.5
const DAMP_LEFT=-2.675
const DAMP_RIGHT=-1.325
var released=-1.
var broken=-1.
var layout=0
const WAIT=0
const FLEE=1
const WON=2
const LOST=3
const PAPER=Color("efdfb9")
const MINT=Color("a1ebd4")
var phase=WAIT
var opened=-1.
var admitted=0
var safe=0
var owners={}
var flap_at=[-1.,-1.,-1.,-1.,-1.]
var front=0.
var best=0.
var chase=-10.
var hunter=Vector3.ZERO
var yaw=0.
var hunter_branch=-1
var hunter_depth=0.
var fold_lane:int=-1
var fold_heading:=1.
var bias=0.
var end_at=-1.

func age(t):
	return maxf(0.,t-opened) if phase!=WAIT else -1.

func pack():
	return [SCHEMA,phase,opened,admitted,safe,front,chase,hunter.x,hunter.y,hunter.z,yaw,end_at,
		flap_at[0],flap_at[1],flap_at[2],flap_at[3],flap_at[4],best,released,broken,layout]

static func valid(row):
	if not row is Array or row.size()!=SIZE: return false
	for v in row:
		if typeof(v) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(v)): return false
	if row[0]!=SCHEMA or row[1]<0. or row[1]>LOST or row[1]!=floor(row[1]): return false
	for m in [3,4]:
		if row[m]<0. or row[m]>15. or floor(row[m])!=row[m]: return false
	if (int(row[4])&~int(row[3]))!=0: return false
	var sw=int(row[1])
	if row[2]<-1. or row[2]>1e6 or row[5]<0. or row[5]>STATION+.001 or row[6]<-10. or row[6]>STATION+32.: return false
	if absf(row[7])>160. or row[8]<-.3 or row[8]>4.5 or row[9]>5. or row[9]<-315. or absf(row[10])>PI+.001: return false
	if row[17]<0. or row[17]>row[5]+.001: return false
	if sw==WAIT:
		if row[2]!=-1. or row[3]!=0. or row[4]!=0. or row[5]!=0. or row[6]!=-10.: return false
	elif row[2]<0.: return false
	if sw in [WON,LOST]:
		if row[11]<row[2] or row[11]>1e6: return false
	elif row[11]!=-1.:
		return false
	if row[20]!=floor(row[20]) or row[20]<0 or row[20]>7: return false
	for k in [12,13,14,15,16,18,19]:
		if row[k]!=-1. and (sw==WAIT or row[k]<row[2] or row[k]>1e6): return false
	return true

func unpack(row):
	if not valid(row): return
	phase=int(row[1])
	opened=float(row[2])
	admitted=int(row[3])
	safe=int(row[4])
	front=float(row[5])
	chase=float(row[6])
	hunter=Vector3(row[7],row[8],row[9])
	yaw=float(row[10])
	end_at=float(row[11])
	best=float(row[17])
	released=float(row[18])
	broken=float(row[19])
	layout=int(row[20])
	for i in 5: flap_at[i]=float(row[i+12])

func in_party(a):
	return (admitted&(1<<int(a.slot)))!=0

func finished(a):
	return (safe&(1<<int(a.slot)))!=0

func trapped(a,_now):
	return phase!=WAIT and (not in_party(a) or finished(a) or phase==LOST)

func near(p,object):
	return phase==WAIT and object==EXAMINE and p.distance_to(CASE)<5.

# Signs, moving geometry and forces read the same three host-selected bits.
func lane(bit):
	return 1 if layout&(1<<bit) else -1

func transport(track,a):
	if a.air: return Vector3.ZERO
	var data=track.nearest(a.p)
	if data.z<0.: return Vector3.ZERO
	var d=data.x
	# High-pressure steam headers strike standing runners only; crouching or dry side clears cleanly.
	for bi in BLEEDS.size():
		var b_pos:float=BLEEDS[bi]
		if absf(d-b_pos)<VENT_HALF:
			var dir:Vector3=track.at(d).direction_to(track.at(d+.4))
			var flip:float=1. if bi==0 else -1.
			var side:float=dir.cross(Vector3.UP).dot(a.p-track.at(d))*lane(2)*flip
			var spray:float=smoothstep(-.40,.32,side)*(1.-smoothstep(.23,.67,a.crouch))
			return -dir*spray*2.75*(1.-smoothstep(2.45,VENT_HALF,absf(d-b_pos)))
	if d>=252. and d<=266.:
		var forward=track.at(d).direction_to(track.at(d+.5))
		var right=forward.cross(Vector3.UP)
		var gust=smoothstep(252.,255.,d)*(1.-smoothstep(262.,266.,d))
		return -right*lane(0)*gust*(.72 if a.crouch>.6 else 2.05)
	for belt_idx in BELTS.size():
		var b_mid:float=BELTS[belt_idx]
		if absf(d-b_mid)<=7.5:
			var forward=track.at(d).direction_to(track.at(d+.5))
			var right=forward.cross(Vector3.UP)
			var flip:float=1. if belt_idx==0 else -1.
			var side=right.dot(a.p-track.at(d))*lane(1)*flip
			return forward*(2.75 if side>.12 else -1.95 if side<-.12 else 0.)
	return Vector3.ZERO

func on_tread(track,a,data:Vector3)->bool:
	if data.z<0. or data.x<TREAD_IN or data.x>TREAD_OUT or a.air:return false
	var mid:Vector3=track.at(data.x)
	var left:float=mid.direction_to(track.at(data.x+.4)).cross(Vector3.UP).dot(a.p-mid)
	return left<-.56 and left> -1.96

func can_release(p,track):
	if phase!=FLEE or released>=0.: return false
	var at=track.nearest(p)
	return at.z>=0. and at.x>=LOCK-12. and at.x<LOCK and at.y<2.5

func focus(p,cam,track=null):
	if track and can_release(p,track): return RELEASE
	if not near(p,EXAMINE): return -1
	var toward=CASE+Vector3.UP*1.52-cam.global_position
	return EXAMINE if toward.length()>.001 and (-cam.global_basis.z).dot(toward.normalized())>.64 else -1

func prompt(obj):
	if obj==RELEASE and phase==FLEE and released<0.: return "E    拉开全组隔离闸"
	return "E    复核样本 047" if obj==EXAMINE and phase==WAIT else ""

func action(r,id,obj):
	var a=r.peers[id]
	if obj==RELEASE:
		if in_party(a) and not finished(a) and can_release(a.p,r.level.track):
			released=r.time_passed
			r.sync_progress()
		return
	if not near(a.p,obj): return
	if not r.clear_line(a.p,CASE): return
	if Vector2(CASE.x-a.p.x,CASE.z-a.p.z).dot(Vector2(-sin(a.yaw),-cos(a.yaw)))<.3: return
	phase=FLEE
	layout=(randi()&3)|((r.runout_epoch&1)<<2)
	opened=r.time_passed
	for member in r.peers:
		var seat=r.peers[member].slot
		owners[seat]={peer=member,body=r.bodies[member].get_instance_id()}
		admitted|=1<<int(seat)
	r.sync_progress()

func retire_departed(r):
	var changed=false
	for seat in owners.keys():
		var old=owners[seat]
		var id=old.peer
		if r.peers.has(id) and r.peers[id].slot==seat and r.bodies[id].get_instance_id()==old.body: continue
		owners.erase(seat)
		admitted&=~(1<<int(seat))
		safe&=~(1<<int(seat))
		changed=true
	return changed

static func damping_lane(track,p:Vector3,data:Vector3,air:bool) -> bool:
	if air or data.z<0. or data.x<DAMP_START or data.x>DAMP_END: return false
	var center:Vector3=track.at(data.x)
	var forward:Vector3=center.direction_to(track.at(data.x+.5))
	var lateral:=forward.cross(Vector3.UP).dot(p-center)
	return lateral>=DAMP_LEFT and lateral<=DAMP_RIGHT

func _pursue_fold(step:float,along:float,at:Vector3,track) -> bool:
	if not FoldSpan.is_local(chase):
		fold_lane=-1
		fold_heading=1.
		return false
	var has_target:=FoldSpan.is_local(along)
	var desired:=int(has_target and FoldSpan.outer_side(track,along,at))
	# Change lane only in the actual shared openings. If the runner stays
	# in the other lane, round the divider and come back after them.
	if fold_lane<0 or chase<=305. or chase>=FoldSpan.TURN_BACK: fold_lane=desired
	var next:float=float(chase)+step
	if has_target:
		if fold_lane==desired:
			next=move_toward(chase,along+.15,step)
		else:
			next=minf(next,FoldSpan.TURN_BACK)
	if absf(next-chase)>.0001: fold_heading=signf(next-chase)
	chase=next
	return true

func pursue(dt,elapsed,data,local_at,track,damped=false,fold=false,cargo=null):
	var along=data.x
	var branch=-1-roundi(data.z) if data.z<0. else -1
	var zone=track.band(along)
	var rate=lerpf(7.58,8.10,clampf(best/track.total,0.,1.))
	# Tighter heavy-horror rubber-band: 047 stays relentlessly breathing down your neck
	# across all 8 zones while leaving fair execution margin for clean sprints.
	var window=[9.6,9.0,9.2,8.8,9.2,8.2,7.8,6.8][zone]
	rate+=clampf((best-chase-window)*.48,0.,2.25)
	if along<track.total-28. and along-chase<7.2: rate-=.72
	if best<56.: rate=7.65
	# 047 looks back to the unmuted steel briefly. Standing still, jumping
	# or pacing the strip backwards does not repeatedly buy breathing room.
	var listens:bool=damped and hunter_branch<0 and chase>DAMP_START-20.
	if listens: rate=maxf(4.7,rate-2.65)
	if elapsed>WARNING:
		var step=dt*rate
		if fold and hunter_branch<0 and branch<0 and _pursue_fold(step,along,local_at,track):
			pass
		elif hunter_branch>=0:
			if branch==hunter_branch: hunter_depth=move_toward(hunter_depth,data.y,step)
			else:
				hunter_depth=move_toward(hunter_depth,0.,step)
				if hunter_depth<.001: hunter_branch=-1
		elif branch>=0 and chase+step>=along:
			hunter_branch=branch
			hunter_depth=maxf(0.,chase+step-along)
			chase=along
		elif branch>=0 or data.y<2.3 or chase<along-1.12:
			chase+=step
		elif chase<0.:
			# Rear lobby seats can be outside the 2.3 m lane. Finish emerging
			# before the lateral pursuit limit holds the hunter at the entrance.
			chase=minf(0.,chase+step)
	var around:bool=fold and FoldSpan.is_local(chase)
	var m=FoldSpan.hunter_point(track,chase,fold_lane==1) if around else track.at(chase)
	var aim=FoldSpan.hunter_heading(track,chase,fold_lane==1,fold_heading) if around else track.at(chase+1.2)-m
	if chase<0. and hunter_branch<0:
		# For negative lead, emerge out of the broken vessel, not an
		# apparently invisible actor already clamped to a player's feet.
		var u=smoothstep(APPEAR,2.39,elapsed)
		m=CASE.lerp(track.at(0.),u)
		aim=track.at(.15)-m
	if hunter_branch>=0:
		m=track.spur_at(hunter_branch,hunter_depth)
		var ahead=1.2 if branch==hunter_branch else -1.2
		aim=track.spur_at(hunter_branch,hunter_depth+ahead)-m
		bias=0.
	elif branch<0 and around:
		bias=0.
	elif branch<0:
		if chase>along-2. and data.y>1.: bias=move_toward(bias,data.y,dt*5.9)
		else: bias=move_toward(bias,0.,dt*9.)
		var offset=local_at-track.at(along)
		offset.y=0.
		m+=offset.normalized()*bias
	if cargo and hunter_branch<0: m.y+=float(cargo.rise_for_hunter(chase))
	hunter=hunter.move_toward(m,10.2*dt)
	if aim.length_squared()>.05:
		yaw=atan2(aim.x,aim.z)
		if listens: yaw=wrapf(yaw-.28,-PI,PI)

func simulate(r,dt):
	r.level.apply_authored_doors(self,r.time_passed)
	if phase!=FLEE: return
	var dirty=retire_departed(r)
	var track=r.level.track
	var now=r.time_passed
	var local=Vector3.ZERO
	var selected=Vector3.ZERO
	var have=false
	var slowest=INF
	var bare=INF
	for id in r.peers:
		var a=r.peers[id]
		if not in_party(a) or finished(a): continue
		var dest=track.nearest(a.p)
		front=maxf(front,dest.x)
		if released<0. and on_tread(track,a,dest):
			released=now
			dirty=true
		if broken<0. and dest.z>=0. and dest.x>SEAL-1.42 and dest.x<SEAL:
			var input=r.controls[id]
			var intent=Vector3(input[0].x,0,input[0].y).rotated(Vector3.UP,a.yaw)
			if input[2] and not input[7] and now-input[4]<.38 and intent.dot(track.at(SEAL).direction_to(track.at(SEAL+1.)))>.45:
				broken=now
				dirty=true
		if dest.x>track.total-.8 and dest.z>=0. and dest.y<2.4:
			safe|=1<<int(a.slot)
			dirty=true
			continue
		var score=dest.x-(dest.y*.02 if dest.z<0. else 0.)
		if not (r.level.machinery and damping_lane(track,a.p,dest,a.air)): bare=minf(bare,score)
		if score<slowest:
			have=true
			slowest=score
			selected=dest
			local=a.p+Vector3.UP*a.alt
	for i in r.level.flaps.size():
		if flap_at[i]<0. and front>=r.level.flaps[i].d-7.3:
			flap_at[i]=now
			dirty=true
	if not have:
		end_at=now
		phase=WON if admitted!=0 and safe==admitted else LOST
		r.outcome=r.WON if phase==WON else r.LOST
		dirty=true
	else:
		# Only footsteps at the hunted seat matter. If two runners are
		# effectively alongside one another, a bare steel step is still heard.
		var damped:bool=bare>slowest+.18 and selected.x>best+.0001
		best=maxf(best,selected.x)
		pursue(dt,age(now),selected,local,track,damped,r.level.use_fold_span,r.level.return_case_cut)
		if age(now)>=CONTACT_OPEN and chase>=0.:
			for id in r.peers:
				var a=r.peers[id]
				if not in_party(a) or finished(a): continue
				var s=track.nearest(a.p).x
				if chase>=s-1.85 and hunter.distance_to(a.p+Vector3.UP*a.alt)<3.12:
					if r.level.use_fold_span and (FoldSpan.is_local(s) or FoldSpan.is_local(chase)):
						var space:PhysicsDirectSpaceState3D=r.level.get_world_3d().direct_space_state
						if FoldSpan.occludes_contact(space,hunter,a.p+Vector3.UP*a.alt): continue
					a.marked=true
					phase=LOST
					end_at=now
					r.outcome=r.LOST
					dirty=true
					break
	if dirty: r.sync_progress()

func task(now,guide=false):
	if phase==WAIT: return "靠近观察窗，按 E 复核样本 047。"
	if phase==WON: return "出口登记 23:58  /  经办人未到。"
	if phase==LOST: return "下一道门前，它追上了。"
	if age(now)<CONTACT_OPEN: return BREAK_WARN
	return "按住 Shift 冲刺。双标指路，黄线起跳，蓝管低身。" if guide else "疏散出口    /    不要停"

func instruction(d,return_case=false):
	for c_pos in CARTS:
		if d>=c_pos-13. and d<c_pos: return "踩到黄线时按空格，翻越障碍。"
	for p_pos in PIPES:
		if d>=p_pos-13. and d<p_pos+1.: return "按住 Shift 和 Ctrl，从爆管下方高速滑过。"
	if d>=172. and d<TREAD_OUT and released<0.: return "踩过左侧踏板，或到闸前按 E。"
	if d>=185. and d<LOCK and released<0.: return "一人按 E，全组通行。"
	if d>=245. and d<FAN: return "横风向左，贴右侧跑。" if lane(0)>0 else "横风向右，贴左侧跑。"
	for bi in BELTS.size():
		if d>=BELTS[bi]-14. and d<BELTS[bi]+7.: return "绿带加速，红带后退。"
	if return_case and d>=370. and d<=401.: return "空箱正在回送。护边一直可通行。"
	if not return_case and d>=370. and d<RACKS[1]:
		var side=lane(2) if d<RACKS[0] else -lane(2)
		return "移库，走右侧绿灯下方。" if side>0 else "移库，走左侧绿灯下方。"
	for bi in BLEEDS.size():
		var b_pos:float=BLEEDS[bi]
		if d>=b_pos-14. and d<b_pos+VENT_HALF:
			var s_dir:int=lane(2)*(1 if bi==0 else -1)
			return "高压排汽，走左侧或低身滑过。" if s_dir>0 else "高压排汽，走右侧或低身滑过。"
	if d>=478. and d<595.: return "配电暗道断电！按 F 开手电，紧盯地灯与电弧。"
	if d>=595. and d<682.: return "低顶压迫风道，连续跳滑不要停。"
	if d>=SEAL-14. and d<SEAL: return "按住 Shift 往前冲破封板。"
	return ""

func hud(u,g):
	var r=g.game
	var label_text=task(r.time_passed,g.guidance)
	if r.peers.has(r.me):
		var a=r.peers[r.me]
		if phase==FLEE and not in_party(a): label_text="封舱已启动    /    等待本轮结束"
		elif phase==FLEE and finished(a): label_text="已出门    /    等队友穿过雨棚"
		elif phase==FLEE and g.guidance:
			var distance:float=g.level.track.nearest(a.p).x
			var hint=instruction(distance,g.level.use_return_case)
			if g.level.use_inspection_deck and distance>201. and distance<222.:
				hint="检修板会脱落，右侧护栏旁可以通过。"
			if hint!="": label_text=hint
	u.text_on_screen(40,60,"07   /   样本离位",22,PAPER,0.,g.level.heavy)
	u.text_on_screen(43,111,label_text,22,MINT,0.,g.level.heavy)

func map(u,g):
	u.bar(-1800,-1200,5000,3400,Color(.013,.019,.012,.71))
	u.bar(200,130,1200,590,Color("e7dfc7"))
	u.letters(248,222,"07  /  样本复核站",38,u.INK,u.song)
	u.letters(248,316,"047  /  上次开舱记录  23:57",25,u.SEAL,u.book)
	u.letters(248,409,"观察窗破裂时，沿外送路线离开。",24,u.INK,u.song)
	u.letters(248,462,"黄线跳，蓝管低身，隔离闸由一人按 E 放行。",24,u.INK,u.song)
	u.letters(248,529,task(g.game.time_passed,g.guidance),21,u.SEAL,u.book)
	u.letters(248,649,"Tab 合上",19,u.INK,u.book)


