"""The seventh school's roll-call automaton. Offline generator.
python -B tools/carve_monitor.py TEMP_DIR
godot --headless --script res://school/bake_doll.gd -- TEMP_DIR
"""
from yard_sculpt import V, xyz, norm, grid, tube, oval, color, blend, g, rr, parts, save
import numpy as np
from numpy import sin,cos,exp,clip,pi

# Integer joint id plus a fractional material tag packed in the scratch stream.
FIBRE,WOOD,BRASS,CHINA,LACQUER,GLASS,GLOW,INK=[i/10 for i in range(8)]
coat='253644'
soot='15141a'
coal='09090c'
iron='3a312d'
brass='b1834e'
pale='d5bc91'
red='a02317'

def form(profile,c,id,n=24,crease=0,x=0,z=0):
    a=np.linspace(0,2*pi,n+1)[None,:]
    y,r,d=V(profile).T[:,:,None]
    k=1+crease*(.53*sin(8*a+2*y)+.27*cos(17*a+9*y)+.22*cos(59*y-4*a))
    grid(xyz(k*sin(a)*r+x,y,k*cos(a)*d+z),c,id)

def pin(x,y,z,r,id,axis=0):
    u=V([x,y,z])
    v=np.eye(3)[axis]*np.sign(u[axis] or 1)
    tube([u-v*.009,u+v*.006,u+v*.011],[r,r,r*.82],brass,id+BRASS,14)
    oval(u+v*.008,[r*.57]*3,iron,id+BRASS,9,6)

