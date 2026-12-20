"""Offline, deterministic scene + original Foley bake for the sixth bell.

No external packages or downloaded assets. Run directly with Python 3.
Godot consumes only dusk.bin: immutable transforms grouped by space, packed
linear pigments / finish index, simple collider extents, and mono PCM.
"""
from math import sin,cos,pi,sqrt,exp,radians,tau
from pathlib import Path
from array import array
from struct import pack
from random import Random
import sys

seed=Random(1800047)
rr=seed.uniform
batches={}
walls=[]
region=0
BRICK,TILE,STONE,METAL,WOOD,GLASS,PAINT,LIT,LEAF=range(9)
IRON='384346'; BLUE='31545b'; TEAL='46736d'; BONE='ded1ac'; SOOT='252a2e'; BRASS='bb844b'
PLASTER='c1ad8d'; CEMENT='8c8b80'; GLASSBLUE='394e60'; RED='ac4834'; GRAY='77807e'
RUST='794338'; GOLD='dda86a'
def color(s):
    def tolinear(c):
        q=c/255
        return q/12.92 if q<.04045 else ((q+.055)/1.055)**2.4
    return [tolinear(v) for v in bytes.fromhex(s)]
def add(m,p,u,v,w,c,k):
    data=batches.setdefault((region,m),array('f'))
    for i in range(3): data.extend((u[i],v[i],w[i],p[i]))
    data.extend((*color(c),float(k)))
def global_pos(p):
    x,y,z=p
    return (ox+co*x+si*z,y,oz-si*x+co*z)
def anchor(x=0,z=0,a=0,zone=0):
    global ox,oz,co,si,region
    ox,oz,co,si,region=x,z,cos(a),sin(a),zone
def rot(v):
    x,y,z=v
    return co*x+si*z,y,-si*x+co*z
def geo(m,p,size,c,k=STONE,a=0,tilt=0,solid=False):
    x,y,z=size
    u=rot((x*cos(a)*cos(tilt),x*sin(tilt),-x*sin(a)*cos(tilt)))
    v=rot((-y*cos(a)*sin(tilt),y*cos(tilt),y*sin(a)*sin(tilt)))
    w=rot((z*sin(a),0,z*cos(a)))
    p=global_pos(p)
    add(m,p,u,v,w,c,k)
    if solid: walls.append((*p,*(abs(u[i])+abs(v[i])+abs(w[i]) for i in range(3))))
def b(x,y,z,w,h,d,c,k=STONE,a=0,tilt=0,solid=False):
    geo(0,(x,y,z),(w,h,d),c,k,a,tilt,solid)
def cyl(x,y,z,w,h,c,k=METAL):
    geo(1,(x,y,z),(w,h,w),c,k)
def orb(x,y,z,w,h,d,c,k=STONE,tilt=0):
    geo(2,(x,y,z),(w,h,d),c,k,0,tilt)
def cross(a,b):
    x,y,z=a;r,s,t=b
    return y*t-z*s,z*r-x*t,x*s-y*r
def scale_to(v,n):
    q=n/max(.0001,sqrt(sum(x*x for x in v)))
    return tuple(x*q for x in v)
def rod(x,y,z,X,Y,Z,d,c=IRON,k=METAL,kind=0):
    # Right-handed basis with unit local Y along the rod, useful for
    # diagonal cap rails and power cables with gravity arcs.
    v=rot((X-x,Y-y,Z-z))
    u=scale_to(cross(v,(0,0,1) if abs(v[2])<.9*sqrt(sum(c*c for c in v)) else (1,0,0)),d)
    w=scale_to(cross(u,v),d)
    add(kind,global_pos(((x+X)*.5,(y+Y)*.5,(z+Z)*.5)),u,v,w,c,k)
