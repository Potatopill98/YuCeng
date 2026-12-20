"""Original Lingchuan night worker. Generate the rig and a matching first-person hand.
Run with Python and NumPy. Coordinates are metres, head up +Y and actor faces +Z.
No authoring dependency is needed to load the finished glTF files.
"""
from pathlib import Path
from collections import defaultdict
from math import pi, sin, cos
import sys
import struct
import json
import numpy as np

OUT = Path(__file__).resolve().parents[1] / "office" / "models"
OUT.mkdir(exist_ok=True)
PASSENGER = '--passenger' in sys.argv
I = np.eye(3)
X, Y, Z = I
V = np.asarray


def rot(axis, a):
    v = V(axis, dtype=float)
    x, y, z = v = v / np.linalg.norm(v)
    skew = V([[0,-z,y],[z,0,-x],[-y,x,0]])
    return I*cos(a) + (1-cos(a))*np.outer(v,v) + sin(a)*skew


def aimed(direction):
    v = V(direction, dtype=float)
    v /= np.linalg.norm(v)
    u = np.cross(v, Z if abs(v[2]) < .8 else X)
    u /= np.linalg.norm(u)
    return np.column_stack((u,v,np.cross(u,v)))


# One vertex-colour surface per finish. The two dyed cloths use the room slot tint.
cloth, dye, rubber, metal, glass, tape, enamel, bulb = range(8)
materials = [('Serge',.87,0),('Uniform',.8,0),('Rubber',.61,0),('Steel',.32,.64),
             ('Visor',.16,.52),('Tape',.44,.08),('Enamel',.37,.12),('Lamp',.21,.2)]
coal='22272a'
black='121619'
blue='466068'
pipe='26373c'
tan='b08b55'
brass='ba975d'
trim='d2d0ac'
gold='e8a235'
amber='be621e'
leather='634434'
sole='302724'
red='a0442c'
iron='777c74'
glove='564f41'
BONES = {}
PARTS = defaultdict(lambda:defaultdict(list))


def bone(name, parent, xyz):
    BONES[name]=(parent,V(xyz,float))


bone('Hips',None,(0,.935,0))
bone('Spine','Hips',(0,1.079,0))
bone('Chest','Spine',(0,1.297,0))
bone('Neck','Chest',(0,1.493,.008))
bone('Head','Neck',(0,1.549,.018))
for side,s in [('L',1),('R',-1)]:
    bone('Arm'+side,'Chest',(.215*s,1.434,.0))
    bone('Elbow'+side,'Arm'+side,(.258*s,1.135,-.012))
    bone('Wrist'+side,'Elbow'+side,(.266*s,.859,.035))
    bone('Leg'+side,'Hips',(.097*s,.936,.0))
    bone('Knee'+side,'Leg'+side,(.102*s,.524,.024))
    bone('Foot'+side,'Knee'+side,(.109*s,.105,-.002))


def skin(weights,p):
    count = len(p)
    names = list(BONES)
    j = np.zeros((count,4),np.uint16)
    w = np.zeros((count,4),np.float32)
    if isinstance(weights,str):
        j[:,0]=names.index(weights)
        w[:,0]=1.
    else:
        a,b,y,r=weights
        j[:,0:2]=[names.index(a),names.index(b)]
        t=np.clip((p[:,1]-y)/r*.5+.5,0,1)
        w[:,1]=t*t*(3-2*t)
        w[:,0]=1-w[:,1]
    return j,w


def add(p, f, shade, color, mat, weights, n=None):
    f = V(f,np.uint32)
    if n is None:
        n = np.zeros_like(p)
        v = p[f]
        fn=np.cross(v[:,1]-v[:,0],v[:,2]-v[:,0])
        for tri in f.T: np.add.at(n,tri,fn)
        n/=np.maximum(1e-12,np.linalg.norm(n,axis=1,keepdims=True))
    rgb = (np.frombuffer(bytes.fromhex(color),dtype='u1')/255.)**2.15
    c = np.broadcast_to(rgb,(len(p),3))*V(shade).reshape((-1,1))
    # Rest-space tri-planar coordinates travel with the skin.
    uv = np.column_stack((p[:,0]+.61*p[:,2],p[:,1]+.36*p[:,2]))
    j,w=skin(weights,p)
    PARTS[GROUP][mat].append((p,n,c.clip(0,1),uv,j,w,f))


