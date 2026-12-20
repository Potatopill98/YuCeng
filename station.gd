extends "res://rail/fixtures.gd"

var central
var exits=[]
var booth_light
var fuse_light
var drone
var panels=[]
var rooms=[
 Rect2(-7.5,10,15,10),Rect2(-7.5,0,15,10),
 Rect2(-17.5,5,10,5),Rect2(7.5,5,10,5),
 Rect2(-17.5,-5,5,10),Rect2(12.5,-5,5,10),
 Rect2(-17.5,-10,35,5),Rect2(-7.5,-15,15,5),Rect2(-2.5,-5,5,5)]
var qa=false

func shutter(x,z,yaw,w,h=2.64):
 var r=root3(self,Vector3(x,0,z),yaw)
 box(r,Vector3(0,h/2,0),Vector3(w,h,.12),"747e79",5)
 box(r,Vector3(0,.07,.02),Vector3(w,.14,.16),DARK,4)
 for j in range(-3,4):
  box(r,Vector3(j*.118,.86,.067),Vector3(.058,.245,.012),"bc883d" if j%2==0 else DARK).rotation.z=-.4
 var body=hit(r,Vector3(0,h*.5,0),Vector3(w,h,.17),false)
 var fixed=root3(stage,Vector3(x,0,z),yaw)
 box(fixed,Vector3(0,h+.1,0),Vector3(w+.27,.22,.35),DARK,4)
 for s in [-1,1]:
  box(fixed,Vector3(s*(w/2+.048),h/2,0),Vector3(.10,h,.25),STEEL,4)
 return [r,body]

func door_set(a,opened,instant=false):
 var y=2.56 if opened else 0.
 a[1].collision_layer=0 if opened else 1
 if instant:a[0].position.y=y
 else:
  create_tween().tween_property(a[0],"position:y",y,1.1).set_trans(Tween.TRANS_SINE)
  sound("motor",a[0].global_position+Vector3.UP,-7)

func machine(pos,yaw,title,en,col,id):
 var a=root3(stage,pos,yaw)
 box(a,Vector3(0,.987,0),Vector3(1.23,1.97,.72),"4b5756",4,true)
 box(a,Vector3(0,1.12,.37),Vector3(1.154,1.44,.044),"a9aca2",4)
 box(a,Vector3(0,1.79,.41),Vector3(1.175,.293,.08),DARK,4)
 label(a,Vector3(0,1.79,.456),title,.00263,col,true)
 box(a,Vector3(-.14,1.332,.416),Vector3(.697,.498,.064),BLACK,4)
 box(a,Vector3(-.14,1.332,.452),Vector3(.615,.415,.014),"183432",-1,false,.64)
 label(a,Vector3(-.14,1.373,.464),en,.00115,col,true)
 label(a,Vector3(-.14,1.229,.464),"LINGCHUAN METRO",.00073,CREAM)
 for i in range(3):
  for j in range(4):
   box(a,Vector3(.289+i*.067,1.41-j*.069,.425),Vector3(.053,.048,.05),DARK,4)
 for j in [0,1]:
  box(a,Vector3(-.13,.87-j*.24,.424),Vector3(.65,.13,.089),DARK,4)
  box(a,Vector3(-.13,.87-j*.24,.471),Vector3(.51,.039,.014),BLACK,-1)
 box(a,Vector3(-.13,.96,.446),Vector3(.55,.021,.016),col,-1,false,2.1)
 for j in range(9):
  box(a,Vector3(.36,.91-j*.035,.406),Vector3(.24,.014,.018),DARK,4)
 box(a,Vector3(0,.2,.38),Vector3(1.12,.32,.053),DARK,4)
 var marker=a.to_global(Vector3(-.12,1.29,.49))
 points[id]=marker
 var l=light(stage,marker+Vector3(0,.05,-.38 if yaw!=0 else .38),col,.28,2.45)
 panels.append([a,l])
 return a
