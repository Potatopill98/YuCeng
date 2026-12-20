extends Node3D

const SURFACE=preload("res://surfaces.gdshader")
const CREAM="d4cfc0"
const DARK="1d2528"
const STEEL="78827f"
const MINT="83ffcd"
const AMBER="ffb551"
const RED="ff4437"
const WHITE="effff6"
const BLACK="0c1214"
const H=3.65
var font=SystemFont.new()
var heavy=SystemFont.new()
var mats={}
var grain:ImageTexture
var stage:Node3D
var blocks=[]
var lamps=[]
var shadow_lamps=[]
var env=Environment.new()
var cubes={}
var tubes={}
var base_box=BoxMesh.new()
func root3(p,pos,yaw=0.0):
 var a=Node3D.new()
 p.add_child(a)
 a.position=pos
 a.rotation.y=yaw
 return a

func material(hex,k=0,glow=0.0):
 var key=str(hex,"_",k,"_",glow)
 if mats.has(key): return mats[key]
 var c=Color(hex)
 if glow>0 or k<0:
  var a=StandardMaterial3D.new()
  a.albedo_color=c
  a.roughness=.54
  if glow>0:
   a.emission_enabled=true
   a.emission=c
   a.emission_energy_multiplier=glow
  mats[key]=a
 else:
  var a=ShaderMaterial.new()
  a.shader=SURFACE
  a.set_shader_parameter("pigment",Vector3(c.r,c.g,c.b))
  a.set_shader_parameter("kind",k)
  a.set_shader_parameter("grain",grain)
  mats[key]=a
 return mats[key]

func hit(p,pos,size,fixed=true):
 var b=StaticBody3D.new()
 p.add_child(b)
 b.position=pos
 var co=CollisionShape3D.new()
 b.add_child(co)
 var shape=BoxShape3D.new()
 shape.size=size
 co.shape=shape
 if fixed and b.global_position.y+size.y*.5>.12 and b.global_position.y-size.y*.5<2:
  var span=(b.global_transform.basis*size).abs()
  var half=Vector2(span.x,span.z)*.5
  blocks.append(Rect2(Vector2(b.global_position.x,b.global_position.z)-half,half*2))
 return b

func box(p,pos,size,c,k=0,solid=false,glow=0.0):
 var m=MeshInstance3D.new()
 m.mesh=base_box
 m.material_override=material(c,k,glow)
 p.add_child(m)
 m.position=pos
 m.scale=size
 if glow>0:m.cast_shadow=0
 if solid: hit(p,pos,size)
 return m

func beam(p,a,b,r,c,k=4):
 var m=MeshInstance3D.new()
 if not tubes.has(r):
  var g=CylinderMesh.new()
  g.top_radius=r
  g.bottom_radius=r
  g.height=1
  g.radial_segments=12
  g.rings=0
  tubes[r]=g
 m.mesh=tubes[r]
 p.add_child(m)
 m.material_override=material(c,k)
 m.position=(a+b)*.5
 m.basis=Basis(Quaternion(Vector3.UP,(b-a).normalized()))
 m.scale.y=a.distance_to(b)
 return m

func label(p,pos,s,px=.005,c=WHITE,strong=false,lum=true):
 var a=Label3D.new()
 a.font=heavy if strong else font
 a.font_size=80
 a.alpha_cut=Label3D.ALPHA_CUT_DISABLED
 a.pixel_size=px
 a.text=s
 a.modulate=Color(c)
 a.outline_size=0
 a.shaded=not lum
 a.no_depth_test=false
 a.double_sided=false
 a.cast_shadow=0
 p.add_child(a)
 a.position=pos
 return a

func light(p,pos,c,power,reach,sh=false):
 var a=OmniLight3D.new()
 p.add_child(a)
 a.position=pos
 a.light_color=Color(c)
 a.light_energy=power
 a.omni_range=reach
 a.omni_attenuation=1.37
 a.shadow_enabled=sh
 a.shadow_bias=.045
 a.light_size=.16
 if sh:shadow_lamps.append(a)
 return a

var audio={}
func sound(key,pos=null,vol=-8.,loop=false):
 if not audio.has(key):
  var stream=load("res://sound/"+key+".wav")
  if loop:
   stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
   stream.loop_end=int(stream.get_length()*stream.mix_rate)
  audio[key]=stream
 var a=AudioStreamPlayer3D.new() if pos!=null else AudioStreamPlayer.new()
 add_child(a)
 if pos!=null:
  a.position=pos
  a.max_distance=32.
  a.unit_size=4.2
  a.max_db=1.0
 a.stream=audio[key]
 a.volume_db=vol
 if not loop:a.finished.connect(a.queue_free)
 if DisplayServer.get_name()!="headless":a.play()
 return a

func batch_static():
 var groups={}
 for item in stage.find_children("*","MeshInstance3D",true,false):
  if not item.mesh==base_box or item.cast_shadow==0:continue
  var m=item.material_override
  if not groups.has(m):groups[m]=[]
  groups[m].append(item)
 for m in groups:
  if groups[m].size()<6:continue
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D
  mm.mesh=base_box
  mm.instance_count=groups[m].size()
  var batch=MultiMeshInstance3D.new()
  batch.multimesh=mm
  stage.add_child(batch)
  batch.material_override=m
  var j=0
  for item in groups[m]:
   mm.set_instance_transform(j,item.global_transform)
   j+=1
   item.free()

func oval(p,pos,dim,c,k=0,glow=0.):
 var a=MeshInstance3D.new()
 var mesh=SphereMesh.new()
 mesh.radial_segments=20
 mesh.rings=10
 a.mesh=mesh
 a.material_override=material(c,k,glow)
 p.add_child(a)
 a.position=pos
 a.scale=dim
 return a

func uniform(p,pos,top,base,length,col):
 var a=MeshInstance3D.new()
 var mesh=CylinderMesh.new()
 mesh.top_radius=top
 mesh.bottom_radius=base
 mesh.height=length
 mesh.radial_segments=24
 mesh.rings=1
 a.mesh=mesh
 a.material_override=material(col)
 p.add_child(a)
 a.position=pos
 return a