def rings(rows,color,mat=cloth,weights=None,at=(0,0,0),basis=I,seg=28,shape=1.,wrinkle=0.,waves=9):
    # y, x radius, z radius, x/z offsets, AO, optional fold multiplier.
    pts=[]; light=[]; faces=[]
    a=np.arange(seg)*(2*pi/seg)
    u=np.sign(np.sin(a))*abs(np.sin(a))**shape
    v=np.sign(np.cos(a))*abs(np.cos(a))**shape
    for k,row in enumerate(rows):
        y,rx,rz,*opts=row
        dx,dz,ao,w=(opts+[0,0,1.,1.][len(opts):])
        folds=(np.cos(waves*a+12*y)+.39*np.sin(7*a-25*y)+.23*np.sin(15*a+7*y))*wrinkle*w
        s=1+folds
        yy=y+wrinkle*w*(.091*np.sin(2*a+19*y)+.065*np.sin(4*a+29*y))
        pts.append(np.stack((dx+rx*u*s,yy,dz+rz*v*s),1))
        light.extend(ao*(1.+np.clip(folds,-.15,.1)))
        if k:
            for i in range(seg):
                b=(k-1)*seg+i
                c=(k-1)*seg+(i+1)%seg
                faces.extend([(b,c,c+seg),(b,c+seg,b+seg)])
    last=(len(rows)-1)*seg
    for i in range(1,seg-1):
        faces.extend([(0,i+1,i),(last,last+i,last+i+1)])
    p=np.vstack(pts)@basis.T+at
    add(p,faces,light,color,mat,weights or JOINT)


def oval(at,size,color,mat=cloth,basis=I,seg=16,shape=1.,slices=10,weights=None):
    x,y,z=V(size)*.5
    rows=[(y*sin(t), x*cos(t)**shape, z*cos(t)**shape) for t in np.linspace(-1.54,1.54,slices)]
    rings(rows,color,mat,weights,at,basis,seg,shape)


def box(at,size,color,mat=cloth,r=.003,basis=I,weights=None):
    half=V(size)*.5
    r=min(r,min(half)*.96)
    inner=half-r
    pts=[]; fn=[]; inds=[]
    for n in range(3):
        u,v=(n+1)%3,(n+2)%3
        for sign in [-1,1]:
            for y in [-half[v],-inner[v],inner[v],half[v]]:
                for x in [-half[u],-inner[u],inner[u],half[u]]:
                    p=I[n]*sign*half[n]+I[u]*x*sign+I[v]*y
                    d=p-np.clip(p,-inner,inner)
                    d=d/np.linalg.norm(d)
                    pts.append(np.clip(p,-inner,inner)+d*r)
                    fn.append(d)
            start=len(pts)-16
            for y in range(3):
                for x in range(3):
                    i=start+4*y+x
                    inds.extend([(i,i+1,i+5),(i,i+5,i+4)])
    add(V(pts)@basis.T+at,inds,1.,color,mat,weights or JOINT,V(fn)@basis.T)


def bar(a,b,width,color,mat=metal,seg=10,weights=None):
    a,b=V(a),V(b)
    h=np.linalg.norm(b-a)
    rings([(0,width*.89,width*.89),(.00035,width,width),(h-.00035,width,width),(h,width*.9,width*.9)],
          color,mat,weights,a,aimed(b-a),seg)


def cord(pts,r,c,mat=rubber,seg=8):
    for a,b in zip(pts,pts[1:]): bar(a,b,r,c,mat,seg)


def save(file,rig=True):
    data={'asset':{'version':'2.0','generator':'Lingchuan / workshop 04'},
          'buffers':[{}],'bufferViews':[],'accessors':[],'meshes':[],'nodes':[],
          'scene':0,'scenes':[{'nodes':[]}],'materials':[]}
    binary=bytearray()
    for key,rough,metallic in materials:
        data['materials'].append({'name':key,'pbrMetallicRoughness':{'roughnessFactor':rough,'metallicFactor':metallic}})
    def acc(a,kind=None,fmt='<f4',bounds=False):
        a=V(a,dtype=fmt)
        binary.extend(bytes(-len(binary)%4))
        d={'componentType':{'<f4':5126,'<u2':5123,'<u4':5125}[fmt],
           'count':len(a),'type':kind or 'VEC'+str(a.shape[1]),'bufferView':len(data['bufferViews'])}
        if bounds:
            d.update(min=a.min(axis=0).tolist(),max=a.max(axis=0).tolist())
        data['bufferViews'].append({'buffer':0,'byteOffset':len(binary),'byteLength':a.nbytes})
        binary.extend(a.tobytes())
        data['accessors'].append(d)
        return len(data['accessors'])-1
    if rig:
        inv=[]
        for name,(parent,pos) in BONES.items():
            idx=len(data['nodes'])
            local=pos.copy()
            if parent:
                pidx=list(BONES).index(parent)
                data['nodes'][pidx].setdefault('children',[]).append(idx)
                local-=BONES[parent][1]
            else: data['scenes'][0]['nodes'].append(idx)
            data['nodes'].append({'name':name,'translation':local.tolist()})
            m=np.eye(4);m[3,:3]=-pos
            inv.append(m.ravel())
        data['skins']=[{'joints':list(range(len(BONES))),'inverseBindMatrices':acc(inv,'MAT4'),'skeleton':0,'name':'Attendant'}]
    count=0
    for group,parts in PARTS.items():
        prim=[]
        for mat,pack in parts.items():
            indices=[];start=0
            for p,n,c,uv,j,w,f in pack:
                indices.append(f+start)
                start+=len(p)
                count+=len(f)
            p,n,c,uv,j,w=[np.vstack(x) for x in list(zip(*pack))[:6]]
            assert np.isfinite(p).all() and np.allclose(w.sum(axis=1),1.)
            attrs={'POSITION':acc(p,bounds=True),'NORMAL':acc(n),'COLOR_0':acc(c),'TEXCOORD_0':acc(uv)}
            if rig: attrs.update(JOINTS_0=acc(j,fmt='<u2'),WEIGHTS_0=acc(w))
            prim.append({'attributes':attrs,'material':mat,'indices':acc(np.vstack(indices).ravel(),'SCALAR','<u4')})
        node={'name':group,'mesh':len(data['meshes'])}
        if rig: node['skin']=0
        data['scenes'][0]['nodes'].append(len(data['nodes']))
        data['nodes'].append(node)
        data['meshes'].append({'name':group,'primitives':prim})
    data['buffers'][0]['byteLength']=len(binary)
    js=json.dumps(data,separators=(',',':')).encode()
    js+=b' '*(-len(js)%4)
    binary.extend(bytes(-len(binary)%4))
    chunks=struct.pack('<I4s',len(js),b'JSON')+js+struct.pack('<I4s',len(binary),b'BIN\0')+binary
    (OUT/file).write_bytes(struct.pack('<4sII',b'glTF',2,12+len(chunks))+chunks)
    print(file,count,'triangles')
    PARTS.clear()