func architecture():
 for r in rooms:
  var ctr=r.get_center()
  box(stage,Vector3(ctr.x,-.103,ctr.y),Vector3(r.size.x,.206,r.size.y),"898a80",1,true)
  box(stage,Vector3(ctr.x,H+.1,ctr.y),Vector3(r.size.x,.2,r.size.y),"72736d",3)
  for side in [-1,1]:
   for i in int(r.size.y/5):
    var z=r.position.y+2.5+i*5
    if not inside(ctr.x+side*(r.size.x*.5+.2),z):wall(ctr.x+side*r.size.x*.5,z,5,-side*PI/2)
   for i in int(r.size.x/5):
    var x=r.position.x+2.5+i*5
    if side==-1 and ctr.y==5 and abs(x)>4:continue
    if not inside(x,ctr.y+side*(r.size.y*.5+.2)):wall(x,ctr.y+side*r.size.y*.5,5,PI if side>0 else 0)
  for j in int(r.size.y/5):
   box(stage,Vector3(ctr.x,3.495,r.position.y+j*5+.3),Vector3(r.size.x,.31,.54),"73746b")
  for i in int(r.size.x/5):
   var x=r.position.x+5*i+.8
   for j in range(3):
    beam(stage,Vector3(x+j*.21,3.28,r.position.y),Vector3(x+j*.21,3.28,r.end.y),.083 if j==0 else .046,["624133","414745","616460"][j])
   for z in int(r.size.y/2.5):
    box(stage,Vector3(x+.19,3.19,r.position.y+z*2.5+.94),Vector3(.77,.048,.087),DARK,4)
    for s in [-1,1]:beam(stage,Vector3(x+.2+s*.326,3.19,r.position.y+z*2.5+.94),Vector3(x+.2+s*.326,H,r.position.y+z*2.5+.94),.014,STEEL)
 for s in [-1,1]:
  for z in [15.8,8.75,3.38]:pillar(4.65*s,z,"B2" if z>9 else "04")
  for z in [12.68,17.91]:bench(Vector3(s*6.93,0,z),-s*PI/2)
  for i in range(3):poster(Vector3(7.43*s,1.76,13.52+i*1.28),-s*PI/2,i)
  bench(Vector3(7.02*s,0,2.56),-s*PI/2)
  bench(Vector3(10.12*s,0,-9.51),0)
  poster(Vector3(10*s,1.86,-9.96),0,2)
  poster(Vector3(17.44*s,1.68,2),-s*PI/2,0)
  poster(Vector3(17.44*s,1.68,3.22),-s*PI/2,1)
  poster(Vector3(3*s,1.7,19.91),PI,1)
  var x=5*s
  exits.append(shutter(x,0,0,3.38))
  for j in [-1,1]:box(stage,Vector3(x+j*2.1,H/2,0),Vector3(.82,H,.29),CREAM,2,true)
  box(stage,Vector3(x,3.16,0),Vector3(3.5,1,.3),"74786e")
  box(stage,Vector3(x,-.1,-1.5),Vector3(3.9,.2,3.0),"787871",1,true)
  box(stage,Vector3(x,1.4,-2.8),Vector3(4,2.8,.23),WHITE,-1,true,4.)
  for j in [-1,1]:box(stage,Vector3(x+1.77*j,1.38,-1.5),Vector3(.14,2.8,3.0),"566760",2,true)
  signboard(stage,Vector3(x,2.92,.24),2.83,"出 口    "+("A   ○" if s<0 else "B   △"),"EXIT   /   STREET",MINT)
  track(x,3.94,7.76)
  track(15*s,1,17.0)
  for j in range(2):
   var pos=Vector3(10*s,1.97,5.12 if j==0 else 9.88)
   signboard(stage,pos,3.1,"退 票 处" if s==-1 else "配 电 间","REFUNDS   /   W" if s==-1 else "POWER   /   E",AMBER,PI*j)
  hang(Vector3(s*14.95,2.54,4.92),2.74,"↑  退票处" if s<0 else "↑  配电间","WEST   /   REFUND" if s<0 else "EAST   /   POWER",AMBER)
  hang(Vector3(9.21*s,2.58,-7.52),2.76,"复 核 窗 口   ↑","VALIDATION",MINT,s*PI/2)
  hang(Vector3(14.97*s,2.6,-4.7),2.42,"出 口  ↑" if s>0 else "退 票 处","CONCOURSE" if s>0 else "REFUNDS   /   W",MINT,PI)
  pillar(5*s,-10.45,"04")
  for zz in [-3.92,5.56]:
   var conduit=root3(stage,Vector3(17.32*s,0,zz),-s*PI/2)
   for j in range(3):beam(conduit,Vector3(.18*j,.0,0),Vector3(.18*j,3.6,0),.06,"764737")
 track(0,11.2,16.96)
 track(0,7.5,30.3,PI/2)
 track(0,-7.5,30.3,PI/2)
 track(0,-6,15)
 turnstiles()
 central=shutter(0,-1.42,0,5)
 door_set(central,true,true)
 signboard(stage,Vector3(15,2.6,-4.625),2.33,"↑   复核窗口","VALIDATION",AMBER)
 signboard(stage,Vector3(-15,2.6,-4.625),2.33,"↑   复核窗口","VALIDATION",AMBER)
 hang(Vector3(0,2.6,.58),3.49,"↑    复 核 窗 口","VALIDATION    /    B2",MINT)
 hang(Vector3(0,2.56,-4.88),3.23,"↑    出 口    A  /  B","EXIT   /   CONCOURSE",MINT,PI)
 hang(Vector3(0,2.57,6.02),4.61,"←  退 票       配 电  →","REFUND     /     POWER",AMBER)
 hang(Vector3(-8.2,2.56,-7.50),2.82,"退 票 处   ↑","REFUND",AMBER,PI/2)
 hang(Vector3(8.2,2.56,-7.50),2.82,"配 电 间   ↑","POWER",AMBER,-PI/2)
 # The three machines use independent paper paths.
 machine(Vector3(15,0,-4),0,"应急供电","POWER",AMBER,"power")
 machine(Vector3(-14.14,0,-2.86),PI,"退票   ○","A   /   CIRCLE",MINT,"A")
 machine(Vector3(-15.88,0,-2.86),PI,"退票   △","B   /   TRIANGLE",AMBER,"B")
 for x in [-4.65,4.65]:
  var f=root3(stage,Vector3(x,0,15.31))
  box(f,Vector3(0,.6,0),Vector3(.59,1.19,.21),"832e24",4,true)
  box(f,Vector3(0,.76,.119),Vector3(.51,.63,.031),"5d2722",4)
  label(f,Vector3(0,.86,.14),"消火栓",.00163,"f3d9bf",true,false)
  label(f,Vector3(0,.68,.14),"HYDRANT",.001,"f3d9bf",true,false)
  box(f,Vector3(.18,.51,.157),Vector3(.068,.147,.064),STEEL,4)
 for x in [-6.7,6.7]:
  box(stage,Vector3(x,1.25,-14.04),Vector3(1.51,2.5,1.8),"445351",5,true)
 var p=root3(stage,Vector3(0,0,-13.1))
 box(p,Vector3(0,.544,0),Vector3(5.25,1.09,1.16),CREAM,2,true)
 box(p,Vector3(0,1.1,0),Vector3(5.35,.085,1.42),DARK,4)
 box(p,Vector3(0,2.648,0),Vector3(5.3,.816,1.13),"404944",4)
 signboard(p,Vector3(0,2.64,.61),4.78,"04   人 工 复 核    04","MANUAL   VALIDATION     /    23:57",AMBER)
 for x in [-2.58,-1.2,1.2,2.58]:
  box(p,Vector3(x,1.67,.49),Vector3(.08,1.17,.08),STEEL,4)
 for i in range(-15,16):
  if abs(i)<=2:continue
  beam(p,Vector3(i*.165,1.12,.49),Vector3(i*.165,2.23,.49),.014,STEEL)
 hit(p,Vector3(0,1.66,.50),Vector3(5.2,1.2,.07))
 box(p,Vector3(0,1.38,.20),Vector3(.83,.49,.53),"43483d",4)
 box(p,Vector3(0,1.38,.47),Vector3(.50,.108,.06),BLACK)
 duplicate_mesh=box(p,Vector3(0,1.32,.592),Vector3(.289,.019,.27),"efe2c7",-1,false,.45)
 duplicate_mesh.rotation.x=.35
 label(p,Vector3(0,1.54,.49),"00 : 00",.00165,RED,true)
 points.desk=Vector3(0,1.4,-12.5)
 booth_light=light(p,Vector3(0,1.94,-.27),AMBER,1.72,4.81)
 # Floor litter and service notices.
 for i in range(90):
  var r=rooms.pick_random()
  var x=randf_range(r.position.x+.23,r.end.x-.23)
  var z=randf_range(r.position.y+.28,r.end.y-.28)
  if abs(x)<.45:continue
  var sheet=root3(stage,Vector3(x,.024+randf()*.003,z),randf()*PI)
  box(sheet,Vector3.ZERO,Vector3(.164,.003,.246),"b8b49a")
  for j in [0,1,2]:
   box(sheet,Vector3(0,.002,-.07+.024*j),Vector3(.123,.001,.005),"776952",-1)
 for j in range(4):
  var l=fixture(0,18-j*4.42,[1.45,1.97,.35,1.72][j],"dbfced" if j!=1 else "ffeac0",0,j==2)
 for s in [-1,1]:
  fixture(5.74*s,12.25,.85 if s<0 else .35,"bddfdf",PI/2,s>0)
  fixture(5.74*s,17.84,0. if s<0 else .78,"ffd396",PI/2)
  fixture(5*s,2.58,.64,"92e5d2")
  fixture(9.63*s,7.55,.82,"f6dfaf",PI/2)
  fixture(15*s,7.55,1.68,"bedade")
  fixture(15*s,1.85,.36,"dce5dd",0,true)
  fixture(15*s,-3.5,1.11,"ffe5be")
  fixture(14.71*s,-7.5,.52,"99cbc5",PI/2)
  fixture(8*s,-7.6,1.16,"a6cdcc",PI/2,true)
  fixture(s*4,-11.7,.38,"ffd295")
 fixture(0,-8,1.36,"fbd7a3",PI/2)
 fixture(0,-2.84,.62,"b3cdc1")
 fixture(0,1.7,.81,"bdffe4")
 for s in [-1,1]:light(stage,Vector3(s*.89,1.31,9.6),MINT,.31,2.05)
 light(stage,Vector3(0,2.34,11.68),"eed6a8",.64,3.63)
 light(stage,Vector3(0,2.06,-11.46),"ffb969",.78,3.35)
 light(stage,Vector3(0,2.16,15.58),"eee1be",.44,4.1)
 
