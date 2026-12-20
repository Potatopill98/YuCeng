"""Original metre-scale meshes for the courtyard and school. Offline only.
python tools/yard_sculpt.py OUTSIDE_PROJECT then run pack_sculpt.gd -- OUTSIDE_PROJECT
"""
import numpy as np
from numpy import sin, cos, pi, exp, clip
from pathlib import Path
import struct
import sys
rng = np.random.default_rng(180047)
rr = rng.uniform
out = Path(sys.argv[1])
out.mkdir(exist_ok=True, parents=True)
tau = pi*2
V = np.array
parts = []
def xyz(x,y,z):
    return np.stack(np.broadcast_arrays(x,y,z), axis=-1)

def color(c):
    return np.array(list(bytes.fromhex(c)))/255

def norm(a):
    return a/np.maximum(1e-10,np.linalg.norm(a,axis=-1,keepdims=True))

def grid(p,c,kind=0,flip=False,loop=True):
    m,n,_=p.shape
    du=np.gradient(p,axis=1)
    if loop:
        du[:,0]=du[:,-1]=p[:,1]-p[:,-2]
    normal=norm(np.cross(du,np.gradient(p,axis=0)))
    col=np.zeros_like(p)+(color(c) if isinstance(c,str) else c)
    data=np.concatenate((p,-normal if flip else normal,col,np.ones((m,n,1))*kind),axis=-1)
    k=np.arange(n*m).reshape(m,n)[:-1,:-1].reshape(-1,1)
    tri=k+V([0,n,1,n,1+n,1])
    parts.append((data.reshape(-1,10),tri[:,::-1] if flip else tri))