# The lower mesh can be drawn without the head or coat in the local camera.
GROUP='Lower'
JOINT='Hips'
rings([(.822,.151,.105,0,-.01,.5),(.866,.185,.131),(.938,.188,.129),(1.025,.162,.109)],'343e43',shape=.85,wrinkle=.027)
for side,s in [('L',1),('R',-1)]:
    JOINT='Leg'+side
    fit=('Knee'+side,JOINT,.53,.075)
    rows=[]
    for y,x,z,d,a in [
        (.129,.065,.067,0,.63),(.175,.074,.072,0,1),(.196,.068,.062,0,.64),
        (.211,.082,.077,0,.91),(.231,.079,.076,.0,.72),(.251,.086,.084,0,1),
        (.285,.076,.078,0,.89),(.326,.082,.084,0,1),(.398,.081,.086,-.007,1),
        (.45,.077,.077,.009,.83),(.475,.081,.082,.012,1),(.494,.071,.075,.016,.66),
        (.528,.075,.083,.023,.98),(.565,.079,.087,.024,.76),(.583,.083,.086,.021,1),
        (.612,.079,.093,.011,.84),(.655,.085,.101,.005,1),(.761,.097,.111,0,.85),
        (.827,.1,.124,0,.84),(.9,.098,.127,-.007,.76),(.94,.088,.121,-.006,.55)]:
        rows.append((y,x,z,s*(.111-.016*y),d,a))
    rings(rows,'38444a',cloth,fit,seg=28,shape=.87,wrinkle=.045)
    # Reinforced knees, pockets, press studs and piping.
    box((s*.103,.523,.094),(.122,.149,.041),'293337',rubber,.019,weights=fit)
    for k in range(-2,3):
        box((s*.103,.522+k*.023,.116-abs(k)*.003),(.1-abs(k)*.01,.013,.008),'465052',rubber,weights=fit)
    box((s*.193,.727,0),(.042,.171,.158),'303a3c',cloth,.017)
    box((s*.217,.779,0),(.013,.069,.165),'45504c',cloth,.006)
    box((s*.221,.708,.004),(.011,.103,.033),pipe)
    bar((s*.216,.767,.001),(s*.228,.767,.001),.008,brass)
    JOINT='Knee'+side
    rings([(.24,.094,.092),(.262,.094,.092)],'a09e80',tape,at=(s*.106,0,0),seg=28,shape=.85)
    JOINT='Foot'+side
    at=(s*.109,0,-.002)
    rings([(.009,.069,.137,0,.043,.53),(.023,.074,.145,0,.047,.71),(.052,.074,.146,0,.047,1),
           (.058,.071,.144,0,.047,.66)],'221d19',rubber,at=at,shape=.66)
    rings([(.052,.071,.142,0,.047,.65),(.068,.072,.141,0,.047,1),(.082,.069,.135,0,.044,.9),
           (.098,.067,.124,0,.039,1),(.113,.065,.095,0,.014,.82),(.145,.066,.074,0,.002,1),
           (.188,.071,.071,0,.0,.8),(.196,.076,.072),(.215,.075,.071),(.224,.068,.066)],'4c3829',rubber,at=at,shape=.78,wrinkle=.012)
    box((s*.109,.076,.153),(.131,.048,.073),'352a24',rubber,.019)
    for k in range(7):
        box((s*.109,.013,k*.039-.063),(.137,.022,.021),coal,rubber,.004)
    for j in range(4):
        for sign in [-1,1]:
            bar((s*.109+.039*sign,.109+j*.022,.102-.01*j),(s*.109-.039*sign,.127+j*.022,.09-.009*j),.0035,'95806a',cloth,7)
    bar((s*.109,.194,-.062),(s*.109,.237,-.063),.011,amber,cloth)