def head():
    # A hollow porcelain brow with a saw-cut underside. The hinged U-shaped
    # chin below it travels on two dark rails. No solid cranium inside the gape.
    a=np.linspace(-pi,pi,113)[None,:]
    a=a*.62+a**3*.38/pi**2
    t=np.linspace(0,1,69)[:,None]
    y=1.642+.352*t+.028*clip(cos(a),0,1)**5*(1-t)**8
    keys=[1.642,1.676,1.719,1.77,1.866,1.924,1.97,1.994]
    r=np.interp(y,keys,[.134,.148,.166,.17,.166,.145,.102,.002])
    d=np.interp(y,keys,[.122,.157,.168,.166,.166,.141,.086,.002])
    x=sin(a)*r
    u=abs(x)
    eye=y-1.774+.006*sin(x*32)
    socket=np.sqrt(((u-.074)/.047)**2+(eye/.035)**2)
    front=clip(cos(a)*1.85,0,1)
    z=cos(a)*d+.016+front*(
        -.057*exp(-(socket/.95)**4)+.009*exp(-((socket-1.18)/.19)**2)
        +.019*g(u-.079,eye-.046,.051,.019)+.018*g(u-.093,eye+.053,.028,.024)
        +.041*g(x,y-1.741,.016,.047)+.028*g(x,y-1.724,.024,.014)
        -.016*g(u-.012,y-1.716,.006,.005)-.013*g(u-.108,y-1.676,.028,.018))
    c=blend(color('ddcca9'),'23171a',front*(1.4*exp(-(socket/1.14)**3)+g(u-.012,y-1.716,.008,.005)))
    c=blend(c,'8d3930',front*(.66*g(u-.103,y-1.715,.025,.021)+.94*g(x,y-1.668,.094,.009)))
    c=blend(c,'3b221b',front*exp(-((u-.068)/.05)**4)*g(0,y-1.829+.17*(u-.062),1,.004))
    for i in range(5):
        trace=g(u-.048-i*.01+.002*sin(155*y+i),eye+.065,.002+i*.00064,.041+.008*(i%3))
        c=blend(c,'42211c',front*trace*.85)
    grid(xyz(x,y,z),c,1+CHINA)
    x_grid=x
    for s in [-1,1]:
        x=s*.074
        h=1.774-.006*s
        oval((x,h,.139),(.044,.034,.034),coal,1+GLASS,24,14)
        oval((x,h,.17),(.010,.009,.006),'ead7ac',1+GLOW,16)
        oval((x,h,.176),(.0065,.006,.003),'140e0e',1+GLASS)
        oval((x-.005,h+.006,.18),(.0029,.0031,.0016),'fff6d1',1+GLOW)
        pin(s*.167,1.756,.019,.046,1)
        for i in range(4):
            u=.016+.039*i
            pin(s*u,1.847-.012*i,.173-.41*u,.008,1,2)
        # Triangular chips and hairline fissures branching from the eye screws.
        for j in range(3):
            a0=s*(.107+.01*j)
            y0=1.76-.025*j
            line=[]
            for i in range(8):
                xx=a0-.004*s*i+rr(-.003,.003)
                yy=y0-.008*i
                idx=np.argmin(((x_grid-xx)**2+(y-yy)**2)+(cos(a)<0))
                line.append([xx,yy,z.flat[idx]+.001])
            tube(line,np.linspace(.002,.00035,8),'301f18',1+INK,4)
    # Joint 6 stretches a recessed throat. Individual teeth belong to the
    # rigid upper and lower jaws. Pins and tendons are visible from the side.
    form([(1.611,.069,.046),(1.636,.114,.053),(1.657,.121,.052),(1.68,.115,.049)],
         '110b0d',6+INK,36,z=.044)
    # Ribbed bellows with a brass tongue struck by two offset springs.
    for i in range(9):
        h=1.621+i*.0059
        a=np.linspace(-1.31,1.31,24)
        tube(xyz(.105*sin(a),h+.0018*cos(a*2),.055+.056*cos(a)),
             .0017,'624030' if i%3==0 else '402920',6+BRASS,5)
    for s in [-1,1]:
        a=np.linspace(0,pi*16,97)
        tube(xyz(s*.074+.007*cos(a),1.619+.051*a/(pi*16),.115+.007*sin(a)),
             .0016,'997147',6+BRASS,5)
        tube([(s*.032,1.671,.118),(s*.027,1.659,.117),(s*.019,1.653,.116)],
             [.008,.008,.004],'5d3d2c',1+BRASS,7)
    for h in [1.659,1.627]:
        a=np.linspace(-1.3,1.3,21)
        tube(xyz(.105*sin(a),h,.061+.066*cos(a)),.006,'381f19',6+WOOD,8)
    form([(1.535,.001,.002),(1.542,.045,.04),(1.555,.083,.062),
          (1.579,.111,.089),(1.607,.128,.106),(1.622,.128,.114),
          (1.628,.124,.108),(1.631,.108,.091),(1.622,.087,.054),(1.604,.002,.004)],
         'c8ae86',7+CHINA,52,z=.053)
    for s in [-1,1]:
        for j in range(5):
            x=s*(.01+.019*j)
            zt=.176-.047*(x/.098)**2
            h=rr(.015,.032)
            tube([(x,1.676,zt-.009),(x,1.664,zt),(x,1.674-h,zt+.002)],
                 [.01,.009,.004],pale,1+CHINA,8)
            tube([(x,1.618,zt-.023),(x,1.635,zt-.013),(x,1.641+rr(0,.01),zt-.012)],
                 [.009,.008,.005],'c4aa7a',7+CHINA,8)
        tube([(s*.146,1.622,.023),(s*.15,1.68,.021)],[.014,.015],brass,6+BRASS)
        pin(s*.131,1.604,.048,.024,7)
        for i in range(3):
            tube([(s*(.102+.009*i),1.621,.101-i*.012),(s*(.102+.009*i),1.668,.118-i*.011)],
                .0022,'895541',6+WOOD,5)
    # Black lacquer wig carved into hard ridges and asymmetric blunt bangs.
    a=np.linspace(-pi,pi,137)[None,:]
    t=np.linspace(0,1,20)[:,None]
    end=1.565+.304*clip((cos(a)-.38)*2.6,0,1)+.011*cos(17*a)+.015*sin(6*a)
    y=end+(2.035-end)*t
    r=np.sqrt(clip(1-(clip(y-1.849,0,None)/.186)**2,.0001,1))
    fluting=.007*cos(29*a+3*y)+.003*cos(57*a+3*y)
    grid(xyz((.193+fluting)*sin(a)*r,y,(.203+fluting)*cos(a)*r-.004),'221c1d',1+LACQUER)
    for s in [-1,1]:
        for j in range(9):
            a=1.114+.081*j
            t=np.linspace(0,1,11)
            tube(xyz(s*(.157+.023*t+.01*cos(4*t))*sin(a),1.918-t*(.34+.042*cos(j)),.201*cos(a)-.041*t),
                 .019*(1-.48*t),'302124' if j%3 else '19171b',1+LACQUER,6)