func inside(x,z):
 for r in rooms:
  if r.has_point(Vector2(x,z)):return true
 return false

var player:CharacterBody3D
var cam:Camera3D
var flash:SpotLight3D
var pitch=-.035
var time=0.
var phase=0
var step_phase=0.0
var network=AStarGrid2D.new()
var inspector
var path=[]
var over=false
var failed=false
var paused=false
var intro=true
var ticket_open=false
var correct="A"
var elapsed=0.
var effort=1.
var pulse
var signsound
var drip=0.
var effects:ColorRect
var lag=0.
var show_timer=0.
var flash_timer=0.
var sound_on=true
var stress=0.
var next_hint=0.
var pitch_mult=.0021
var caught=0.
var direction=0.
var walk=0.
var always_guide=false
var quality=2
var actors=[]
var hero_radius=.335
var guide_key=""
var last_prompt=""
var last_time=0.
var snapshot=0

func init_environment():
 var world=WorldEnvironment.new()
 add_child(world)
 world.environment=env
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("152120")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("9aafba")
 env.ambient_light_energy=.112
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.tonemap_exposure=.98
 env.tonemap_white=4.5
 env.glow_enabled=true
 env.glow_intensity=.41
 env.glow_bloom=.062
 env.glow_hdr_threshold=.89
 env.glow_blend_mode=Environment.GLOW_BLEND_MODE_ADDITIVE
 env.fog_enabled=true
 env.fog_light_color=Color("8da39b")
 env.fog_light_energy=.30
 env.fog_density=.021
 env.fog_sky_affect=0.
 env.ssao_enabled=true
 env.ssao_radius=1.02
 env.ssao_intensity=3.25
 env.ssao_power=1.55
 env.ssao_light_affect=.83
 env.ssr_enabled=true
 env.ssr_max_steps=64
 env.ssr_fade_in=.13
 env.ssr_fade_out=1.9
 env.ssr_depth_tolerance=.29
 env.adjustment_enabled=true
 env.adjustment_contrast=1.08
 env.adjustment_saturation=.85
 var raw=FileAccess.get_file_as_bytes("res://station.bin")
 var img=Image.create_from_data(1024,1024,false,Image.FORMAT_RGBA8,raw)
 img.generate_mipmaps()
 grain=ImageTexture.create_from_image(img)
 font.font_names=["Microsoft YaHei","Noto Sans CJK SC","SimHei"]
 heavy.font_names=font.font_names
 heavy.font_weight=700
 stage=root3(self,Vector3.ZERO)
 stage.name="Lingchuan_B2"
 