GROUP='Jacket'
JOINT='Chest'
body=('Spine','Chest',1.26,.112)
rings([(.888,.179,.136,0,-.012,.65),(.902,.199,.154,0,-.009,1),(.927,.197,.152,0,0,.74),
       (.991,.187,.133,0,0,.65),(1.026,.18,.122),(1.045,.182,.121,0,0,.63),
       (1.067,.193,.139),(1.094,.184,.14,0,0,.82),(1.116,.179,.129,0,0,.61),
       (1.14,.179,.132),(1.201,.184,.132),(1.276,.201,.146),(1.358,.216,.146),
       (1.405,.225,.136),(1.44,.229,.122),(1.46,.206,.108),(1.49,.119,.092)],blue,dye,body,seg=44,shape=.82,wrinkle=.031,waves=13)
# High-visibility shoulder yoke and a folded storm collar.
rings([(1.379,.238,.156),(1.413,.244,.152),(1.444,.238,.135),(1.467,.208,.113),(1.497,.106,.086)],gold,cloth,shape=.77,wrinkle=.014)
rings([(1.35,.23,.158),(1.381,.238,.158)],trim,tape,shape=.78)
rings([(1.435,.158,.13,0,-.018,.73),(1.476,.144,.125,0,-.019,1),
       (1.492,.138,.12,0,-.016,.6),(1.523,.134,.123,0,-.017,1),(1.545,.119,.11,0,-.017,.76)],'31474b',dye,shape=.9,wrinkle=.028)
rings([(1.531,.133,.123),(1.539,.131,.12)],'d88433',at=(0,0,-.017))
rings([(1.03,.013,.008,0,.128),(1.087,.013,.009,0,.139),(1.147,.013,.007,0,.135),
       (1.266,.013,.007,0,.147),(1.34,.013,.008,0,.152),(1.354,.013,.007,0,.16),
       (1.397,.013,.007,0,.16),(1.441,.013,.007,0,.14),(1.471,.013,.007,0,.111)],pipe,cloth,body,shape=.55,seg=12)
bar((0,1.053,.145),(0,1.338,.157),.0035,iron,metal,weights=body)
bar((0,1.337,.157),(0,1.351,.168),.0035,iron,metal,weights=body)
bar((0,1.351,.168),(0,1.401,.168),.0035,iron,metal)
for j in range(8):
    box((0,1.176+j*.025,.151+j*.001),(.009,.006,.003),brass,metal,weights=body)
box((0,1.395,.171),(.014,.046,.008),brass,metal)
box((0,1.382,.176),(.007,.011,.002),sole,rubber)
JOINT='Spine'
rings([(.985,.192,.144),(1.031,.191,.141)],'292523',rubber,shape=.8)
box((0,1.008,.148),(.098,.056,.017),iron,metal)
box((0,1.008,.156),(.072,.035,.011),coal,rubber)
for s in [-1,1]:
    box((s*.152,1.001,.11),(.088,.101,.073),leather,rubber,.012,rot(Y,s*.46))
    box((s*.157,1.016,.14),(.091,.049,.023),'855839',rubber,.009,rot(Y,s*.46))
    box((s*.088,1.165,.126),(.105,.051,.018),pipe,cloth,basis=rot(Z,s*.23),weights=body)
    JOINT='Chest'
    box((s*.095,1.274,.144),(.115,.125,.035),'3b545a',dye,.014,weights=body)
    box((s*.095,1.309,.161),(.119,.047,.013),pipe,cloth,weights=body)
    bar((s*.095,1.299,.165),(s*.095,1.299,.174),.006,brass)
    # Broad webbing follows the shoulder rather than passing straight through it.
    rings([(1.047,.021,.008,s*.107,.12),(1.165,.026,.01,s*.159,.112),
           (1.32,.026,.014,s*.169,.127),(1.406,.027,.016,s*.169,.123),
           (1.475,.028,.032,s*.154,.076),(1.492,.028,.055,s*.15,0)],'3d3024',cloth,body,shape=.43,seg=16)
    box((s*.167,1.233,.136),(.056,.062,.014),iron,metal,weights=body)
    box((s*.167,1.232,.145),(.036,.032,.011),sole,rubber,weights=body)
    box((s*.164,1.416,.148),(.038,.054,.009),trim,tape)
    # Twin rivets on the strap adjuster.
    for k in [-1,1]:
        bar((s*.167+k*.022,1.233,.141),(s*.167+k*.022,1.233,.146),.003,brass,metal,8,body)
    JOINT='Spine'