def save(name):
    vertices=[]; indices=[]; off=0
    for v,i in parts:
        vertices.append(v); indices.append(i+off);off+=len(v)
    data=np.concatenate(vertices).astype('<f4')
    index=np.concatenate(indices).astype('<i4')
    assert np.isfinite(data).all()
    with open(out/(name+'.raw'),'wb') as f:
        f.write(struct.pack('<II',len(data),index.size))
        f.write(data.tobytes());f.write(index.tobytes())
    print(name,len(data),index.size//3)
    parts.clear()

def oval(at,r,c,kind=0,n=12,h=8):
    a=np.linspace(0,tau,n+1)[None,:]
    t=np.linspace(-1.569,1.569,h+1)[:,None]
    grid(at+xyz(sin(a)*cos(t),sin(t),cos(a)*cos(t))*r,c,kind)

def tube(points,r,c,kind=0,n=7):
    path=np.array(points)
    d=norm(np.gradient(path,axis=0))
    axis=V([0,0,1]) if abs(d[0,2])<.87 else V([0,1,0])
    x=norm(np.cross(d,axis))
    z=norm(np.cross(x,d))
    a=np.linspace(0,tau,n+1)[None,:,None]
    grid(path[:,None,:]+(x[:,None,:]*sin(a)+z[:,None,:]*cos(a))*np.array(r).reshape(-1,1,1),c,kind)

def lathe(profile,c,kind=0,n=80):
    a=np.linspace(0,tau,n+1)[None,:]
    y,r=V(profile).T[:,:,None]
    grid(xyz(sin(a)*r,y,cos(a)*r),c,kind)

def bell():
    # The inner flare returns up to a dark sound chamber. Machined beads,
    # scalloped casting and a suspension eye share one surface.
    profile=[(-.486,.251),(-.488,.261),(-.487,.271),(-.482,.277),(-.476,.277),
        (-.473,.275),(-.471,.268),(-.465,.266),(-.461,.269),(-.451,.263),(-.448,.256),
        (-.44,.248),(-.427,.233),(-.423,.232),(-.42,.234),(-.416,.229),(-.412,.222),
        (-.407,.219),(-.396,.211),(-.383,.203),(-.363,.192),(-.357,.19),(-.354,.193),
        (-.349,.19),(-.346,.185),(-.323,.177),(-.276,.165),(-.219,.157),(-.204,.156),
        (-.2,.16),(-.196,.161),(-.191,.156),(-.185,.155),(-.18,.158),(-.176,.157),
        (-.171,.152),(-.155,.15),(-.137,.144),(-.121,.132),(-.11,.117),(-.101,.094),
        (-.096,.073),(-.092,.068),(-.087,.068),(-.082,.064),(-.081,.046),(-.076,.044),
        (-.072,.042),(-.072,.001)]
    lathe(profile,'ad7942',n=112)
    lathe([(-.097,.001),(-.114,.061),(-.13,.102),(-.173,.13),(-.25,.134),
           (-.326,.148),(-.404,.177),(-.46,.217),(-.486,.251)],'53361f',.12)
    a=np.linspace(0,tau,281)
    for k in [-1,1]:
        y=-.384+k*.014*cos(14*a)
        r=np.interp(y,*V(profile).T)+.001
        tube(xyz(r*sin(a),y,r*cos(a)),.0025,'cf9d58',.24,5)
    for a in np.arange(28)*tau/28:
        oval((.204*sin(a),-.384,.204*cos(a)),(.004,.006,.004),'e7bb73',.24,6,4)
    for a in np.arange(10)*tau/10:
        y=np.linspace(-.19,-.095,10)
        r=np.interp(y,*V(profile).T)
        tube(xyz(r*sin(a),y,r*cos(a)),.0042,'a97840',0,6)
    a=np.linspace(0,tau,37)
    for z in [-.025,.025]:
        tube(xyz(.035*cos(a),-.041+.045*sin(a),z),.012,'654227',0,10)
    save('bronze')
    lathe([(-.524,.004),(-.505,.013),(-.426,.011),(-.422,.018),(-.11,.011),(-.082,.02)],'433629',.12,16)
    oval((0,-.455,0),(.042,.048,.042),'866346',.12,24,14)
    a=np.linspace(0,tau*22,246)
    for i in range(3):
        b=a+tau*i/3
        tube(xyz(.006*cos(b),-.498-.289*a/a[-1],.006*sin(b)),.005,'a07b52',.44,5)
    lathe([(-.893,.003),(-.891,.024),(-.881,.03),(-.865,.029),(-.83,.021),(-.81,.017),
           (-.797,.025),(-.791,.025),(-.786,.017),(-.769,.012)],'92372a',.52,28)
    for i in range(5):
        y=-.775+i*.006
        lathe([(y-.004,.011),(y,.015),(y+.004,.011)],'753822',.44,16)
    tube(xyz(.044*cos(a[:38]/22*246/37),-.932+.048*sin(a[:38]/22*246/37),0),.007,'8b6139',0,8)
    save('clapper')

def g(x,y,dx,dy):
    return exp(-((x/dx)**2+(y/dy)**2))

def blend(c,c2,weight):
    w=clip(weight,0,1)[...,None]
    return c*(1-w)+color(c2)*w

def skull():
    # Carve a single asymmetric continuous face, including the orbits,
    # cheek arches, alar folds, lip rolls and hollow behind the teeth.
    a=np.linspace(-pi,pi,145)[None,:]
    a=a*.39+a**3*.61/pi**2
    y=np.linspace(-.205,.186,131)[:,None]
    w=np.interp(y,[-.205,-.201,-.194,-.18,-.149,-.12,-.078,-.03,.01,.066,.112,.154,.18,.186],
        [.003,.024,.042,.055,.077,.086,.096,.119,.124,.127,.117,.087,.044,.001])
    x=w*sin(a)
    u=abs(x+.003*sin(28*y))
    front=clip(2*cos(a),0,1)
    h=y-.004*sin(37*x)
    z=w*1.18*cos(a)-.033+.049*clip(-y*7,0,1)
    orbit=h-.026+.095*(u-.052)
    socket=g(u-.055,orbit,.039,.029)
    brow=g(u-.055,orbit-.034-.15*(u-.06),.048,.015)
    z+=front*(.013*brow-.044*socket+.015*g(u-.078,h+.014,.027,.022)
        -.022*g(u-.071,h+.062,.023,.045)+.012*g(x,h+.092,.048,.038)
        +.036*g(x,h-.004,.013,.06)+.045*g(x,h+.026,.015,.018)
        +.02*g(u-.017,h+.032,.011,.01)-.019*g(u-.011,h+.037,.005,.005)
        -.006*g(u-.024+.38*(h+.035),h+.06,.004,.026))
    mouth=np.sqrt(((x+.005*sin(y*28))/(.046+.07*(y+.117)))**2+((h+.115)/.062)**2)
    z+=front*(.015*exp(-((mouth-1.07)/.125)**2)-.084*clip((1-mouth)*3.8,0,1)
        +.032*g(x,h+.183,.05,.022)+.004*sin(470*h)*g(x,h-.086,.078,.017))
    dark=clip(.68*socket+.41*g(u-.072,h+.065,.036,.052)+.38*g(u-.044,orbit+.026,.035,.016),0,1)
    c=blend(color('c5b8a3'),'47383a',front*dark)
    c=blend(c,'503735',front*(exp(-((mouth-1.01)/.25)**2)+.62*g(x,h+.039,.023,.008)))
    for i in range(7):
        stripe=abs(u-.032-.007*i-.003*sin(63*h+4*i)-.001*sin(182*h))
        c=blend(c,'32272b',front*.78*g(stripe,orbit+.036,.002+.0015*(i%3),.035+.011*(i%4)))
    c=blend(c,'120f14',front*(g(u-.053,orbit,.038,.021)*2.1+clip((1.04-mouth)*10,0,1)+1.8*g(u-.012,h+.037,.006,.004)))
    c=blend(c,'151319',clip((abs(a)-.94)*2.5,0,1)+clip((y-.108-.01*sin(x*55))*28,0,1))
    grid(xyz(x,y,z),c,.28)
    for j in [-1,1]:
        t=np.linspace(-1.17,1.17,23)
        x=.044*sin(t)
        y=(-.113+j*.054*cos(t)+.004*sin(x*37))
        z=.095+.010*j-.019*sin(t)**2
        tube(xyz(x,y,z),.009,'4b2b26',.29,9)
    for s in [-1,1]:
        eye_y=.026+.003*s
        oval((s*.054,eye_y,.061),(.026,.014,.016),'161519',.69,22,12)
        oval((s*.052,eye_y+.001,.076),(.006,.0068,.003),'d1c9aa',.93,14)
        oval((s*.052,eye_y+.001,.0788),(.002,.003,.001),'241d1b',.69)
        oval((s*.051-.0025,eye_y+.004,.079),(.0014,.0016,.0008),'fff5da',1,8,5)
        # Irregular exposed enamel at both edges of the split.
        for i in range(4):
            x=s*(.006+i*.0115)
            h=-.063-i*i*.0024+rr(-.002,.002)+.004*sin(x*37)
            oval((x,h,.116-i*i*.0021),(.0063,rr(.011,.015),.006),'998266',.35,9,6)
            if i!=2:
                oval((x-.003,-.161+i*i*.002,.092-i*i*.001),(.0055,.012,.005),'72614e',.35,8,5)
    # Dark flax locks, each rooted along the part, flatten on the cheek
    # and peel off the shoulders. A few fine strands cross the eyes.
    for i in range(200):
        s=1 if i%2 else -1
        a=rr(.75,pi) if i>11 else rr(.28,.70)
        t=np.linspace(0,1,24)
        v=clip(t*2.4,0,1)
        angle=v*1.52
        d=rr(.13,.37)
        bend=clip((t-.41)*1.7,0,1)
        r=rr(.13,.146)*sin(angle)
        x=s*(r*sin(a)+.027*bend+.012*sin(9*t+i)*t)
        y=.19*cos(angle)-d*bend
        z=-.025+.177*sin(angle)*cos(a)+.032*bend+.013*sin(12*t+i*2)*t
        rad=rr(.001,.009) if i>11 else rr(.0006,.0013)
        tube(xyz(x,y,z),rad*(1-t**3)+.0002,['211e21','16161a','2c2929','39302d'][i%4],.58,4)
    save('skull')

def linen(profile,n,h,shade,kind,fray=0,side=0,center=0):
    a=np.linspace(-pi,pi,n+1)[None,:]
    v=np.linspace(0,1,h+1)[:,None]
    ys,rx,rz=V(profile).T
    y=ys[0]+v*(ys[-1]-ys[0])
    r=np.interp(y,ys,rx);d=np.interp(y,ys,rz)
    angle=a+.071*sin(5*y+a*4)+.15*y
    folds=.085*sin(13*angle)+.057*cos(23*angle-2*y)+.031*sin(39*angle+3*y)
    folds+=.047*cos(46*y+3*a)*np.sin(v*pi)**2
    dirt=.34*clip(-folds*7,0,1)+.15*(.5+.5*sin(7*a+y))
    c=blend(color(shade),'261f22',dirt)
    c=blend(c,'48302b',(.68+.22*cos(31*a))*clip(1.-v*4+folds,0,1))
    if fray:
        y=y+fray*(.3*sin(10*a)+.2*cos(19*a)+.33*sin(43*a)+.34*abs(sin(71*a)))*(1-v)**5
        c=blend(c,'613525',.77*exp(-((v-.087)/.006)**2))
    if kind<.2:
        c=blend(c,'472e2b',clip((.47+.32*sin(29*a)+.23*cos(43*a))*exp(-((v-.79)/.21)**2),0,1))
    x=r*sin(a)*(1+folds)+side
    z=d*cos(a)*(1+folds)+center
    grid(xyz(x,y,z),c,kind)

def figure():
    linen([(.09,.33,.217),(.43,.304,.199),(.84,.23,.173),(1.08,.171,.15),
        (1.28,.232,.168),(1.39,.284,.164),(1.435,.267,.158),(1.51,.108,.106),
        (1.6,.079,.086)],158,76,'b3ada0',.02,.15,center=-.036)
    linen([(1.29,.245,.19),(1.366,.324,.193),(1.42,.317,.18),(1.49,.167,.13),
        (1.57,.11,.109)],113,21,'8b897f',.09,.082,center=-.027)
    for i in range(25):
        a=rr(0,tau)
        t=np.linspace(0,1,14)
        r=.309-.092*t
        tube(xyz(r*sin(a)+.015*sin(6*t+i),rr(.003,.19)+t*.77,.213*cos(a)-.042),rr(.001,.004),'595147',.08,4)
    for s in [-1,1]:
        t=np.linspace(0,1,27)
        tube(xyz(.124*s*(1-t),1.45-.29*t,.134+.031*cos(4*t)),.014,'504842',.11,7)
    for j in range(6):
        oval((.012*sin(j),1.17-.069*j,.124),(.01,.01,.009),'514338',.37,8,5)
    save('shroud')
    # Sleeve pivots are scaled only along their longitudinal axis.
    linen([(-.57,.103,.106),(-.49,.109,.112),(-.38,.095,.105),(-.16,.127,.126),
           (.0,.117,.121),(.34,.138,.141),(.48,.108,.112),(.6,.059,.057),(.64,.003,.003)],
          48,25,'948579',.09,.024)
    save('sleeve')
    linen([(-.54,.068,.068),(-.5,.078,.073),(-.39,.057,.056),(-.31,.078,.072),
           (.05,.091,.089),(.38,.093,.091),(.6,.082,.083),(.65,.016,.012)],54,25,'b3a997',.09,.042)
    save('cuff')
    # Palm extends along +Z. Separate knuckles, curled distal joints and nails.
    oval((0,0,.046),(.054,.029,.087),'877461',.28,16,10)
    for i in range(5):
        x=(i-1.5)*.024 if i<4 else -.041
        length=[.157,.171,.165,.119,.115][i]
        base=V([x,.0,.099 if i<4 else .047])
        curl=V([.0,.0,-.004,-.012,-.03,-.048,-.07,-.1,-.121])*length/.17
        t=V([0,.13,.31,.41,.58,.66,.81,.93,1])
        path=base+xyz(x*t*(1.14 if i<4 else 1.57),curl,t*length)
        tube(path,V([.014,.015,.012,.014,.011,.011,.009,.007,.003]),'b3a292',.28,9)
        tube(path[-3:]+[0,.004,.006],[.007,.005,.0003],'3a302b',.43,6)
        tube([base+[0,.009,0],base*.7+[0,.02,0],V([x*.33,.022,.003])],[.008,.005,.002],'a79583',.28,6)
    save('fingers')
    linen([(-.34,.096,.075),(-.17,.131,.09),(.04,.11,.076),(.27,.142,.082),(.36,.064,.037)],56,27,'b3a997',.09,.047)
    save('winding')

def tree():
    # Relative to the existing forks in the six brick planters.
    for j in range(9):
        a=j*2.38
        tip=V([cos(a)*1.27,3.42+j*.327,-.161+sin(a)*1.487])
        for k in range(6):
            b=k*2.4+j*4
            end=tip+V([cos(b)*rr(.45,1.19),rr(.23,1.26),sin(b)*rr(.42,1.15)])
            mid=.5*(tip+end)+V([rr(-.16,.16),-.09,rr(-.22,.22)])
            tube([tip,mid,end],[.045,.029,.009],'503f36',0,5)
            for l in range(4):
                v=end+rr(-.47,.47,3)
                tube([mid,(mid+v)*.5+[0,.14,0],v],[.02,.013,.004],'625144',0,4)
                for q in range(4):
                    pos=v+rr(-.21,.21,3)
                    b=rr(0,tau)
                    x=V([cos(b),rr(-.22,.22),sin(b)])*rr(.24,.45)
                    y=V([-sin(b),rr(-1.5,1.5),cos(b)])*.27
                    grid(V([[pos-x-y,pos+x-y],[pos-x+y,pos+x+y]]),
                         ['718060','516755','4c684a','485641','8c874c'][rng.integers(5)],1,loop=False)
    save('crown')

if __name__=='__main__':
    bell()
    skull()
    figure()
    tree()
