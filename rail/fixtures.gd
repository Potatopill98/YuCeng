extends "res://interior.gd"

var entrance
var gate_light
var points={}
var fixtures=[]
var receipt_mesh

func signboard(p,pos,w,cn,en,accent=MINT,yaw=0.0):
 var b=root3(p,pos,yaw)
 box(b,Vector3.ZERO,Vector3(w,.61,.115),DARK,4)
 box(b,Vector3(0,0,.062),Vector3(w-.07,.539,.012),BLACK,-1,false,.34)
 box(b,Vector3(-w*.5+.07,0,.072),Vector3(.045,.473,.018),accent,-1,false,1.1)
 label(b,Vector3(0,.075,.083),cn,.00355,WHITE,true)
 label(b,Vector3(0,-.153,.083),en,.00163,accent,true)
 return b

func hang(pos,w,cn,en,accent=MINT,yaw=0.0):
 var b=signboard(stage,pos,w,cn,en,accent,yaw)
 for side in [-1,1]:
  beam(b,Vector3(side*w*.36,.30,0),Vector3(side*w*.36,H-pos.y,0),.017,STEEL)
 return b

func fixture(x,z,power=1.0,c="dbfff1",yaw=0.,flick=false):
 var a=root3(stage,Vector3(x,3.26,z),yaw)
 for s in [-1,1]:
  beam(a,Vector3(s*.69,0,0),Vector3(s*.69,.39,0),.012,STEEL)
 box(a,Vector3.ZERO,Vector3(1.96,.11,.33),STEEL,4)
 box(a,Vector3(0,-.064,0),Vector3(1.84,.04,.296),DARK)
 var emitters=[]
 for j in [-1,1]:
  emitters.append(box(a,Vector3(0,-.105,j*.075),Vector3(1.78,.045,.056),c,-1,false,3.6 if power>0 else 0.0))
 if power<=0:return
 power*=.61
 var l=light(a,Vector3(0,-.31,0),c,power,6.55,true)
 fixtures.append([l,power,emitters,flick,randf()*8.0])
 return l

func wall(x,z,length,yaw):
 var p=root3(stage,Vector3(x,0,z),yaw)
 box(p,Vector3(0,H*.5,-.105),Vector3(length,H,.21),CREAM,2,true)
 box(p,Vector3(0,3.27,.025),Vector3(length,.76,.085),"838577")
 box(p,Vector3(0,2.88,.04),Vector3(length,.046,.12),DARK,4)
 box(p,Vector3(0,.068,.016),Vector3(length,.136,.045),"273837",4)
 box(p,Vector3(0,1.27,.016),Vector3(length,.022,.024),"a99e81",4)
 for h in [3.07,3.21]:
  beam(p,Vector3(-length*.5,h,.15),Vector3(length*.5,h,.15),.046,"534a3e")
 for i in int(length/2.4):
  box(p,Vector3(-length*.5+i*2.4+.5,3.14,.17),Vector3(.038,.29,.12),DARK,4)
 return p

func pillar(x,z,number):
 var a=root3(stage,Vector3(x,0,z))
 box(a,Vector3(0,1.8,0),Vector3(.84,3.6,.84),CREAM,2,true)
 box(a,Vector3(0,.095,0),Vector3(.94,.19,.94),"272f30",4)
 box(a,Vector3(0,3.28,0),Vector3(1.11,.72,1.11),"827e70")
 for s in [-1,1]:
  var b=root3(a,Vector3(0,0,0),0 if s==1 else PI)
  box(b,Vector3(0,2.21,.43),Vector3(.52,.72,.021),"1b3c3a",4)
  label(b,Vector3(0,2.28,.45),number,.005,"eee8ce",true,false)
  label(b,Vector3(0,2.01,.45),"换乘层",.00145,"ebe3c8",false,false)
  for j in [-1,1]:
   box(b,Vector3(j*.40,1.53,.426),Vector3(.043,2.81,.024),STEEL,4)

func track(x,z,lenz,rot=0.):
 var p=root3(stage,Vector3(x,0,z),rot)
 box(p,Vector3(0,.004,0),Vector3(.315,.008,lenz),"a27932")
 for j in [-1,0,1]:
  box(p,Vector3(.094*j,.01,0),Vector3(.041,.009,lenz),"c29746")
 for j in range(1,int(lenz/.32)):
  box(p,Vector3(0,.016,-lenz*.5+j*.32),Vector3(.32,.003,.007),"514b3e",-1)

func bench(pos,yaw):
 var a=root3(stage,pos,yaw)
 hit(a,Vector3(0,.47,0),Vector3(2.64,.94,.62))
 for x in [-.95,.95]:
  box(a,Vector3(x,.21,0),Vector3(.075,.42,.37),STEEL,4)
  box(a,Vector3(x,.036,0),Vector3(.2,.071,.53),DARK,4)
 for y in [.36,.78]:
  beam(a,Vector3(-1.28,y,-.25),Vector3(1.28,y,-.25),.037,STEEL)
 for j in range(-2,3):
  var b=root3(a,Vector3(j*.53,0,0))
  box(b,Vector3(0,.446,0),Vector3(.49,.048,.487),"a4a7a1",4)
  box(b,Vector3(0,.726,-.247),Vector3(.49,.49,.048),"949c97",4).rotation.x=-.16
  for k in range(5):
   box(b,Vector3(0,.61+k*.055,-.18-k*.009),Vector3(.31,.011,.009),"323a39",4)
 for x in [-1.31,1.31]:
  beam(a,Vector3(x,.38,.18),Vector3(x,.66,.18),.024,STEEL)
  beam(a,Vector3(x,.66,.18),Vector3(x,.66,-.22),.024,STEEL)