JOINT='Chest'
# Folded identification slip and pencil.
box((.094,1.285,.178),(.094,.068,.004),'e2d3ab',enamel,.002,rot(Z,-.115))
box((.098,1.32,.183),(.03,.017,.006),iron,metal)
box((.07,1.282,.181),(.022,.035,.002),'8f4631',enamel)
oval((.07,1.289,.182),(.011,.014,.002),tan,cloth)
oval((.07,1.274,.182),(.019,.012,.002),tan,cloth)
box((.11,1.268,.182),(.035,.003,.001),red,cloth)
for k in range(3):
    box((.11,1.278+.008*k,.182),(.037,.0025,.001),pipe)
for k in [-1,1]:
    bar((-.103+k*.013,1.326,.161),(-.105+k*.013,1.371,.161),.006,red if k<0 else brass)

GROUP='Coat'
# Stencilled inventory number on the pack, readable from behind.
def stencil(at,h,col,back=False):
    base=rot(Y,pi if back else 0.)
    for j,bars in enumerate(['abcdef','bcfg']):
        for k,(x,y,w,d) in enumerate([(0,.5,.43,.11),(.25,.25,.105,.43),(.25,-.25,.105,.43),
                    (0,-.5,.43,.11),(-.25,-.25,.105,.43),(-.25,.25,.105,.43),(0,0,.43,.11)]):
            if 'abcdefg'[k] in bars:
                box(V(at)+base@V(((x+.8*(j-.5))*h,y*h,0)),(w*h,d*h,.001),col,cloth,.0002,base)
# Waxed-canvas tool pack with leather gussets, double latches and metal canister.
box((0,1.25,-.19),(.321,.421,.169),'553528',cloth,.047)
box((0,1.248,-.229),(.346,.397,.164),red,cloth,.045)
box((0,1.359,-.266),(.356,.173,.135),'aa5133',cloth,.041)
box((0,1.188,-.31),(.261,.15,.072),'72331f',cloth,.022)
box((0,1.21,-.342),(.25,.087,.022),'98482c',cloth,.011)
box((0,1.09,-.231),(.334,.052,.193),'463028',rubber,.024)
box((0,1.352,-.335),(.198,.052,.007),trim,tape)
box((0,1.357,-.34),(.144,.034,.005),pipe,cloth)
stencil((0,1.357,-.343),.026,trim,True)
for s in [-1,1]:
    for i in range(3):
        box((s*(.038+i*.011),1.357,-.343),(.005,.017,.001),gold,cloth,.0003,rot(Z,.31))
    for k in range(9):
        box((s*.109,1.174+k*.011,-.354),(.003,.006,.001),tan,cloth)
cord([(-.069,1.418,-.227),(-.057,1.486,-.227),(.057,1.486,-.227),(.069,1.418,-.227)],.013,leather)
for s in [-1,1]:
    box((s*.109,1.271,-.344),(.034,.341,.017),'43312a',rubber)
    for y in [1.157,1.28]:
        box((s*.109,y,-.353),(.05,.048,.014),brass,metal)
        box((s*.109,y,-.362),(.03,.031,.008),sole,rubber)
    for y in [1.139,1.393]:
        bar((s*.109,y,-.351),(s*.109,y,-.355),.006,brass)
bar((.17,1.105,-.246),(.17,1.359,-.246),.043,'515959',metal,20)
for y in [1.151,1.29,1.334]:
    bar((.17,y,-.246),(.17,y+.023,-.246),.045,sole if y<1.31 else 'b59760',metal,18)
box((-.163,1.204,-.225),(.089,.186,.121),pipe,cloth,.023)
bar((-.167,1.271,-.247),(-.18,1.427,-.272),.014,amber,rubber)
bar((-.137,1.282,-.256),(-.146,1.4,-.252),.012,iron)

if PASSENGER: GROUP='Discard'
JOINT='Head'
rings([(1.474,.077,.076),(1.516,.084,.082),(1.55,.087,.106,0,.024),
       (1.584,.103,.119,0,.022),(1.65,.109,.115,0,.015),(1.718,.099,.11),(1.747,.055,.079)],'272825',cloth,shape=.84,wrinkle=.013)
# Smoked, curved impact visor, inset rim and the split grille of a dust mask.
def shield(rows,c,m,extent):
    a=np.linspace(-extent,extent,33)
    pts=[]; faces=[]
    for k,(y,w,d,z,nose) in enumerate(rows):
        pts.extend(np.stack([w*np.sin(a),y+nose*np.exp(-42*a*a),z+d*np.cos(a)],1))
        if k:
            for b in range((k-1)*33,k*33-1): faces.extend([(b,b+1,b+34),(b,b+34,b+33)])
    add(V(pts),faces,1,c,m,JOINT)