def wire(x,y,z,X,Y,Z,sag=.3,d=.018,n=9,c=SOOT):
    def at(a): return x+(X-x)*a,y+(Y-y)*a-sag*4*a*(1-a),z+(Z-z)*a
    for i in range(n): rod(*at(i/n),*at((i+1)/n),d,c)
def pot(x,y,z,s=1.,flower=False):
    cyl(x,y+.108*s,z,.35*s,.216*s,seed.choice([RUST,BLUE,RED]),STONE)
    cyl(x,y+.217*s,z,.395*s,.044*s,'b87b60',STONE)
    cyl(x,y+.236*s,z,.33*s,.014*s,SOOT,STONE)
    for j in range(5):
        a=2*pi*j/5
        dx=.24*s*cos(a);dz=.18*s*sin(a);dy=rr(.18,.43)*s
        rod(x,y+.2*s,z,x+dx,y+.2*s+dy,z+dz,.024*s,'4e653a',LEAF)
        orb(x+dx,y+.23*s+dy,z+dz,.11*s,.257*s,.077*s,seed.choice(['46694c','687e45','87944e']),LEAF,-cos(a)*.87)
        if flower and j%2: orb(x+dx,y+.35*s+dy,z+dz,.145*s,.128*s,.13*s,'db5843',PAINT)
def window(x,y,w=1.8,h=1.48,feature=False,dark=False):
    z=.072
    b(x,y,.02,w+.21,h+.19,.09,SOOT,METAL)
    if not feature:
        tint=seed.choice(['405262','2a3540','445b61','213339','525858']) if not dark else '192733'
        b(x,y,z,w,h,.036,tint,GLASS)
        if not dark and rr(0,1)<.22:
            b(x-w*.23,y+.034,.102,w*.47,h-.08,.018,'7e593d',PAINT)
    for i in (-1,1):
        b(x+i*w*.5,y,.13,.069,h+.08,.104,GRAY,METAL)
        b(x,y+i*h*.5,.135,w+.064,.065,.109,GRAY,METAL)
    b(x,y,.133,.062,h,.079,BONE,PAINT)
    b(x,y+h*.21,.134,w,.037,.061,BONE,PAINT)
    b(x,y-h*.5-.138,.18,w+.29,.113,.43,CEMENT)
    if not feature and rr(0,1)<.45:
        b(x,y+.17,.203,w+.26,.043,.49,TEAL,METAL)
        for i in (-1,1): rod(x+i*w*.45,y+.205,.444,x+i*w*.45,y+.52,.1,.028,IRON)
def balcony(x,y,w,awning=False):
    b(x,y,.43,w,.16,.9,CEMENT)
    b(x,y-.076,.898,w,.092,.031,SOOT,METAL)
    b(x,y+.88,.83,w,.047,.067,IRON,METAL)
    b(x,y+.38,.83,w,.025,.042,TEAL,METAL)
    for j in range(12):
        b(x+w*(j/11-.5),y+.45,.83,.027,.89,.027,IRON,METAL)
    for s in [-1,1]: b(x+s*w*.49,y+.88,.464,.043,.046,.79,IRON,METAL)
    if awning:
        for j in range(7): b(x+w*(j/7-.429),y+2.16,.612,w/7+.005,.092,1.21,RED if j%2 else BONE,PAINT)
        for s in [-1,1]: rod(x+s*w*.47,y+2.13,1.16,x+s*w*.47,y+1.52,.094,.035,IRON)
def condenser(x,y):
    b(x,y,.33,1.1,.635,.55,'b0b2a1',PAINT)
    for i in range(7): b(x-.354,y-.223+i*.069,.626,.263,.039,.035,IRON,METAL)
    orb(x+.197,y,.62,.5,.5,.065,SOOT,METAL)
    for i in range(9):
        b(x+.197,y-.19+i*.049,.655,.492,.014,.012,GRAY,METAL)
    rod(x+.428,y-.28,.296,x+.7,y-.77,.223,.042,BONE,PAINT)