func make_player():
 player=CharacterBody3D.new()
 add_child(player)
 var collider=CollisionShape3D.new()
 var capsule=CapsuleShape3D.new()
 capsule.radius=hero_radius
 capsule.height=1.79
 collider.shape=capsule
 collider.position.y=.9
 player.add_child(collider)
 player.position=Vector3(0,.015,18.72)
 player.floor_snap_length=.3
 cam=Camera3D.new()
 player.add_child(cam)
 cam.current=true
 cam.position.y=1.61
 cam.fov=72.
 cam.near=.046
 cam.far=80
 cam.rotation.x=pitch
 flash=SpotLight3D.new()
 cam.add_child(flash)
 flash.position=Vector3(.123,-.125,-.137)
 flash.spot_angle=33
 flash.spot_angle_attenuation=1.74
 flash.spot_range=17.
 flash.spot_attenuation=1.2
 flash.light_energy=4.5
 flash.shadow_enabled=true
 flash.shadow_bias=.036
 flash.light_color=Color("fff6db")
 flash.visible=false

func _ready():
 qa=OS.get_cmdline_user_args().has("--survey") or OS.get_cmdline_user_args().has("--verify")
 seed(300152)
 init_environment()
 make_player()
 architecture()
 batch_static()
 start_play()

func capture():
 snapshot+=1
 var path_name=ProjectSettings.globalize_path("res://../view"+str(snapshot)+".jpg")
 get_viewport().get_texture().get_image().save_jpg(path_name,.92)
 print("FRAME ",snapshot," ",Engine.get_frames_per_second())
var joints=[]
var torso
var neck
var ribbons=[]
var eye_glow
var duplicate_mesh
var hud
var message=""
var pad_open=false
var digits=""
var bad_code=0
var alert=0.
var lockout=0.
var mark_time=0.
var move_time=0.
var power_blink
var shift_light
var hunter_time=0.
var last_stamp=0.
var limp=0.
var blackout=0.
var glimpsed=false
var losing=false
var checkpoint=false
var chased=0.
var fading=false
var num=0
var sidepaths=[]
var walk_distance=0.
var tease=false
var grid_free=[]
var cut_at=0.
var fade_shutter=0.

func build_enemy():
 inspector=root3(self,Vector3(7,0,-7.5))
 var coat="172426"
 var brass="ad8543"
 var skin="948673"
 torso=root3(inspector,Vector3(0,1.08,0))
 uniform(torso,Vector3(0,.53,0),.302,.192,.73,coat).scale.z=.64
 uniform(torso,Vector3(0,.054,0),.201,.317,.39,coat).scale.z=.72
 uniform(torso,Vector3(0,.23,0),.217,.218,.067,BLACK).scale.z=.75
 box(torso,Vector3(0,.232,.162),Vector3(.082,.047,.014),brass,4)
 oval(torso,Vector3(0,.885,0),Vector3(.70,.24,.37),coat)
 beam(torso,Vector3(0,.83,0),Vector3(0,1.133,.15),.091,skin,0)
 neck=root3(torso,Vector3(0,1.138,.141))
 oval(neck,Vector3(0,.01,.013),Vector3(.329,.432,.32),"bdb399")
 oval(neck,Vector3(0,.012,.082),Vector3(.302,.264,.236),BLACK)
 oval(neck,Vector3(0,-.097,.177),Vector3(.226,.146,.105),"a89e82")
 for i in range(-5,6):
  var tab=box(neck,Vector3(i*.021,-.148,.227-abs(i)*.003),Vector3(.019,randf_range(.089,.183),.006),"c3b593")
  ribbons.append(tab)
 uniform(neck,Vector3(0,.191,0),.228,.173,.135,DARK).scale.z=1.05
 uniform(neck,Vector3(0,.118,0),.18,.186,.022,brass)
 oval(neck,Vector3(0,.092,.139),Vector3(.385,.037,.315),BLACK,4)
 box(neck,Vector3(0,.177,.207),Vector3(.06,.043,.018),brass,4)
 for j in range(4):oval(torso,Vector3(0,.33+j*.14,.143+.014*j),Vector3(.037,.037,.03),brass,4)
 for s in [-1,1]:
  box(torso,Vector3(s*.095,.792,.156),Vector3(.074,.38,.033),"304341").rotation.z=-s*.45
  box(neck,Vector3(s*.057,.04,.199),Vector3(.021,.007,.015),"ffb165",-1,false,1.65)
  var arm=root3(torso,Vector3(s*.313,.853,0))
  uniform(arm,Vector3(0,-.284,0),.107,.072,.585,coat)
  var elbow=root3(arm,Vector3(0,-.562,0))
  uniform(elbow,Vector3(0,-.246,0),.078,.063,.52,coat)
  uniform(elbow,Vector3(0,-.46,0),.067,.067,.033,brass)
  oval(elbow,Vector3(0,-.57,.0),Vector3(.118,.209,.128),skin)
  for j in range(4):
   beam(elbow,Vector3((j-1.5)*.024,-.605,0),Vector3((j-1.5)*.04,-.825+abs(j-1.5)*.027,.056),.012,skin,0)
  var hip=root3(inspector,Vector3(s*.128,1.09,0))
  uniform(hip,Vector3(0,-.256,0),.126,.088,.552,coat)
  var knee=root3(hip,Vector3(0,-.52,0))
  uniform(knee,Vector3(0,-.232,0),.09,.064,.472,coat)
  oval(knee,Vector3(0,-.479,.066),Vector3(.174,.158,.335),BLACK,4)
  joints.append([s,arm,elbow,hip,knee])
 for j in range(6):
  var strip=box(torso,Vector3(.15+randf_range(-.05,.05),.613,.202+.003*j),Vector3(.075,.204+.04*j,.004),"b5aa89")
  strip.rotation.z=randf_range(-.25,.25)
  ribbons.append(strip)
 eye_glow=light(neck,Vector3(0,-.19,.37),"ff6243",.32,1.55)
 inspector.visible=false