shield([(1.592,.108,.126,.024,.015),(1.6,.121,.14,.024,.015),
        (1.661,.122,.142,.024,0),(1.672,.108,.129,.024,0)],black,rubber,1.46)
shield([(1.601,.121,.142,.024,.013),(1.624,.125,.146,.024,.009),
        (1.656,.123,.144,.024,0)],'30505a',glass,1.275)
shield([(1.645,.124,.147,.024,0),(1.648,.124,.147,.024,0)],'92b6ab',metal,1.18)
rings([(1.5,.039,.038,0,.107),(1.523,.078,.055,0,.11),(1.568,.084,.063,0,.112),
       (1.598,.05,.043,0,.123),(1.617,.025,.026,0,.124)],'393a33',rubber,shape=.77)
for s in [-1,1]:
    bar((.061*s,1.562,.12),(.096*s,1.557,.162),.038,coal,rubber,18)
    bar((.094*s,1.557,.16),(.109*s,1.555,.175),.036,amber,enamel,18)
    bar((.109*s,1.555,.175),(.113*s,1.555,.18),.028,black,rubber,18)
    # Radial vents on the filter and a crimped retaining ring.
    normal=V([s*.7071,0,.7071])
    front=V([s*.113,1.555,.18])+normal*.001
    axis=aimed(normal)
    bar(front,front+.002*normal,.024,'555957',rubber,22)
    for i in range(10):
        b=axis@rot(Y,i*pi/5)
        box(front+b@V((.017,.002,0)),(.012,.003,.004),black,rubber,.001,b)
    bar(front+.002*normal,front+.004*normal,.008,coal,rubber,12)
    box((s*.111,1.602,.006),(.03,.096,.064),'363d3e',rubber,.014)
    bar((s*.109,1.63,.082),(s*.132,1.63,.072),.016,brass)
for k in range(4):
    box((0,1.534+.011*k,.171+.001*k),(.058,.005,.014),black,rubber)
if PASSENGER: GROUP='Helmet'
# Ridged enamel hard hat with side clips, visor lip and a perforated lamp mount.
rings([(1.657,.132,.179,0,.034,.5),(1.663,.14,.182,0,.034,.76),
       (1.674,.139,.18,0,.033),(1.682,.127,.145,0,.015),(1.708,.123,.141,0,.012),
       (1.749,.111,.131,0,.008),(1.774,.085,.103,0,.006),(1.786,.051,.069),
       (1.791,.012,.026)],gold,enamel,seg=42)
rings([(1.687,.131,.152,0,.018),(1.705,.129,.149,0,.018)],pipe,rubber,seg=36)
for s in [-1,1]:
    for x in [.024,.067]:
        cord([(s*x,1.697,.158-x*.25),(s*x,1.755,.124-x*.33),(s*x,1.793-x*.23,.04),
              (s*x,1.791-x*.23,-.047),(s*x,1.752,-.108+x*.25)],.0065,'db882a',enamel)
    box((s*.127,1.695,.004),(.016,.038,.062),trim,tape)
box((0,1.704,.164),(.088,.062,.032),coal,rubber,.009)
bar((0,1.703,.173),(0,1.703,.194),.027,iron,metal,20)
bar((0,1.703,.193),(0,1.703,.197),.021,black,rubber,20)
bar((0,1.703,.197),(0,1.703,.199),.017,'536262',glass,20)
bar((0,1.703,.199),(0,1.703,.2),.008,'bbb284',enamel,20)