func poster(pos,yaw,idx):
 var root=root3(stage,pos,yaw)
 box(root,Vector3.ZERO,Vector3(1.02,1.38,.064),DARK,4)
 var c=["ad5536","286261","345069"][idx]
 box(root,Vector3(0,0,.04),Vector3(.97,1.33,.021),"dcd3b5")
 box(root,Vector3(0,.13,.056),Vector3(.884,.94,.01),c)
 label(root,Vector3(0,.414,.067),["末班车","安全出行","失物招领"][idx],.00224,"fff6cc",true,false)
 label(root,Vector3(0,-.441,.065),["23 : 57","留 意 脚 下","B 2   /   04"][idx],.0025,"212727",true,false)
 label(root,Vector3(0,-.562,.065),"岭 川 市 轨 道 交 通",.00105,"212727",false,false)
 for j in range(6):
  var w=.72-j*.094
  box(root,Vector3(0,-.26+j*.082,.067),Vector3(w,.029,.009),"ede6cc",-1)

func turnstiles():
 for i in [-3,-2,-1,1,2,3]:
  var x=sign(i)*(.95+(abs(i)-1)*1.62)
  var a=root3(stage,Vector3(x,0,10.4))
  box(a,Vector3(0,.49,0),Vector3(.42,.98,1.82),"aab3ad",4,true)
  box(a,Vector3(0,.118,0),Vector3(.46,.236,1.84),DARK,4)
  box(a,Vector3(0,1.016,0),Vector3(.45,.087,1.86),DARK,4)
  box(a,Vector3(0,.739,.923),Vector3(.312,.347,.034),BLACK,4)
  box(a,Vector3(0,.445,.923),Vector3(.224,.102,.035),DARK,4)
  label(a,Vector3(0,.743,.948),"↑" if abs(i)==1 else "×",.0043,MINT if abs(i)==1 else RED,true)
  box(a,Vector3(0,1.069,.54),Vector3(.32,.026,.47),"475458",4)
  box(a,Vector3(0,1.09,.54),Vector3(.27,.021,.031),MINT if abs(i)==1 else RED,-1,false,2.5)
  for j in range(5):box(a,Vector3(0,.23+j*.025,.919),Vector3(.25,.009,.023),DARK,4)
  if i==1:
   _make_printer(a)
   points.gate=Vector3(x,1.2,11.02)
   gate_light=light(a,Vector3(0,1.4,.79),AMBER,.47,2.5)
 for s in [-1,1]:
  for x in [1.76,3.38,5.95]:
   var w=1.21 if x<5 else 3.10
   for y in [.23,.67,.96]:beam(stage,Vector3(s*x-w/2,y,10.4),Vector3(s*x+w/2,y,10.4),.033,STEEL)
   hit(stage,Vector3(s*x,.54,10.4),Vector3(w,1.08,.19))
   if x>5:
    for j in range(8):
     beam(stage,Vector3(s*x-1.45+j*.4,.08,10.4),Vector3(s*x-1.45+j*.4,.97,10.4),.02,STEEL)
 entrance=root3(self,Vector3(0,0,10.4))
 box(entrance,Vector3(0,.727,0),Vector3(1.49,.294,.065),"a25035",4)
 box(entrance,Vector3(0,.75,.037),Vector3(1.29,.026,.02),"f1dec3",-1,false,.28)
 label(entrance,Vector3(0,.639,.044),"请 先 打 票    →",.00165)
 hit(entrance,Vector3(0,.5,0),Vector3(1.51,1.0,.1),false)
 hang(Vector3(0,2.59,11.18),3.38,"↑   换 乘 通 道      04","TRANSFER      /      LINE   04",AMBER)
 hang(Vector3(0,2.59,9.62),2.8,"紧 急 封 窗","EMERGENCY",RED,PI)
 for s in [-1,1]:
  for z in [12.2,13.65,15.1]:
   var x=2.85*s
   beam(stage,Vector3(x,0,z),Vector3(x,.93,z),.033,STEEL)
   beam(stage,Vector3(x,0,z),Vector3(x,.066,z),.164,DARK)
   if z<15:box(stage,Vector3(x,.85,z+.725),Vector3(.016,.074,1.45),"804133")
  hit(stage,Vector3(s*2.85,.48,13.65),Vector3(.16,.96,3.12))

# Both plies pass through the same slot. The machine catches on the first
# feed and fans the pair out together. Left/right is the return counter,
# NOT print order. Only the desk's authenticated stub establishes that.
const GATE_OPEN=1.73
const GATE_REST=2.08
var gate_cards=[]
var gate_serials=[]
var gate_cutter
var gate_pair=-1
var gate_beat=-1.
var cutter_hit=false

