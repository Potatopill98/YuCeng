extends RefCounted

# The fold is the old slip, not a fourth collectible. The window apparition
# remains independent of the call: no hand touches this abandoned telephone.
const T = preload("res://garage/traffic.gd")
const SLIPS = preload("res://lore/slips.gd")
const PROP = preload("res://garage/booth_call.scn")
const SOCKET = Vector3(.247,.151,.125)
const HOOK = Vector3(.221,.287,.212)
var prop: Node3D
var hand: Node3D
var lead: Node3D
var page: Node3D
var reply: Node3D
var folded_at := -1.
var slipped_at := -1.
var last_time := -1.
var settled := false

func build(g):
	if prop: return
	prop=PROP.instantiate()
	g.add_child(prop)
	prop.position=Vector3(-9.927,1.738,-19.739)
	prop.rotation.y=-.14
	hand=prop.get_node("Receiver")
	lead=prop.get_node("Lead")
	page=prop.get_node("Message")
	reply=page.get_node("Reply")
	var slip=SLIPS.slip(1)
	var quote=slip[2].get_slice("　",0)
	ink(g,page,Vector3(0,-.057,.004),slip[1].get_slice("，",0),.00067,"743a24")
	ink(g,page,Vector3(-.083,-.143,.004),quote.get_slice("，",0)+"，",.00102,"231e19")
	ink(g,reply,Vector3(.002,-.049,.004),quote.get_slice("，",1),.00096,"231e19")
	ink(g,reply,Vector3(.215,-.143,.004),slip[2].get_slice("　",1),.00079,"563320")
	pose(0.,0.,true)

func ink(g,parent,at,text,px,col):
	var mark=g.label(parent,at,text,px,col,true)
	mark.visibility_range_end=8.5
	mark.rotation.z=.016

func update(g,r):
	var t=r.traffic
	var now:float=r.time_passed
	if now<last_time-.3 or t.phase==T.DRAIN or not t.checkpoint:
		if settled or folded_at>=0. or slipped_at>=0.:
			folded_at=-1.
			slipped_at=-1.
			settled=false
			pose(0.,0.,true)
	last_time=now
	if settled or t.phase==T.DRAIN or not t.checkpoint: return
	if t.phase==T.TOLL:
		if slipped_at>=0.: return
		# One local reveal per round, on the existing window-tap cue.
		if folded_at<0.:
			if not g.watcher.booth: return
			folded_at=g.watcher.booth_at
	else:
		# E starts the host's pursuit. Its clock already travels over LAN/WAN.
		# A first snapshot after the threat is gone sees the line at rest.
		if slipped_at<0.:
			if t.phase==T.CLEAR or (r.awake_at<0. and folded_at<0.):
				pose(2.,2.,true)
				settled=true
				return
			# Reliable LAN progress can lead the next position snapshot.
			slipped_at=r.awake_at if r.awake_at>=0. else now
			if folded_at<0.: folded_at=slipped_at-.7
	var opening=maxf(0.,now-folded_at)
	var drop=maxf(0.,now-slipped_at) if slipped_at>=0. else 0.
	if drop>=1.85:
		pose(2.,2.,true)
		settled=true
	elif slipped_at>=0. or opening<1.6:
		pose(opening,drop,g.lighting.reduced or g.lighting.cotton)
	elif page.rotation.x!=0.:
		pose(2.,0.,true)

func pose(opening:float, drop:float, soft:bool):
	var unfold=smoothstep(.12,.73,opening)
	var lower=smoothstep(.23,.93,opening)
	var flutter=sin((opening-.68)*12.)*(1.-smoothstep(.68,1.48,opening))*unfold
	var movement=.38 if soft else 1.
	page.rotation.x=-1.49*(1.-unfold)+.08*flutter*movement
	reply.rotation.x=2.98*(1.-lower)-.19*flutter*movement
	var knock=sin(19.*opening)*sin(PI*clampf(opening/.53,0.,1.))*(1.-smoothstep(0.,.16,drop))
	var fall=smoothstep(.035,.54,drop)
	var swing=sin(8.9*(drop-.54))*fall*(1.-smoothstep(.49,1.82,drop))*movement
	hand.position=HOOK+Vector3(.292*smoothstep(0.,.43,drop)+.015*swing,.02*knock*movement-.261*fall,.07*fall)
	hand.rotation=Vector3(-.22*fall,.09*swing,.055*knock*movement+1.53*fall+.35*swing)
	var span=hand.position-SOCKET
	lead.position=SOCKET
	lead.basis=Basis(Quaternion(Vector3.UP,span.normalized()))*Basis.from_scale(Vector3(1.,span.length(),1.))