GROUP='Coat'
# Gusseted sleeves are continuous across the elbow. Hard parts stay on a single bone.
for side,s in [('L',1),('R',-1)]:
    JOINT='Arm'+side
    blend=('Elbow'+side,JOINT,1.135,.07)
    rings([(y,w,d,s*x,z,ao) for y,w,d,x,z,ao in [
        (.836,.047,.05,.266,.035,.67),(.885,.054,.056,.266,.033,1),(.909,.06,.061,.265,.03,.74),
        (.926,.076,.072,.264,.025,1),(.948,.065,.063,.264,.023,.7),(.972,.07,.067,.264,.02,1),
        (1.038,.073,.073,.262,.008,1),(1.075,.076,.075,.26,0,.88),(1.096,.082,.08,.259,-.007,1),
        (1.114,.068,.069,.259,-.01,.59),(1.137,.077,.073,.258,-.012,1),
        (1.161,.071,.067,.256,-.011,.68),(1.183,.08,.076,.253,-.01,1),
        (1.238,.076,.076,.246,-.008,1),(1.33,.085,.092,.236,-.004,1),
        (1.401,.09,.103,.218,0,1),(1.441,.08,.093,.211,0,1),(1.47,.051,.064,.205,0,1),
        (1.482,.02,.026,.201,0,1)]],blue,dye,blend,wrinkle=.042)
    oval((.261*s,1.131,-.066),(.117,.176,.062),pipe,cloth,weights=blend)
    rings([(1.357,.096,.11,.229*s,0),(1.41,.098,.113,.219*s,0),
           (1.451,.089,.098,.213*s,0),(1.477,.059,.065,.199*s,0),(1.488,.029,.034,.19*s,0)],gold,wrinkle=.016)
    rings([(1.328,.095,.103,.236*s,0),(1.36,.097,.111,.23*s,0)],trim,tape)
    box((s*.316,1.273,-.003),(.017,.092,.105),pipe,rubber,.007,rot(Z,s*.1))
    for z in [-.023,0,.023]: box((s*.325,1.275,z),(.006,.051,.012),gold,enamel,.002,rot(X,.32))
    JOINT='Elbow'+side
    for y,h,x,c,m in [(.835,.058,.053,coal,rubber),(.883,.029,.063,gold,cloth),
                      (.909,.016,.075,trim,tape),(.932,.006,.076,pipe,cloth)]:
        rings([(y,x,x,.265*s,.033),(y+h,x+.001,x+.001,.265*s,.03)],c,m,wrinkle=.012)

# Relaxed gloved hand.
JOINT='WristL'
oval((.266,.817,.042),(.07,.122,.105),glove,rubber,shape=.75)
oval((.292,.797,.042),(.029,.068,.103),coal,rubber,shape=.71)
for i in range(4):
    z=.077-i*.024
    y=.724+abs(1-i)*.01
    cord([(.275,.797,z),(.269,y+.026,z),(.247,y,z),(.223,y+.006,z)],.013,glove)
    oval((.223,y+.006,z),(.037,.026,.026),coal,rubber)
    oval((.295,.778,z),(.021,.033,.017),leather,rubber)
cord([(.255,.835,.078),(.227,.799,.095),(.207,.772,.091)],.017,glove)
oval((.207,.772,.091),(.033,.038,.035),coal,rubber)

if PASSENGER:
    # Use the same workwear with relaxed hands and a separate head pivot.
    del PARTS['Discard']
    for mat, parts in PARTS.pop('Helmet').items():
        for p,n,c,uv,j,w,f in parts:
            PARTS['Hood'][mat].append((p-[0.,1.612,.018],n,c,uv,j,w,f))
    for group in ('Lower','Jacket','Coat'):
        for mat, parts in PARTS.pop(group).items():
            for part in parts:
                p,n,c,uv,j,w,f=part
                PARTS['Suit'][mat].append(part)
                if np.all(j[:,0]==list(BONES).index('WristL')):
                    flip=V([-1.,1.,1.])
                    PARTS['Suit'][mat].append((p*flip,n*flip,c,uv,j,w,f[:,::-1]))
    save('passenger.glb',False)
    sys.exit()

# The same torch and grip are used in both views. Local -Z points down the beam.
JOINT='WristR'
GROUP='Grip'
wrist=V((.046,-.017,.069))
def lathe(rows,c,m,seg=48):
    rings([(z,r,r,0,0,ao) for z,r,ao in rows],c,m,basis=rot(X,pi/2),seg=seg)
def band(z,h,r,c,m=metal):
    bevel=min(.0015,h*.24)
    lathe([(z,r-bevel,1),(z+bevel,r,1),(z+h-bevel,r,1),(z+h,r-bevel,.78)],c,m)
lathe([(-.203,.049,.67),(-.197,.051,1),(-.152,.05,1),(-.126,.034,.75),(-.108,.032,1),
       (-.095,.03,.8),(.083,.028,1),(.095,.031,1),(.102,.027,.6)],coal,rubber)

band(-.206,.007,.053,iron)
band(-.207,.002,.048,black,rubber)
band(-.208,.002,.043,'91aaa2',glass)
band(-.209,.002,.038,'b4c1b2',bulb)
band(-.210,.002,.023,'71847f',bulb)
band(-.211,.002,.015,'f8df9d',bulb)
band(-.197,.013,.054,black,rubber)
band(-.185,.035,.051,gold,enamel)
band(-.18,.002,.0515,brass)
band(-.158,.004,.052,amber,enamel)
for i in range(24):
    b=rot(Z,2*pi*i/24)
    box(b@V([0,.053,-.192]),(.006,.005,.011),pipe,rubber,.0015,b)
for z,r in [(-.15,.05),(-.143,.045),(-.136,.041),(-.129,.038),(-.122,.036)]:
    band(z,.004,r,iron if z==-.15 else '383d40')
band(-.113,.029,.034,amber,enamel)
band(-.086,.006,.035,brass)
for z in [-.076,-.069,-.062,.043,.05,.057,.064,.071]:
    band(z,.004,.0305,pipe,rubber)
