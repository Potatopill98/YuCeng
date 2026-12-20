"""Metres, +Z faces player. Run with a scratch directory, then pack_actors.gd.
Mesh alpha in tenths selects the surface response, never opacity.
"""
import numpy as np
from numpy import pi, sin, cos, exp, clip
from yard_sculpt import V, grid, xyz, oval, tube, lathe, save, rr, color, tau


def punch():
    # Broken porcelain above the perforation. The two blind wells are recessed
    # into the shell, with a separate wet cornea and pin light in each.
    a=np.linspace(-pi,pi,105)[None,:]
    t=np.linspace(0,1,34)[:,None]
    w=np.sqrt(1-.85*t*t)
    x=.23*w*sin(a)
    y=-.036+.233*t+.009*sin(4*a)*(1-t)+.007*cos(19*a)*(1-t)**6
    z=.218*w*cos(a)
    u=abs(x)
    def pit(dx,dy,rx,ry):
        return exp(-((u-dx)/rx)**2-((y-dy)/ry)**2)
    eye=pit(.092,.056,.063,.051)
    z+=clip(cos(a)*3,0,1)*(-.081*eye+.02*pit(.098,.111,.102,.019)
        +.023*pit(0,.018,.026,.057)+.016*pit(.155,.002,.049,.034))
    ash=clip(1.12-eye*1.7-.38*t-.12*sin(109*x+13*y)**6-.26*(1-t)**7,.085,1)
    grid(xyz(x,y,z),color('e9dbb9')*ash[...,None],.1)
    for s in [-1,1]:
        oval((s*.09,.052,.143),(.068,.055,.042),'120908',.2,26,16)
        oval((s*.087,.05,.184),(.009,.009,.004),'d45e32',.3)
        oval((s*.087,.05,.188),(.0036,.005,.002),'fff1bd',.3)
        for j in range(3):
            q=np.linspace(-.21,pi+.19,23)
            tube(xyz(s*(.093+(.068+j*.004)*cos(q)),.051+(.051+j*.003)*sin(q),
                     .162-.034*cos(q)+.008*sin(q)+.002*j),.002,'614236' if j%2 else '392123',.1,5)
    # A recessed funnel with a scalloped gum ridge, rim wires and chin.
    a=np.linspace(0,tau,113)[None,:]
    r,depth=V([(.001,.109),(.39,.125),(.63,.146),(.81,.169),(.86,.197),
               (.91,.215),(.946,.222),(.96,.216),(.99,.229),(1.01,.231),
               (1.034,.219),(1.066,.222),(1.14,.184),(1.21,.105),(1.22,.0)]).T[:,:,None]
    sw=sin(a);cw=cos(a)
    x=.177*r*sw*(1+.105*cw)
    y=-.182+.158*r*cw+(.025*sw*sw+.006*sin(3*a))*r
    z=depth-.09*x*x/.032+.005*cos(a*32)*r**4+.008*cw*r
    colors=['020101','050103','0d0305','28080a','511315','941f17','601419','280708','b64a36','481213','2c100e','be956a','987253','351916','150e0c']
    grid(xyz(x,y,z),V([color(c) for c in colors])[:,None,:],.4)
    for s in [-1,1]:
        # Each tooth bends inwards. Inner row sits in shadow behind the incisors.
        for row in range(2):
            for i in range(-10,11):
                f=(i+.43*row)/11
                top=np.sqrt(max(0,1-f*f))*s
                x=.16*f*(1+.105*top)
                y=-.182+.143*top+.025*f*f+.006*sin(3*np.arctan2(f,top))
                z=.215-.09*x*x/.032+.008*top-row*.029
                l=rr(.042,.079)*(.83 if s<0 else 1.)*(1.-.4*f*f)
                if abs(i)==6 and not row:l*=1.48
                p=V([0,.2,.56,.86,1.])[:,None]
                w=V([.007,.0088,.007,.004, .0004])[:,None]*rr(.8,1.24)
                a=np.linspace(0,tau,9)[None,:]
                enamel=V([color(c) for c in ['54301c','97683e','ead08e','ffebbc','c69863']])[:,None,:]
                grid(xyz(x+w*sin(a)-p*(.019*f+rr(-.007,.007)),
                         y-l*s*p,z+w*cos(a)+.011*sin(p*pi)-p*p*.009),enamel*(1-.38*row),.5,flip=s>0)
        for j in range(6):
            x=s*(.142+j*.009)
            tube([(x,-.028,.19-j*.009),(x-.012*s,-.117,.193-j*.008),
                  (x+.002*s,-.187,.182-j*.009),(x*.88,-.277,.177-j*.009)],
                 [.004,.0018,.001,.0035],'a17857' if j%2 else '6d221a',.4,5)
        for j in range(7):
            x=s*(.014+j*.026)
            z=.235-.087*x*x/.032
            y=-.015+.009*sin(x*82)
            tube([(x,y,z-.025),(x,y,z+.01),(x+s*.008,y-.007,z+.009),(x+s*.007,y-rr(.018,.045),z)],
                 .0027,'b89b66',.6,6)
    save('maw')
    # Double braid with twist and studs on the 04 peak.
    for j in range(3):
        a=np.linspace(-1.37,1.37,109)
        tube(xyz(.255*sin(a),.011-.042*cos(a)+.004*sin(87*a+tau*j/3),
                 .255*cos(a)+.004*cos(87*a+tau*j/3)),.004,'b98a42' if j else 'e9cd86',.6,5)
    for s in [-1,1]:
        oval((s*.249,.003,.056),(.011,.022,.022),'ddac63',.6)
    lathe([(.10,.315),(.105,.318),(.11,.316)],'b79152',.6)
    save('braid')
    # Unit IK sleeve. The cuff is rigid across its width while the creases
    # bunch near the elbow; each link supplies length and diameter.
    a=np.linspace(0,tau,29)[None,:]
    t=np.linspace(-.49,.47,35)[:,None]
    end=clip((.42-t)*14,.0,1.)*clip((.49+t)*16,.04,1.)
    seam=cos(8*a+2*t)
    fold=cos(59*t+1.62*sin(a*3+8*t)+cos(2*a))
    r=(.514-.127*t+.033*seam+.049*fold*(.67-t))*end
    grid(xyz(r*sin(a),t,r*cos(a)),color('283536')*(.94+.12*seam+.21*fold)[...,None])
    lathe([(.301,.414),(.316,.523),(.342,.532),(.401,.536),(.421,.508),(.425,.04)],
          '141e22',0,28)
    for y in [.335,.367]:
        lathe([(y,.529),(y+.003,.54),(y+.012,.54),(y+.014,.53)],'b79457',.6,28)
    save('sleeve')