func build_grid():
 network.region=Rect2i(-38,-32,77,76)
 network.cell_size=Vector2(.5,.5)
 network.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
 network.update()
 for i in range(-38,39):
  for j in range(-32,44):
   var p=Vector2(.5*i,.5*j)
   var ok=inside(p.x,p.y)
   if ok:
    for b in blocks:
     if b.grow(.358).has_point(p):
      ok=false
      break
   if not ok:network.set_point_solid(Vector2i(i,j))
   else:grid_free.append(Vector2i(i,j))

func nearest(v):
 var p=Vector2(v.x*2.,v.z*2.)
 var best=INF
 var result=Vector2i.ZERO
 for cell in grid_free:
  var d=Vector2(cell).distance_squared_to(p)
  if d<best:
   best=d
   result=cell
 return result

func route(a,b):
 return network.get_id_path(nearest(a),nearest(b))

func distance_to_enemy():
 return inspector.position.distance_to(player.position)

func pursue(dt):
 chased+=dt
 hunter_time-=dt
 var dist=distance_to_enemy()
 if hunter_time<=0:
  hunter_time=.265
  path=route(inspector.position,player.position)
  if path.size()>1:path.remove_at(0)
 var speed=(2.16+min(.84,chased*.038))* (1.44 if alert>0 else 1.)
 if chased<1.75:speed=0.
 var target=player.position
 if path.size():
  var pt=path[0]
  target=Vector3(pt.x*.5,0,pt.y*.5)
 var delta=(target-inspector.position)
 delta.y=0
 if delta.length()<=.12 and path.size():path.remove_at(0)
 elif delta.length()>.02:
  inspector.position=inspector.position.move_toward(Vector3(target.x,0,target.z),dt*speed)
  inspector.rotation.y=lerp_angle(inspector.rotation.y,atan2(delta.x,delta.z),dt*9.)
 limp+=dt*speed*3.23
 torso.position.y=1.08+.038*cos(2*limp)
 torso.rotation.z=.058*sin(limp)
 torso.rotation.x=.17+.05*sin(limp*.38)
 neck.rotation.z=.16+sin(time*.67)*.18
 neck.rotation.x=.08+.063*cos(limp)
 for limb in joints:
  var side=limb[0]
  limb[1].rotation.x=.46*side*sin(limp)-.25
  limb[1].rotation.z=.137*side
  limb[2].rotation.x=-.32-.175*side*cos(limp)
  limb[3].rotation.x=-.45*side*sin(limp)-.12
  limb[4].rotation.x=.15+.55*max(0.,side*cos(limp))
 for j in ribbons.size():ribbons[j].rotation.x=-.13-.24*sin(limp*2.3+j)
 if limp>=last_stamp:
  last_stamp=limp+PI
  var a=sound("punch",inspector.position+Vector3.UP,-6.)
  a.pitch_scale=.64
 stress=clampf(1.04-dist/18.,0.,1.)
 if dist<1.46 and not stream_blocked(inspector.position+Vector3.UP,cam.global_position):
  lose()

func stream_blocked(a,b):
 var query=PhysicsRayQueryParameters3D.create(a,b,1,[player.get_rid()])
 return not get_world_3d().direct_space_state.intersect_ray(query).is_empty()

var keeps={}
var found={}
var memo=""
var history=[
 ["乘务日记    04 / 12","我们总在 23:57 清点人数。","下班时有 46 个人，打卡机却每天都多印一张。","从昨天起，最后一张票上有了我的照片。"],
 ["维修存根    04 / 13","断电以后还有一盏灯亮着。在复核窗口里面。","我把窗口封了，沿着两边的通道走了一圈。","再回来时，里面的人从玻璃上呵了一口气。"],
 ["失物登记    04 / 14","遗失物品    一顶制服帽，内侧手写着 047。","认领人描述    和镜子里的我完全一样。","如果他来找你，只把后打印的票退给他。"]
]

func memories():
 for j in range(3):
  var id="memo"+str(j)
  var a=root3(self,[Vector3(-6.94,.504,12.64),Vector3(10.21,.504,-9.53),Vector3(-10.13,.504,-9.53)][j],[-1.42,.18,-.19][j])
  box(a,Vector3.ZERO,Vector3(.32,.05,.417),"653b23")
  box(a,Vector3(0,.029,0),Vector3(.28,.012,.364),"f9d496",-1,false,.4)
  for k in range(6):box(a,Vector3(0,.038,-.086+.029*k),Vector3(.189,.005,.006),DARK)
  box(a,Vector3(.09,.043,.116),Vector3(.052,.012,.052),"983122")
  light(a,Vector3(0,.24,0),AMBER,.20,1.64)
  points[id]=a.position+Vector3(0,.12,.03)
  keeps[id]=a

func open_note(id):
 memo=id
 found[id]=true
 keeps[id].visible=false
 points.erase(id)
 sound("print",null,-17.).pitch_scale=1.61