def facade(x,z,a,width,floors,zone,north=False):
    anchor(x,z,a,zone)
    roof=3.4+floors*2.92
    b(0,roof*.5,-.445,width,roof,.89,PLASTER,BRICK,solid=True)
    b(0,.78,.013,width,1.56,.05,TEAL,PAINT)
    b(0,.115,.028,width,.23,.132,IRON)
    b(0,1.52,.032,width,.092,.09,'24464b',PAINT)
    for j in range(floors+1):
        b(0,3.287+j*2.92,.045,width+.056,.167,.21,'b4a38d')
        b(0,3.2+j*2.92,.031,width,.052,.112,'554d48')
    b(0,roof+.29,-.23,width,.58,.46,CEMENT)
    b(0,roof+.615,-.229,width+.11,.094,.63,'907867')
    for xx in [-width*.48,width*.48]:
        rod(xx,.15,.194,xx,roof+.186,.194,.13,GRAY,METAL,1)
        for j in range(floors+1):
            b(xx,1.82+j*2.92,.196,.187,.086,.163,SOOT,METAL)
        b(xx,.26,.341,.132,.146,.38,GRAY,METAL)
    n=3 if north else int(width/3.2)
    dx=(width-1.15)/n
    for j in range(n):
        xx=dx*(j-(n-1)*.5)
        if not north or j!=1:
            window(xx,1.916,1.72,1.23,False,True)
            for k in range(-3,4): b(xx+k*.233,1.91,.28,.027,1.39,.033,IRON,METAL)
        for f in range(floors):
            yy=4.74+f*2.92
            special=north and j==1 and f==0
            window(xx,yy,2.11 if special else 1.76,1.62 if special else 1.45,special,north and j==1)
            if special or (north and j==1): continue
            if (j+zone+f)%4==0:
                balcony(xx,yy-.96,min(dx-.2,2.52),(j+f)%2==0)
                if f==0: pot(xx+.45,yy-.879,.572,.92,True)
            elif (j+zone+f)%5==2: condenser(xx+.445,yy-1.289)
    for j in range(2):
        x0=(j-.5)*width*.66
        b(x0,roof+1.04,-.72,.087,2.13,.087,IRON,METAL)
        for h in [.43,.79,1.43]: b(x0,roof+h,-.72,1.06,.031,.042,IRON,METAL)
    if not north: return
    # Deep recessed shadow between the numbered doors. The physical edge
    # stays just behind the E target; no side can bypass the team check.
    b(0,1.49,.052,3.85,2.95,.09,'152130',METAL)
    b(0,1.32,.174,3.18,2.64,.128,'1a302e',WOOD)
    for s in [-1,1]:
        b(s*1.89,1.45,.309,.22,2.9,.68,'8a8e80')
        b(s*1.665,1.34,.25,.095,2.68,.414,'425757',METAL)
        b(s*.818,1.28,.29,1.557,2.55,.069,'254448',PAINT)
        b(s*.822,1.809,.343,1.339,1.132,.046,'17272d',GLASS)
        for i in range(5): b(s*(.24+.285*i),1.832,.381,.028,1.154,.039,IRON,METAL)
        for h in (.32,.895,1.22,1.85,2.442): b(s*.822,h,.384,1.398,.041,.049,'456562',PAINT)
        b(s*.142,1.087,.43,.041,.46,.103,'b0956c',METAL)
    b(0,2.83,.427,4.26,.203,1.21,CEMENT)
    b(0,2.713,.6,.72,.052,.17,'fdc168',LIT)
    b(0,3.14,.197,3.37,.47,.137,'193538',PAINT)
    for h in (2.929,3.351): b(0,h,.277,3.314,.022,.025,BONE,PAINT)
    for s in [-1,1]:
        b(1.456*s,3.125,.274,.061,.063,.021,GOLD,METAL)
    b(2.273,1.665,.126,.542,.757,.062,'858b7b',METAL)
    b(2.273,1.776,.169,.426,.34,.038,SOOT,GLASS)
    for q in range(4):
        b(2.273,1.389+q*.055,.17,.31,.019,.033,IRON,METAL)

    vestibule()