def body():
    form([(.714,.224,.144),(.73,.231,.151),(.745,.234,.158),(.778,.226,.148),
          (.835,.236,.152),(.95,.2,.153),(1.07,.209,.14),(1.222,.24,.172),
          (1.316,.23,.144),(1.37,.144,.113),(1.39,.102,.09)],coat,FIBRE,53,.071)
    form([(.732,.233,.16),(.754,.232,.157)],'7e8f83',FIBRE,44,.058)
    tube([(0,1.32,0),(0,1.58,.015),(0,1.7,.031)],[.091,.064,.057],'775339',WOOD,16)
    for j in range(5):
        y=1.397+j*.038
        tube([(0,y,.011),(0,y+.013,.011)],[.078,.075],iron if j%2 else brass,BRASS,20)
    for j in range(6):
        y=.805+.081*j
        oval((.006,y,.16),(.012,.012,.007),brass,BRASS)
    tube([(-.015,.765,.15),(-.015,.94,.159),(-.014,1.12,.151),(-.015,1.29,.167)],.005,'687477',FIBRE,6)
    for side in [-1,1]:
        tube([(.02*side,1.284,.184),(.105*side,1.355,.101),(.139*side,1.364,-.021),
              (.04*side,1.373,-.097),(0,1.375,-.1)],[.019,.051,.036,.026,.03],pale,FIBRE,9)
        t=np.linspace(0,1,9)[:,None]
        u=np.linspace(-1,1,7)[None,:]
        grid(xyz(side*(.012+.124*t+.024*sin(t*4.1)+u*.035*(1-t**2)),1.283-t*(.227+.052*side),
             .199+.022*sin(6*t)+.007*sin(4*u+t)),red,FIBRE,loop=False)
        tube([(.009*side,1.285,.192),(.116*side,1.348,.127),(.136*side,1.37,.01)],
             [.016,.028,.023],red,FIBRE,10)
    oval((.004,1.289,.194),(.041,.041,.029),'af3122',FIBRE)
    # Name patch stitched to the left breast.
    oval((-.144,1.194,.136),(.046,.047,.009),'b29363',BRASS)
    oval((-.144,1.194,.142),(.037,.037,.006),'333e42',FIBRE)
    tube([(-.161,1.21,.151),(-.135,1.21,.151),(-.149,1.172,.151)],.004,'d7c289',CHINA,5)