func start_play():
 build_enemy()
 memories()
 build_grid()
 var canvas=CanvasLayer.new()
 add_child(canvas)
 effects=ColorRect.new()
 canvas.add_child(effects)
 effects.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 effects.mouse_filter=Control.MOUSE_FILTER_IGNORE
 effects.material=ShaderMaterial.new()
 effects.material.shader=preload("res://lens.gdshader")
 hud=preload("res://hud.gd").new()
 hud.g=self
 canvas.add_child(hud)
 hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 drone=sound("air",null,-13.,true)
 pulse=sound("pulse",null,-60.,true)
 randomize()
 correct=["A","B"].pick_random()
 duplicate_mesh.visible=false
 booth_light.light_energy=.14
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 if OS.get_cmdline_user_args().has("--survey"):survey()
 if OS.get_cmdline_user_args().has("--verify"):verify()

func task():
 match phase:
  0:return "取走闸机上的回执"
  1:return "到东侧配电间恢复供电"
  2:return "去 04 号复核窗口"
  3:return "去西侧退掉重复票"
  _:return "从 "+correct+" 口离开车站"

func advice():
 match phase:
  0:return "沿黄线走近中间闸机，面对发亮的票按 E。"
  1:return "过闸后向右，到底左转。用回执上的末班时间恢复供电。"
  2:return "沿配电机侧边继续走，路口左转，找暖黄色的人工窗口。"
  3:return "走西侧通道，转向出口方向，看准回执上的形状选择退票机。"
  _:return "沿西侧通道往南走到底，再回到换乘大厅，寻找亮着的 "+correct+" 口。"

func say(s,seconds=4.1):
 message=s
 show_timer=seconds

func begin():
 intro=false
 hud.queue_redraw()
 if not qa:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
 say("站内广播    末班车已驶离，请尽快出站。")
 sound("chime",null,-14)

func pause_toggle():
 paused=not paused
 ticket_open=false
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED

func set_quality():
 env.ssr_enabled=quality==2
 env.ssao_enabled=quality>0
 for l in shadow_lamps:l.shadow_enabled=quality>0
 get_viewport().scaling_3d_scale=[.75,.89,1.][quality]
 
func _input(ev):
 if qa:return
 if ev is InputEventMouseMotion and not (intro or over or failed or paused or pad_open or memo!=""):
  player.rotation.y-=ev.relative.x*pitch_mult
  pitch=clamp(pitch-ev.relative.y*pitch_mult,-1.42,1.42)
 if ev is InputEventMouseButton and ev.pressed and ev.button_index==MOUSE_BUTTON_LEFT:
  if intro:begin()
  elif not (paused or failed or over):Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
 if not ev is InputEventKey or not ev.pressed or ev.echo:return
 var k=ev.keycode
 if k==KEY_F11:
  var w=get_window()
  w.mode=Window.MODE_FULLSCREEN if w.mode==Window.MODE_WINDOWED else Window.MODE_WINDOWED
 if k==KEY_G:
  quality=(quality+1)%3
  set_quality()
 if k==KEY_M:
  sound_on=not sound_on
  AudioServer.set_bus_mute(0,not sound_on)
 if k in [KEY_MINUS,KEY_EQUAL,KEY_KP_ADD,KEY_KP_SUBTRACT]:
  pitch_mult=clampf(pitch_mult+(.0002 if k in [KEY_EQUAL,KEY_KP_ADD] else -.0002),.0005,.005)
 var enter=k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
 if k==KEY_ESCAPE and (intro or failed or over) or k==KEY_Q and paused:
  Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
  get_tree().change_scene_to_file("res://office.tscn")
  return
 if k==KEY_Q and (intro or failed or over):get_tree().quit()
 if over or failed:
  if enter:
   if failed:retry()
   else:get_tree().reload_current_scene()
  return
 if intro:
  if enter:begin()
  return
 if memo!="":
  if k in [KEY_ESCAPE, KEY_E, KEY_TAB,KEY_ENTER,KEY_SPACE]:memo=""
  return
 if pad_open:
  if k==KEY_ESCAPE or k==KEY_TAB:
   pad_open=false
   ticket_open=k==KEY_TAB
  elif k==KEY_BACKSPACE:digits=digits.left(-1)
  elif k>=KEY_0 and k<=KEY_9:digit(str(k-KEY_0))
  elif k>=KEY_KP_0 and k<=KEY_KP_9:digit(str(k-KEY_KP_0))
  return
 if k==KEY_ESCAPE:
  if ticket_open:ticket_open=false
  else:pause_toggle()
  return
 if paused:
  if k==KEY_R:get_tree().reload_current_scene()
  return
 if k==KEY_TAB and phase>0:ticket_open=not ticket_open
 if k==KEY_F:
  flash.visible=not flash.visible
  sound("punch",null,-25.).pitch_scale=1.9
 if k==KEY_H:always_guide=not always_guide
 if k==KEY_E:
  if ticket_open:ticket_open=false
  else:use_nearby()

func _notification(what):
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and not (qa or paused or failed or over or intro):
  pad_open=false
  pause_toggle()

func digit(d):
 digits+=d
 if digits.length()<4:return
 if digits=="2357":
  phase=2
  pad_open=false
  blackout=.38
  sound("motor",points.power,-4)
  sound("chime",null,-14.)
  booth_light.light_energy=1.42
  duplicate_mesh.visible=true
  say("供电恢复。请 047 号旅客到 04 号窗口复核。",5.)
 else:
  bad_code+=1
  sound("punch",null,-12.)
 digits=""

func focus():
 var best=2.34
 var key=""
 for id in points:
  var p=points[id]
  var delta=p-cam.global_position
  var dist=delta.length()
  if dist>=best:continue
  if id.begins_with("memo"):
   if phase==3:continue
  elif id in ["A","B"]:
   if delta.z<.05:continue
  elif delta.z>=-.05:continue
  if -cam.global_transform.basis.z.dot(delta.normalized())<.43:continue
  if id=="gate" and phase>0:continue
  best=dist
  key=id
 return key