def vestibule():
    """Split enamel plaques, letter chute and practical underneath each canopy.
    Mounts share the existing box sector; the moving brass key is NOT part of
    the bake. Its hinge at (-.68,1.524,.478) must swing clear of both lips.
    """
    AZURE, OXIDE, OPAL = 9, 10, 11
    for side in (-1,1):
        # The two halves part on the normal door seam. Keep the original
        # tag at depth .449 clear even at oblique angles.
        x=side*.566
        b(x,1.792,.413,1.119,.464,.027,'111d22',METAL)
        b(x,1.792,.43,1.102,.444,.012,'173a3e',AZURE)
        for pos in (-1,1):
            b(x,1.792+pos*.204,.437,1.069,.009,.005,'bba776',OXIDE)
            b(1.083*side,1.792+pos*.109,.439,.027,.027,.009,'ab8b5f',METAL,tilt=.785)
            b(.142*side,1.087+pos*.187,.371,.079,.064,.114,'725b3c',METAL)
            b(.142*side,1.087+pos*.187,.485,.033,.019,.009,'e2bc70',OXIDE)
            # Flaking hinge straps at hinge side and a metal kick plate.
            b(1.5*side,1.29+pos*.824,.355,.167,.069,.073,'746548',METAL)
            b(1.557*side,1.29+pos*.824,.394,.046,.156,.036,'9b7754',OXIDE)
        b(side*1.098,1.798,.436, .012,.407,.006,'bfaa7f',OXIDE)
        b(side*.813,.169,.335,1.484,.213,.019,'635849',OXIDE)
        # Frame and retaining brackets around the existing eave lamp.
        b(.392*side,2.691,.6,.049,.068,.254,'294447',METAL)
        b(1.827*side,2.465,.672,.057,.527,.067,'554639',METAL)
        rod(1.827*side,2.281,.692,1.827*side,2.735,1.,.044,'767565')
    b(0,2.772,1.04,3.68,.092,.04,'45555a',METAL)
    b(0,2.72,.605,.851,.031,.277,'223437',METAL)
    b(0,2.675,.603,.712,.042,.162,'ffcc95',OPAL)
    b(0,2.693,.706,.812,.018,.027,'294346',METAL)
    b(0,2.707,.402,3.33,.021,.021,'503f37',METAL)
    b(-.68,1.446,.409,.613,.217,.057,'28464a',AZURE)
    for s in (-1,1):
        b(-.68+s*.283,1.449,.442,.021,.189,.025,'9e744c',OXIDE)
        b(-.68+s*.172,1.543,.467,.068,.018,.025,'bb9751',OXIDE)
    b(-.68,1.345,.45,.548,.012,.028,'aa8e55',OXIDE)