def limbs(s):
    arm=2 if s<0 else 3
    leg=arm+2
    wrist=arm+6
    shin=leg+6
    x=.271*s
    oval((s*.247,1.292,0),(.092,.094,.088),'845431',arm+WOOD,14)
    pin(s*.328,1.29,.003,.042,arm)
    form([(.946,.081,.078),(.979,.078,.079),(1.034,.083,.096),(1.121,.085,.108),
          (1.198,.106,.115),(1.25,.11,.106),(1.296,.074,.072)],coat,arm+FIBRE,28,.09,x)
    for y in [.961,.998]:
        form([(y,.084,.086),(y+.016,.084,.09)],'adad94',arm+FIBRE,22,.026,x)
    oval((x,.922,0),(.072,.071,.069),'916541',wrist+WOOD)
    pin(s*.339,.919,0,.032,wrist)
    form([(.468,.039,.041),(.519,.042,.045),(.632,.05,.051),(.809,.063,.063),
          (.85,.062,.059),(.863,.046,.049),(.921,.043,.041)],'ae7b52',wrist+WOOD,18,x=x)
    for y,r in [(.495,.049),(.536,.049),(.834,.067),(.857,.062)]:
        tube([(x,y,0),(x,y+.019,0)],r,iron if y<.51 else brass,wrist+BRASS,16)
    oval((x,.454,.002),(.046,.043,.044),'594331',wrist+WOOD)
    oval((x,.396,.01),(.072,.082,.041),pale,wrist+CHINA)
    pin(x,.403,.043,.016,wrist,2)
    for i in range(5):
        u=.032*(i-1.5) if i<4 else -.069
        y=.353 if i<4 else .407
        l=[.17,.201,.195,.149,.126][i]
        p=V([[x+s*u,y,.01],[x+s*u*1.37,y-.46*l,.031],
             [x+s*u*1.69,y-.82*l,.077],[x+s*u*1.57,y-l,.125]])
        tube(p,[.014,.012,.011,.004],pale,wrist+CHINA,8)
        for j in [1,2]:oval(p[j],[.014]*3,'765334',wrist+WOOD,7,4)
    x=.118*s
    form([(.475,.087,.085),(.531,.093,.096),(.644,.109,.101),(.739,.104,.105),(.801,.079,.08)],
         '23252c',leg+FIBRE,23,.065,x)
    oval((x,.439,.001),(.074,.08,.079),'916843',shin+WOOD)
    pin(s*.182,.437,0,.034,shin)
    tube([(x,.093,.0),(x,.253,0),(x,.386,0),(x,.439,0)],
         [.043,.052,.067,.038],'976140',shin+WOOD,16)
    for y in [.129,.245,.36]:
        tube([(x,y,0),(x,y+.023,0)],.064,iron,shin+BRASS,12)
    oval((x,.084,.049),(.087,.082,.164),'211e1d',shin+LACQUER,18)
    form([(.009,.075,.149),(.026,.088,.166),(.047,.087,.168)],iron,shin+BRASS,17,x=x,z=.049)
    for i in range(4):
        tube([(x-.042,.142-i*.006,.042+i*.024),(x+.044,.142-i*.006,.042+i*.024)],.004,'817465',shin+FIBRE,5)

def toy():
    oval((0,1.751,0),(.319,.264,.23),'e4a65b',1,28,16)
    oval((0,1.666,.154),(.22,.112,.102),'fff2cf',1,22)
    oval((0,1.7,.247),(.037,.023,.017),'693f2c',1+GLASS)
    oval((0,1.053,.0),(.316,.417,.235),'428681',0,24,14)
    oval((0,1.029,.153),(.214,.298,.104),'fbecc6',0,22,14)
    oval((0,1.38,0),(.304,.082,.264),'ed9353',0,24)
    for s in [-1,1]:
        line=np.linspace(0,1,8)
        tube(xyz(s*.046*line,1.657-.008*sin(pi*line)+.009*line,.257-.008*line),.0038,'673827',1,6)
        oval((s*.062,1.343,.273),(.065,.053,.036),'ffb855',0)
    oval((0,1.343,.295),(.034,.036,.02),'f5cc7f',0)
    for i,s in enumerate([-1,1]):
        oval((s*.211,1.926,-.027),(.134,.14,.089),'d79047',1,18,12)
        oval((s*.211,1.936,.031),(.081,.081,.048),'fedca3',1)
        oval((s*.127,1.779,.213),(.029,.046,.021),'4e352d',1+GLASS)
        oval((s*.127-.007,1.799,.235),(.008,.009,.005),'fff5dd',1+GLOW)
        oval((s*.208,1.699,.165),(.052,.025,.021),'e88366',1)
        oval((s*.305,1.103,0),(.124,.262,.137),'529b91',i+2)
        oval((s*.29,.739,.0),(.096,.243,.108),'edb76c',i+8)
        oval((s*.29,.512,0),(.132,.142,.13),'ffdeb2',i+8)
        oval((s*.132,.598,.0),(.134,.246,.145),'5e9895',i+4)
        oval((s*.135,.282,.0),(.118,.207,.126),'f4bf75',i+10)
        oval((s*.146,.109,.049),(.133,.107,.207),'ef925f',i+10)

if __name__=='__main__':
    head()
    body()
    limbs(-1)
    limbs(1)
    save('monitor')
    toy()
    save('felt')