func prompt(id):
 if id.begins_with("memo"):return "[ E ]   查看遗失的记录"
 match id:
  "gate":return "[ E ]   取走回执"
  "power":return "[ E ]   应急供电" if phase<2 else "已供电"
  "desk":return "[ E ]   领取复核票" if phase==2 else ("复核完成" if phase>2 else "窗口停用")
  "A","B":return "[ E ]   退票   "+("A   ○" if id=="A" else "B   △")
 return ""

func use_nearby():
 var id=focus()
 if id.begins_with("memo"):
  open_note(id)
 elif id=="gate" and phase==0:
  phase=1
  receipt_mesh.visible=false
  gate_light.light_energy=.072
  entrance.visible=false
  for b in entrance.get_children():
   if b is StaticBody3D:b.collision_layer=0
  sound("print",points.gate,-7.)
  say("047 号回执　 /　 23:57　 /　 按 Tab 查看票面。",5.)
 elif id=="power" and phase==1:
  pad_open=true
  digits=""
  bad_code=0
 elif id=="desk" and phase==2:
  sound("print",points.desk,-5.)
  door_set(central,false)
  for i in range(-5,6):
   for j in [-4,-3,-2]:
    network.set_point_solid(Vector2i(i,j),true)
    grid_free.erase(Vector2i(i,j))
  duplicate_mesh.visible=false
  hunt()
 elif id in ["A","B"]:
  if phase==3:
   if id==correct:
    phase=4
    inspector.visible=false
    sound("chime",null,-10.)
    sound("print",points[id],-9.)
    door_set(exits[0 if id=="A" else 1],true)
    say("重复票已注销。"+correct+" 号出口已开启。",4.5)
    blackout=.24
    stress=0.
   else:
    sound("punch",points[id],-3.)
    alert=3.
    say("缺口不符。换另一台！",1.9)
  elif phase==4:say("退票完成。",1.5)
  else:say("尚无重复票。",1.8)
 elif id=="desk" and phase<2:say("复核窗口未通电，请前往东侧配电间。")
 elif id=="":say("走近票口或机器，面向它按 E。",1.35)

func hunt():
 phase=3
 blackout=.64
 inspector.position=Vector3(5.74,0,-7.46)
 inspector.rotation.y=-PI*.5
 inspector.visible=true
 alert=0.
 chased=0.
 last_stamp=0.
 hunter_time=0.
 limp=0.
 effort=1.
 ticket_open=false
 path.clear()
 sound("chime",null,-9.)
 say("两张 047。复核员来了。去西侧，按票面缺口退票！",5.25)

func lose():
 failed=true
 caught+=1
 ticket_open=false
 sound("lost",null,-5.)
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func retry():
 failed=false
 player.position=Vector3(0,.01,-10.94)
 player.rotation.y=PI/2
 player.velocity=Vector3.ZERO
 pitch=-.05
 if not qa:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
 hunt()

func win():
 over=true
 ticket_open=false
 sound("chime",null,-7.)
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func _physics_process(dt):
 if qa or intro or paused or failed or over or pad_open or memo!="":return
 var axis=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
 var sprint=Input.is_key_pressed(KEY_SHIFT) and axis.length()>.1 and effort>.02 and lockout<=0 and not ticket_open
 if sprint:
  effort=maxf(0.,effort-dt*.192)
  if effort<=.02:lockout=1.7
 else:effort=minf(1.,effort+dt*.141)
 lockout-=dt
 var speed=4.92 if sprint else (1.32 if ticket_open else 2.71)
 var desired=player.basis*(Vector3(axis.x,0,axis.y).normalized()*speed)
 player.velocity.x=move_toward(player.velocity.x,desired.x,dt*19)
 player.velocity.z=move_toward(player.velocity.z,desired.z,dt*19)
 player.velocity.y=-1.4 if player.is_on_floor() else max(-8.,player.velocity.y-dt*22.)
 player.move_and_slide()
 var v=Vector2(player.velocity.x,player.velocity.z).length()
 walk+=dt*v*3.82
 walk_distance+=dt*v
 if walk_distance>(1.46 if sprint else 1.23):
  walk_distance=0
  sound("step"+str(randi_range(0,3)),null,-11 if sprint else -17).pitch_scale=randf_range(.93,1.07)
 cam.position.y=1.61+sin(walk)*.005*v+.004*cos(time*2.3)
 cam.rotation.x=pitch
 cam.rotation.z=.0015*v*cos(walk*.5)
 cam.fov=lerpf(cam.fov,76. if sprint else 72.,dt*6.)
 if phase==3:pursue(dt)
 if phase==4 and player.position.z<.08 and abs(player.position.x-(-5 if correct=="A" else 5))<1.63:win()
 if phase==1 and player.position.z<8.7 and not checkpoint:
  checkpoint=true
  blackout=.24
  sound("punch",Vector3(0,1.4,10.55),-6)
  say("供电中断。往右走，寻找东侧配电间。",4.2)
 if phase==2 and not glimpsed and player.position.z<-5.2 and player.position.x>7:
  glimpsed=true
  inspector.visible=true
  inspector.position=Vector3(.72,0,-7.8)
  inspector.rotation.y=PI/2
  sound("punch",inspector.position+Vector3.UP,-4.)
  cut_at=time+1.68
 if cut_at>0 and time>=cut_at:
  if phase==2:
   blackout=.18
   inspector.visible=false
  cut_at=0