def campus():
    anchor()
    b(0,-.094,1.5,32.3,.188,27.2,'898778',TILE,solid=True)
    for i in range(-8,9):
        b(i*1.78,.003,-5.2,1.553,.006,.106,'eee6c9',PAINT)
    for x in (-9.,0.,9.):
        for s in (-1,1):
            b(x+s*1.715,.009,-8.268,.064,.014,5.479,'ceb478',PAINT)
        # 047: rusted clothesline foot clips. Only the shadow moves. The
        # brass bolts, heel scuffs and one/two/three knurls stay in one
        # existing sector and do not need nine run-time bodies or lights.
        for row,z in enumerate((-.62,-3.93,-6.95)):
            b(x,.015,z,1.748,.030,1.207,'393d3a',METAL)
            b(x,.031,z,1.652,.012,1.101,'35494c',PAINT)
            for s in (-1,1):
                b(x+s*.781,.046,z,.083,.053,.946,'87603f',METAL)
                b(x+s*.763,.075,z,.026,.009,.759,'b69d6b',METAL)
                for d in (-1,1):
                    b(x+s*.766,.081,z+d*.382,.089,.025,.098,IRON,METAL)
                    b(x+s*.766,.095,z+d*.382,.033,.006,.071,'c69558',METAL)
            for i in range(row+1):
                b(x+(i-row*.5)*.184,.047,z+.511,.098,.017,.068,'e8bc7d',PAINT)
        for s in (-1,1): b(x+s*.184,.009,-2.169,.477,.014,.075,'d0b37e',PAINT,-s*.568)
    for x in (-13.53,-4.5,4.5,13.53):
        b(x,.007,1.043,.21,.014,25.66,SOOT,METAL)
        for j in range(44):
            b(x,.018,-11.288+j*.573,.223,.019,.032,GRAY,METAL)
    # Three north bays, attached sided wings and the previous train's arch.
    for i in range(3): facade(9*(i-1),-11.57,0,9.,2,1+i,True)
    for i in (-1,1):
        anchor(14.75*i,-11.57)
        b(0,3.25,-.5,2.6,6.5,1.,CEMENT,BRICK,solid=True)
        facade(16*i,1.5,-i*pi/2,27.,1,5+i)
    facade(0,15.,pi,32.,1,7)
    anchor(0,15.,pi,7)
    b(0,1.631,.635,4.14,3.26,.67,'163236',METAL)
    for i in range(-12,13): b(i*.155,1.512,1.01,.041,2.901,.065,IRON,METAL)
    b(0,2.91,1.059,4.208,.435,.155,BLUE,PAINT)
    # Longer distances beyond the roofs, clipped to the game's far plane.
    anchor(0,0,0,8)
    for i in range(21):
        a=i*tau/21
        radius=rr(33,47)
        h=rr(8.3,17.45)
        x=sin(a)*radius;z=cos(a)*radius
        b(x,h*.5,z,rr(5,10),h,rr(5,10),'626477',STONE,a)
        b(x,h+.55,z,2.55,1.1,2.4,'666071',STONE,a)
    # West: the rusty tank, conical cap and a bracketed service ladder.
    anchor(-9,-11.57,0,1)
    for i in (-1,1):
        for j in [-1,1]: b(i*1.23,10.26,-1.56+j*1.16,.19,2.53,.19,IRON,METAL)
        rod(i*1.23,9.64,-.4,-i*1.23,11.48,-.4,.078,RUST,METAL)
    cyl(0,12.665,-1.56,3.66,2.486,'427373',PAINT)
    for h in (11.46,11.783,13.61,13.911): cyl(0,h,-1.56,3.726,.091,IRON,METAL)
    cyl(0,13.939,-1.56,3.92,.114,'8e5d46',METAL)
    orb(0,13.993,-1.56,3.682,.624,3.682,'794338',METAL)
    rod(-1.537,.235,.48,-1.537,12.561,.48,.108,RUST,METAL,1)
    for x in (1.146,1.635): b(x,10.52,.323,.058,6.97,.059,IRON,METAL)
    for j in range(18): b(1.393,7.432+j*.356,.338,.536,.047,.048,IRON,METAL)
    # Centre: blue enamel dryer and a criss-cross clothes pole.
    anchor(0,-11.57,0,2)
    for x in (-2.183,2.183):
        b(x,6.894,.594,.098,2.45,.098,BLUE,PAINT)
        b(x,7.922,.5,.074,.079,1.018,BLUE,PAINT)
        rod(x,6.943,.083,x,7.911,.965,.052,IRON)
    for j in range(3): wire(-2.184,7.93,j*.428+.117,2.184,7.93,j*.428+.117,.055,.032,6,IRON)
    for j in range(4):
        x=-1.605+j*1.072
        b(x,7.32,.932,.91,1.11,.046,[RUST,TEAL,BONE,GOLD][j],PAINT,.043)
        for s in (-1,1): b(x+s*.316,7.91,.947,.05,.169,.062,BRASS,WOOD)
    # East: a living trellis going to seed, balconies full of tomato red.
    anchor(9,-11.57,0,3)
    for j in range(2):
        y=5.978+j*1.195
        b(0,y,.38,4.425,.114,.89,RUST,WOOD)
        for i in range(5): pot(-1.677+i*.834,y+.057,.49,.922,True)
    for x in (-2.081,2.081):
        b(x,6.772,.723,.082,2.725,.082,RUST,WOOD)
        for k in range(3):
            rod(x,6.18+.51*k,.756,x-.81,6.88+.51*k,.737,.041,TEAL,LEAF)
    # Distinct ground-level landmark silhouettes seen even below the eaves.
    anchor(-12.292,-10.435,0,1)
    cyl(0,.541,0,1.101,1.082,BLUE,PAINT)
    for h in (.05,.367,1.095): cyl(0,h,0,1.149,.063,IRON,METAL)
    anchor(3.176,-10.495,0,2)
    b(0,.98,0,1.368,.056,.041,GRAY,METAL)
    for s in (-1,1): b(s*.52,.51,0,.043,1.02,.044,IRON,METAL)
    for i in (-1,1): b(.267*i,.636,.044,.427,.718,.042,TEAL if i==1 else BONE,PAINT)
    anchor(12.075,-10.533,0,3)
    b(0,.591,0,1.711,.142,.793,BLUE,WOOD)
    for s in (-1,1): b(s*.697,.281,0,.112,.562,.55,BLUE,WOOD)
    for j in range(3): pot((j-1)*.572,.665,0,1.17,True)
    # Utility gates, overhead cables, clips and thin ground shadows.
    anchor()
    for i in (-1,1):
        for z in (-7.73,-3.34,6.46,11.56):
            b(i*15.202,.237,z,1.23,.474,2.839,CEMENT,STONE,solid=True)
            b(i*15.202,.493,z,1.25,.057,2.875,SOOT,STONE)
            for j in range(4): pot(i*15.176,.515,z+(j-1.5)*.638,rr(.81,1.25),j%2==1)
        for k in range(3): wire(i*15.47,6.56+.16*k,-8.,i*7.41,6.25+.228*k,14.72,1.+k*.138,.024)
    for j in range(3):
        wire(-15.99,6.4+j*.126,8.1+j*.29,15.99,4.8+j*.11,9.14+j*.28,.8+j*.085,.025,16)
    # Roll-call line: overhead hems line up with the first row of clips,
    # high enough not to obscure the bell's sightline to the three windows.
    wire(-15.99,4.52,-.62,15.99,4.52,-.62,.396,.032,28,'544744')
    for i,x in enumerate((-9.,0.,9.)):
        h=4.52-.396*(1.-(x/15.99)**2)
        b(x,h-.279,-.62,1.183,.563,.043,('8f5143','42666b','a57b47')[i],PAINT)
        b(x,h-.509,-.585,1.177,.048,.018,'e4ca9d',PAINT)
        for s in (-1,1):
            b(x+s*.412,h-.018,-.61,.064,.158,.077,BRASS,WOOD)
        for j in range(i+1):
            b(x+.112*(j-i*.5),h-.293,-.591,.036,.213,.013,'efe2bd',PAINT)
    # Clotheslines in retreat lanes. The second and third paths now cut
    # diagonally between rails. Fold the few towels that would hit a face.
    # The rolled hems leave room for a standing player and the long shirts
    # further out still frame the return. See service.gd for the same gaps.
    def across_seam(x,z):
        for south,north in ((-.62,-9.88),(-3.93,-9.88),(-3.93,-6.95),(-6.95,-9.88)):
            if not north <= z <= south: continue
            f=(z-south)/(north-south)
            for step in (9*f,9*(1-f)):
                if abs(abs(x)-step)<1.04: return True
        return False
    for n in range(3):
        anchor((n-1)*9,0,0,9+n)
        for k in range(4):
            z=-6.2-k*1.13
            wire(-4.411,2.61,z,4.411,2.61,z,.25,.021,10,'685748')
            for side in (-1,1):
                if (k+n+(1 if side==1 else 0))%3==1: continue
                dx=side*(2.967+rr(-.17,.17));h=rr(1.05,1.73)
                if across_seam(dx+(n-1)*9,z): h*=.29
                b(dx,2.47-h*.5,z,.981,h,.042,seed.choice(['a88b73','c9c3b0','677784','78534c']),PAINT)
                for a in (-1,1):
                    b(dx+.335*a,2.482,z,.066,.148,.079,BRASS,WOOD)
                b(dx,2.569-h,z+.034,.979,.035,.027,BLUE,PAINT)
    anchor()
    for x in (-13.423,-4.5,4.5,13.423):
        for z in (-6.2,-9.59):
            cyl(x,1.328,z,.086,2.656,GRAY)
            cyl(x,.138,z,.286,.276,CEMENT,STONE)
            b(x,2.577,z,.53,.067,.075,'514737',METAL)
        rod(x,2.582,-6.2,x,2.582,-9.59,.046,IRON,METAL)
    # Yard clock, bronze bell and a weathered enamel board on a single post.
    # The heavy bronze collar stays in the pavement when the clock sinks.
    b(.941,.011,1.902,.837,.022,.84,'354343',METAL)
    for side in (-1,1):
        b(.941+side*.38,.028,1.902,.048,.017,.751,BRASS,METAL)
        b(.941,.028,1.902+side*.38,.82,.017,.048,BRASS,METAL)
    anchor(.941,1.902,0,12)
    cyl(0,.1,0,.696,.2,CEMENT,STONE)
    cyl(0,.974,0,.116,1.819,BLUE,PAINT)
    cyl(0,.276,0,.184,.24,RUST,METAL)
    b(0,1.546,0,1.23,.87,.194,BLUE,PAINT)
    b(0,1.555,.106,1.129,.758,.044,'d4c39b',PAINT)
    b(0,.838,0,.889,.293,.131,SOOT,METAL)
    b(0,2.009,0,1.399,.069,.389,RUST,METAL)
    rod(-.433,1.828,0,-.639,2.406,0,.048,IRON)
    rod(-.651,2.412,0,-1.11,2.412,0,.058,IRON)
    cyl(-.889,2.336,0,.084,.162,BRASS)
    orb(-.889,2.165,0,.364,.363,.364,'c18a42',METAL)
    cyl(-.889,2.068,0,.37,.173,BRASS)
    cyl(-.889,1.992,0,.429,.055,GOLD)
    rod(-.889,1.987,0,-.889,1.608,0,.018,'884028',WOOD)
    orb(-.889,1.566,0,.063,.129,.062,RED,PAINT)
    # Vertical side slats and exercise bars afford foreground parallax.
    for x in [-12.22,12.22]:
        anchor(x,7.52,0,13)
        for j in range(5): b(0,.435,j*.119,2.94,.073,.104,'835642',WOOD)
        for j in range(3): b(0,.622+j*.141,-.089,2.94,.109,.058,'895943',WOOD)
        for s in [-1,1]:
            b(1.109*s,.476,-.136,.064,1.0,.078,TEAL,METAL)
            b(1.109*s,.214,.401,.064,.43,.078,TEAL,METAL)
        walls.append((*global_pos((0,.456,.21)),2.94,.912,.64))
    anchor()
    # Long diagonal warm patches cut by dark seams, not extra shadow maps.
    for j in range(6):
        x=-13.+j*4.82
        b(x,.005,5.4,.033,.006,8.084,'5d5c52',PAINT,-.78)