func _ticket_ink(tool,x,y,w,h,z,tint):
 tool.set_color(Color(tint))
 var lo=x-w*.5
 var hi=x+w*.5
 var low=y-h*.5
 var high=y+h*.5
 for v in [Vector3(lo,low,z),Vector3(lo,high,z),Vector3(hi,high,z),Vector3(lo,low,z),Vector3(hi,high,z),Vector3(hi,low,z)]:
  tool.add_vertex(v)

func _ticket_stock():
 # One shared, double-sided sheet with a tear line, print margin and
 # notches. Keep the print unlit so the torch can't bleach the numbers.
 var s=SurfaceTool.new()
 s.begin(Mesh.PRIMITIVE_TRIANGLES)
 var ink=StandardMaterial3D.new()
 ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 ink.cull_mode=BaseMaterial3D.CULL_DISABLED
 ink.vertex_color_use_as_albedo=true
 ink.vertex_color_is_srgb=true
 s.set_material(ink)
 _ticket_ink(s,0.,.1095,.197,.011,0.,"dfcba0")
 _ticket_ink(s,0.,.3185,.197,.003,0.,"dfcba0")
 _ticket_ink(s,0.,.216,.218,.202,0.,"ead8b0")
 _ticket_ink(s,0.,.052,.218,.104,0.,"c2ab81")
 _ticket_ink(s,0.,.302,.217,.019,.0007,"98402c")
 _ticket_ink(s,0.,.209,.191,.004,.0007,"683830")
 _ticket_ink(s,0.,.061,.188,.007,.0007,"87513b")
 for i in 9: _ticket_ink(s,(i-4)*.022,.11,.011,.004,.0007,"49382c")
 for i in 16: _ticket_ink(s,(i-7.5)*.011,.039,.004+.002*(i%3),.022,.0007,"49382c")
 return s.commit()

func _make_printer(booth):
 receipt_mesh=root3(booth,Vector3(0,1.098,.54))
 receipt_mesh.name="DoubleImpression"
 receipt_mesh.hide()
 gate_cutter=box(receipt_mesh,Vector3(0,.008,.023),Vector3(.296,.023,.022),"cba468",4)
 gate_cutter.cast_shadow=0
 gate_cutter.visibility_range_end=7.
 var paper=_ticket_stock()
 for i in 2:
  var leaf=root3(receipt_mesh,Vector3.ZERO)
  var stock=MeshInstance3D.new()
  stock.mesh=paper
  stock.cast_shadow=0
  stock.visibility_range_end=7.
  leaf.add_child(stock)
  var number=label(leaf,Vector3(0,.252,.002),"047",.00118,"22242b",true)
  var bill=label(leaf,Vector3(0,.164,.002),"",.00084,"6e201c",true)
  for item in [number,bill]: item.visibility_range_end=7.
  gate_cards.append(leaf)
  gate_serials.append(bill)

func show_tickets(b,age,soft):
 if b.phase!=b.CHECK:
  receipt_mesh.hide()
  gate_beat=-1.
  cutter_hit=false
  return
 var pair=b.serial[0]*1000+b.serial[1]
 if pair!=gate_pair:
  gate_pair=pair
  gate_beat=-1.
  cutter_hit=false
  for i in 2: gate_serials[i].text=b.MARKS[i]+" "+str(b.serial[i])
 if age>=GATE_REST and gate_beat>=GATE_REST: return
 receipt_mesh.visible=age>0.
 # Do not echo the cutter when joining an old round or rewinding a frame.
 if not cutter_hit and age>=1.08:
  cutter_hit=true
  if gate_beat>=0. and age<1.22:
   sound("punch",gate_light.global_position,-21. if soft else -15.).pitch_scale=1.32
 gate_beat=age
 # Hold on the single 047 before the feed backs up. On the second
 # stroke allow both numbers to stack, then spread towards the two lanes.
 var turn=smoothstep(1.31,GATE_OPEN,age)
 var brake=sin(19.*(age-GATE_OPEN))*pow(1.-smoothstep(GATE_OPEN,GATE_REST,age),2.) if age>GATE_OPEN and age<GATE_REST else 0.
 var strike=smoothstep(.16,.21,age)-smoothstep(.21,.31,age)+smoothstep(1.02,1.08,age)-smoothstep(1.08,1.19,age)
 gate_cutter.position.y=.008+.032*strike
 for i in 2:
  var side=2*i-1
  var sheet=gate_cards[i]
  var feed=smoothstep(.814,1.035,age)
  if not i:
   var first=smoothstep(.0,.199,age)-smoothstep(.72,.91,age)
   feed=.78*first+.699*smoothstep(.901,1.125,age)+.301*turn
  sheet.visible=feed>.025
  sheet.position=Vector3(side*turn*.035,-.325*(1.-feed),-.009*i)
  sheet.rotation=Vector3(-.22*turn,0.,-side*(.515*turn+(.012 if soft else .046)*brake))
  gate_serials[i].visible=turn>.58