def hand(station):
    # One local hand, mirrored on the other wrist. Garage hands point down.
    d=1 if station else -1
    skin='aa9174' if station else '897d68'
    oval((0,d*.008,0),(.071,.092,.042),skin,.7,18,12)
    for j in range(5):
        f=(j-2.45)/1.65
        thumb=j==0
        l=(.181 if station else .132)*(1-.23*abs(f))
        if thumb:l*=.78
        root=V([.049*f,d*(.041 if not thumb else .006),.008])
        tip=V([.042*f,d*l,.049])
        points=V([root+tip*p+[0,0,.036*p**3] for p in [0,.2,.47,.61,.92,1.]])
        tube(points,[.021,.019,.013,.015,.012,.009],skin,.7,9)
        tube([root+[0,-.095*d,-.022],root+[0,0,-.023],points[2]-[0,0,.013]],
             [.004,.006,.002],'736052',.7)
        for k in (1,3):
            oval(points[k],(.017,.022,.016),'765443',.7,9,6)
        nail=points[-1]
        tube([nail-[0,.019*d,.017],nail+[0,.005*d,-.007],nail+[0,.024*d,.016],
              nail+[0,.023*d,.052 if station else .031]],
             [.009,.012,.006,.0006],'392217',.6)
    save('claw' if station else 'palm')

def soaked():
    # Strips over the crown divide at the temples into individual wet cords.
    a=np.linspace(-pi,pi,81)[None,:]
    t=np.linspace(.01,1,16)[:,None]
    phi=t*(1.64-.75*cos(a)+.053*sin(a*13))
    grid(xyz(.217*sin(phi)*sin(a),.303*cos(phi),.209*sin(phi)*cos(a)),
         '0e1111',.8,flip=True)
    for s in [-1,1]:
        for j in range(43):
            a=.74+(j/43)**1.34*2.48+rr(-.05,.05)
            l=rr(.25,.56)
            w=rr(.004,.021)
            phase=rr(0,tau)
            t=np.linspace(.03,pi/2,11)
            theta=a+(.28+.11*sin(a*5))*cos(t*1.8+.95)
            base=xyz(s*.226*sin(t)*sin(theta),.31*cos(t),.216*sin(t)*cos(theta))
            q=np.linspace(.06,1,11)
            end=base[-1]+xyz(s*(.004+.024*sin(q*4+phase))*q,
                             -l*q,.03*q+.023*q*sin(4*q+phase))
            path=np.concatenate([base,end])
            c=['181919','242520','141918','101514'][j%4]
            r=w*np.r_[np.linspace(.26,1.,11),1.06-q**1.25]
            tube(path,r,c,.8,6)
            if j%3==0:
                tube(path+xyz(s*r*.68,0,r*.60),r*.21,'443e36',.8,5)
        for j in range(6):
            p=rr(.32,.82)
            t=np.linspace(.03,1,18)
            path=xyz(s*(.148*t**p+.035*t*t)+.022*sin(7*t+j)*(1.-t),
                     .301-rr(.24,.45)*t,.222*sin(t*1.56)**.42+.016)
            tube(path,.0006+(.004+j*.00068)*(1-t),'161513',.8,5)
    save('locks')


def lantern():
    # A stepped reflector, rolled bezel, guard screws and lens in the -Y axis.
    lathe([(-.228,.089),(-.237,.106),(-.239,.112),(-.233,.119),
           (-.221,.121),(-.215,.114),(-.164,.155),(-.141,.151)],'342d24',.6)
    lathe([(-.244,.089),(-.246,.096),(-.242,.103),(-.237,.104),(-.236,.11)],
          'cf9754',.6)
    lathe([(-.259,.0001),(-.258,.022),(-.255,.044),(-.251,.066),(-.243,.091)],
          'efab45',.9)
    for j in range(16):
        a=j*tau/16
        oval((.111*sin(a),-.24,.111*cos(a)),(.005,.004,.005),'ecc778',.6,8,5)
        path=xyz(sin(a)*V([.12,.139,.167]),[-.226,-.184,-.121],
                 cos(a)*V([.12,.139,.167]))
        tube(path,.004,'b78143',.6,6)
    for j in range(28):
        a=j*tau/28
        tube([(.114*sin(a),.065,.114*cos(a)),(.113*sin(a),.087,.113*cos(a))],
             .007,'251d14',.6,6)
    lathe([(-.081,.239),(-.077,.241),(-.074,.239)],'cd9e63',.6)
    save('optic')


if __name__ == '__main__':
    punch()
    hand(True)
    hand(False)
    soaked()
    lantern()