band(.078,.012,.033,gold,enamel)
band(.089,.016,.034,coal,rubber)
band(.103,.003,.027,iron)
band(.106,.002,.023,black,rubber)
box((0,.033,-.093),(.032,.011,.04),black,rubber,.004)
box((0,.039,-.096),(.024,.005,.025),red,enamel,.002)
for i in range(4): box((0,.042,-.104+i*.005),(.021,.0015,.002),amber,rubber,.0006)
for i in range(10):
    b=rot(Z,2*pi*i/10)
    box(b@V([0,.033,.096]),(.009,.004,.011),pipe,rubber,.001,b)
for a in [-.64,.64]:
    b=rot(Z,a)
    for i in range(3): box(b@V([0,.051,-.173+i*.005]),(.016,.002,.002),'433a30',rubber,.0005,b@rot(Y,.31))
# Reinforced palm, four hooked fingers, padded thumb crossing the barrel.
oval((.042,-.009,.009),(.058,.082,.134),glove,cloth,shape=.76,seg=28,slices=18)
oval(wrist,(.087,.088,.092),glove,cloth)
oval((.067,-.009,.014),(.023,.072,.104),coal,rubber,shape=.66,seg=22)
for i in range(4):
    z=-.044+i*.025
    h=.0137-.0007*abs(i-1)
    pts=[(.048,-.012,z),(.032,-.035,z),(.001,-.041,z-.002),(-.03,-.032,z),(-.041,-.011,z+.003),(-.038,.005,z+.005)]
    cord(pts[:4],h,glove,cloth,14)
    cord(pts[3:],h,coal,rubber,14)
    for k,p in enumerate(pts[1:]):
        oval(p,(2.07*h,2.06*h,2.05*h),coal if k>=2 else glove,rubber if k>=2 else cloth,seg=14)
    oval((.068,-.013,z+.006),(.024,.051,.019),leather,rubber,rot(Z,-.23),shape=.68)
oval((.034,.016,.026),(.071,.052,.099),glove,cloth,rot(Y,.12),seg=24)
oval((.015,.035,-.009),(.041,.036,.11),glove,cloth,rot(Y,.38),seg=24,shape=.78)
oval((-.006,.038,-.058),(.04,.035,.056),coal,rubber,rot(Y,.34),seg=24,shape=.77)
oval((.011,.05,-.018),(.029,.01,.058),leather,rubber,rot(Y,.39),shape=.66)
for i in range(7):
    a=(.012+.002*i,.055,-.037+i*.005)
    bar(a,V(a)+(.001,.0,.003),.00085,tan,cloth)
for i in range(4):
    z=-.041+i*.025
    for y in [-.018,-.011,-.004]:
        bar((-.054,y,z-.005),(-.054,y,z+.005),.0014,'746d59',rubber)
for i in range(8):
    b=rot(Z,2*pi*i/8)
    box(b@V([0,.019,.108]),(.009,.002,.0015),'494942',rubber,.0005,b)
band(.108,.002,.013,iron)
band(.11,.002,.01,coal,rubber)
grip=PARTS.pop('Grip')
basis=rot(X,pi/2)@rot(Y,pi)
for mat,parts in grip.items():
    for p,n,c,uv,j,w,f in parts:
        points=(p-wrist)@basis.T+BONES['WristR'][1]
        PARTS['Coat'][mat].append((points,n@basis.T,c,uv,j,w,f))
save('worker.glb')

GROUP='Hand'
PARTS[GROUP]=grip
sleeve=aimed((.24,-.205,.29))
def cuff(rows,c,m,wrinkle=.025):
    rings([(t,r,r*.965,0,0,ao) for t,r,ao in rows],c,m,at=wrist,basis=sleeve,seg=40,wrinkle=wrinkle)
cuff([(-.026,.038,1),(-.018,.044,1),(.015,.046,.67),(.021,.051,1),(.083,.053,.74)],glove,cloth)
cuff([(.012,.048,1),(.016,.053,1),(.043,.054,1),(.052,.05,.72)],coal,rubber,.008)
for t in [.017,.022,.039]: cuff([(t,.054,1),(t+.002,.054,1)],pipe,rubber,.008)
cuff([(.05,.055,.8),(.053,.064,1),(.078,.063,1),(.09,.064,.71)],gold,cloth)
cuff([(.075,.063,.6),(.082,.072,1),(.098,.074,1)],trim,tape)
cuff([(.096,.074,.81),(.108,.076,1),(.12,.068,.66),(.134,.079,1),(.156,.066,.72),
      (.175,.068,1),(.208,.069,1),(.246,.077,.82),(.263,.081,1),(.28,.074,.68),(.37,.08,1)],blue,dye,.046)
save('hand.glb',False)