HZ=22050
def wav(duration):
    return [0.]*int(duration*HZ)
def tone(buf,at,length,hz,level,partials,attack=.01,tail=2.2):
    for i in range(min(len(buf)-int(at*HZ),int(length*HZ))):
        t=i/HZ
        y=sum(a*sin(tau*t*hz*n)*exp(-t*n*.07) for n,a in partials)
        env=min(1.,t/attack)*exp(-t*tail)*min(1.,max(0.,(length-t)*20))
        buf[i+int(at*HZ)]+=env*level*y
def noise(buf,at,length,gain,low,high,peak):
    a=0.;b=0.
    for i in range(min(len(buf)-int(at*HZ),int(length*HZ))):
        t=i/HZ
        x=rr(-1.,1.)
        a+=low*(x-a)
        b+=high*(x-b)
        env=min(1.,t/peak)*exp(-max(0.,t-peak)*5./length)*min(1.,(length-t)*100)
        buf[i+int(at*HZ)]+=env*(a-b)*gain
def pcm(buf):
    peak=max(.00001,max(map(abs,buf)))
    m=24575./peak
    v=array('h',(int(x*m) for x in buf))
    if sys.byteorder!='little': v.byteswap()
    return v.tobytes()
def compose():
    # Distant half-finished etude. Every third repeat stops before the tonic.
    piano=wav(14.8)
    for beat,midi,level in [(0,62,.42),(.58,65,.32),(1.06,69,.54),(1.67,72,.36),(2.29,70,.52),
                            (4.45,62,.38),(5.04,65,.31),(5.67,69,.43),(6.25,72,.28),(6.92,70,.41),
                            (8.19,60,.2),(9.02,65,.29),(9.62,69,.42),(10.21,72,.34),(11.44,76,.27)]:
        freq=440.*2**((midi-69)/12.)
        for delay,amp,p in [(0.,1.,1.),(.063,.245,.998),(.134,.133,1.001)]:
            tone(piano,.14+beat+delay,2.74,freq*p,level*amp,
                 [(1.,1.),(2.0009,.385),(3.019,.23),(4.03,.121),(6.14,.04)],.017,1.73)
        noise(piano,.134+beat,.14,.019,.31,.21,.016)
    bell=wav(3.15)
    for h,a in [(1.,.44),(1.991,.23),(2.69,.17),(4.31,.065),(6.82,.032)]:
        tone(bell,.018,3.09,352.,a,[(h,1.),(h+.009,.28)],.005,.69+h*.11)
    noise(bell,0.,.153,.24,.5,.094,.01)
    cloth=wav(1.47)
    for at,vol in [(.032,.5),(.151,.42),(.301,.9),(.663,.386)]:
        noise(cloth,at,.61,vol,.041,.005,.142)
        noise(cloth,at+.021,.18,vol*.37,.248,.028,.096)
    knock=wav(.96)
    tone(knock,.006,.84,102.,.48,[(1.,1.),(1.51,.44),(2.11,.38)],.004,9.1)
    noise(knock,.0,.145,.86,.601,.073,.013)
    noise(knock,.083,.112,.53,.692,.281,.016)
    return [pcm(v) for v in (piano,bell,cloth,knock)]
def save():
    campus()
    dest=Path(__file__).with_name("dusk.bin")
    with dest.open("wb") as f:
        f.write(b"YRD1")
        f.write(pack('<II',len(batches),len(walls)))
        for (zone,mesh),values in sorted(batches.items()):
            f.write(pack('<III',zone,mesh,len(values)//16))
            if sys.byteorder!='little': values.byteswap()
            f.write(values.tobytes())
        for wall in walls: f.write(pack('<6f',*wall))
        for buf in compose():
            f.write(pack('<I',len(buf)))
            f.write(buf)
    print("DUSK",sum(len(v)//16 for v in batches.values()),"static pieces;",len(batches),"batches;",len(walls),"colliders;",dest.stat().st_size,"bytes")
if __name__=="__main__": save()