func _process(dt):
 hud.queue_redraw()
 if paused or failed or over or memo!="":
  pulse.volume_db=-60.
  return
 time+=dt
 if not intro and not pad_open:elapsed+=dt
 show_timer-=dt
 alert-=dt
 blackout=maxf(0.,blackout-dt)
 effects.material.set_shader_parameter("danger",stress)
 effects.material.set_shader_parameter("fade",clampf(blackout*4.,0.,.99))
 last_prompt=prompt(focus())
 if not intro and not pad_open:
  drip-=dt
  if drip<=0:
   drip=randf_range(4.,9.)
   sound("drip",player.position+Vector3(randf_range(-5.,5.),1.,2.),-25.)
 if phase==3 and stress>.12:pulse.volume_db=-27.+stress*17.
 else:pulse.volume_db=-60.
 for entry in fixtures:
  var l=entry[0]
  var factor=1.
  if phase==1:factor=.42 if l.global_position.x<12 else .78
  if phase==3:factor=.29+.13*sin(4*time+entry[4])
  if entry[3] and fmod(time+entry[4],5.71)<.22:factor*=.11
  l.light_energy=entry[1]*factor
  for tube in entry[2]:tube.visible=factor>.09
func survey():
 await get_tree().create_timer(1.2).timeout
 capture()
 begin()
 await get_tree().create_timer(.48).timeout
 capture()
 player.position=Vector3(.16,.012,12.86)
 await get_tree().create_timer(.49).timeout
 capture()
 use_nearby()
 player.position=Vector3(15,.01,-1.79)
 await get_tree().create_timer(.36).timeout
 use_nearby()
 await get_tree().create_timer(.36).timeout
 capture()
 for d in "2357":digit(d)
 player.position=Vector3(.51,.01,-8.41)
 await get_tree().create_timer(.73).timeout
 capture()
 player.position=Vector3(.05,.01,-10.51)
 use_nearby()
 player.rotation.y=-PI/2
 inspector.position=Vector3(4.29,0,-9.72)
 flash.visible=true
 for j in 68:
  pursue(.016)
  await get_tree().process_frame
 await get_tree().create_timer(.67).timeout
 capture()
 player.position=Vector3(-15,.01,-5.84)
 player.rotation.y=PI
 flash.visible=false
 await get_tree().create_timer(.45).timeout
 capture()
 print("Survey completed ",phase)
 get_tree().quit()

var errors=0
func check(ok,reason):
 if not ok:
  errors+=1
  print("FAIL: ",reason)
 else:print("OK: ",reason)

func walk_test(v):
 var steps=route(player.position,v)
 if steps.is_empty():
  check(false,"unreachable "+str(v))
  return
 for cell in steps:
  var next=Vector3(cell.x*.5,.013,cell.y*.5)
  var contact=player.move_and_collide(next-player.position)
  if contact and player.position.distance_to(next)>.065:
   check(false,str("collision ",player.position," to ",next))
   return
 check(player.position.distance_to(v)<.54,"walk to "+str(v))

func verify():
 await get_tree().physics_frame
 await get_tree().physics_frame
 begin()
 player.rotation.y=0
 if OS.get_cmdline_user_args().has("--left"):
  walk_test(Vector3(-5.5,0,12.5))
  player.rotation.y=PI*.5
  use_nearby()
  check(memo=="memo0","first note")
  memo=""
  player.rotation.y=0.
 walk_test(Vector3(.5,0,12.5))
 check(focus()=="gate","pickup range")
 use_nearby()
 check(phase==1,"gate released")
 await get_tree().physics_frame
 walk_test(Vector3(0,0,7.5))
 walk_test(Vector3(15,0,7.5))
 walk_test(Vector3(15,0,-2))
 use_nearby()
 check(pad_open,"open panel")
 for d in "0012":digit(d)
 check(bad_code==1 and phase==1,"reject wrong time")
 for d in "2357":digit(d)
 check(not pad_open and phase==2,"power restored")
 walk_test(Vector3(15,0,-7.5))
 if OS.get_cmdline_user_args().has("--left"):
  for x in [10.,-10.]:
   walk_test(Vector3(x,0,-8.))
   use_nearby()
   check(memo!="","note "+str(x))
   memo=""
  check(found.size()==3,"hidden ending")
 walk_test(Vector3(0,0,-7.5))
 walk_test(Vector3(0,0,-11))
 use_nearby()
 check(phase==3 and inspector.visible,"chase")
 await get_tree().physics_frame
 var alt=route(player.position,Vector3(0,0,7))
 check(alt.size()>65,"shutter reroute")
 for i in 720:
  pursue(.01667)
  if failed:break
 check(failed and caught==1,"capture")
 retry()
 check(not failed and phase==3,"retry")
 correct="A" if OS.get_cmdline_user_args().has("--left") else "B"
 player.rotation.y=0.
 walk_test(Vector3(-15,0,-7.5))
 var s=-1 if correct=="A" else 1
 player.rotation.y=PI
 var tx=-14 if s==-1 else -16
 walk_test(Vector3(-30-tx,0,-5.))
 use_nearby()
 check(phase==3 and alert>0,"wrong ticket")
 walk_test(Vector3(tx,0,-5.))
 use_nearby()
 check(phase==4,"valid refund "+correct)
 await get_tree().physics_frame
 walk_test(Vector3(-15,0,7.5))
 walk_test(Vector3(s*5,0,7.5))
 walk_test(Vector3(s*5,0,1.))
 var contact=player.move_and_collide(Vector3(0,0,-1.8))
 check(contact==null and player.position.z<.08,"exit threshold "+correct)
 win()
 check(over,"finish")
 print("TESTS FAILED ",errors)
 for a in get_children():
  if a is AudioStreamPlayer or a is AudioStreamPlayer3D:a.stop()
 await get_tree().create_timer(.25).timeout
 get_tree().quit(errors)
