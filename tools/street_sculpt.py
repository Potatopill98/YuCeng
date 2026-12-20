"""Draw the residential facades as indexed, recessed bays, one surface per block.
Run with the same scratch directory as yard_sculpt.py, before pack_sculpt.gd.
"""
import numpy as np
from yard_sculpt import V, color, parts, rr, save, rng
from math import pi, cos, sin

WALL, TRIM, LIT, GLASS, SILL, GRILLE, RAIL = 0, .1, .2, .3, .4, .5, .6
iron='485052'
stone='beb7a7'
depth=9.8
axes=np.eye(3)
basis=axes
base=V([0,0,0])
def plane(p,x,y,c,kind=TRIM):
    # Outward normal and UV order for one flat quad.
    a,b=x@basis,y@basis
    center=base+p@basis
    verts=V([center-a-b,center+a-b,center-a+b,center+a+b])
    n=np.cross(a,b)
    data=np.zeros((4,10))
    data[:,:3]=verts
    data[:,3:6]=n/np.linalg.norm(n)
    data[:,6:9]=color(c)
    data[:,9]=kind
    parts.append((data,V([[0,2,1],[2,3,1]])))

def box(x,y,z,w,h,d,c,kind=TRIM,faces='FTRLDB'):
    p=V([x,y,z])
    a,b,v=axes*V([w,h,d])[:,None]*.5
    for flag,o,u,t in [('F',v,a,b),('B',-v,-a,b),('L',-a,v,b),('R',a,-v,b),('T',b,a,-v),('D',-b,a,v)]:
        if flag in faces: plane(p+o,u,t,c,kind)

def bay(x,y,w,balcony,stair,exterior):
    # The sill and outer shell shade the window. Glass is 18 cm inside.
    h=1.74 if not stair else 1.31
    bottom=y-.5*h
    box(x,y,.018,w+.20,h+.24,.035,'504d47',TRIM,'F')
    box(x,y,.054,w,h,.055,'26333a',LIT if rr()<.21 else GLASS,'F')
    for s in [-1,1]:
        box(x+s*(w*.5+.047),y,.128,.103,h+.16,.243,stone,SILL,'FRL')
    box(x,bottom,.18,w+.27,.109,.397,'c1c0b3',SILL,'FLRD')
    box(x,y+.5*h+.055,.146,w+.32,.123,.348,'aaa398',SILL,'FLRD')
    if balcony:
        box(x,y-1.455,.64,3.32,.17,1.42,'938e7e',SILL)
        box(x,y-.995,1.27,3.18,.801,.13,exterior,WALL)
        box(x,y-.533,1.263,3.27,.088,.163,'c4bbae',SILL)
        if rr()<.43:
            box(x,y+.396,1.184,3.12,1.77,.105,'45444a',GLASS,'F')
        else:
            box(x,y-.323,1.307,3.18,.045,.051,iron,TRIM,'F')
            for t in range(12):
                box(x+(t-5.5)*.274,y-.433,1.307,.031,.223,.044,iron,TRIM,'F')
            if rr()<.61:
                box(x,y+.621,1.23,3.18,.031,.042,iron,TRIM,'F')
                for j in range(rng.integers(1,4)):
                    h=rr(.57,1.13)
                    box(x-.75+.745*j,y+.627-h*.5,1.253,rr(.46,.69),h,.042,
                        rng.choice(['c6c9be','877364','565e6f','94503d','55474a']),TRIM,'F')
        for s in [-1,1]:
            box(x+s*1.56,y-.998,.73,.096,.82,1.21,exterior,WALL,'RL')
            box(x+s*1.56,y+.41,1.267,.091,1.947,.091,iron,TRIM,'FRL')
    elif not stair and rr()<.49:
        x+=w*.5+.19
        box(x,y-.845,.24,.821,.531,.471,'c4c1ac',SILL,'RLDT')
        box(x,y-.845,.48,.813,.517,.019,'c4c1ac',GRILLE,'F')
        for s in [-1,1]: box(x+s*.261,y-1.139,.223,.053,.052,.558,iron,TRIM,'FD')

def block(key,bays,floors,wall,accent):
    global base,basis
    width=bays*3.64
    height=3*floors
    for side in [0,1,-1,2]:
        a=side*pi/2
        basis=V([[cos(a),0,-sin(a)],[0,1,0],[sin(a),0,cos(a)]])
        w=width if side%2==0 else depth
        base=basis[2]*(depth if side%2==0 else width)*.5
        box(0,height/2,-.05,w,height,.1,wall,WALL,'F')
        box(0,height+.29,0,w+.088,.59,.113,accent,WALL,'F')
        box(0,height+.608,.03,w+.26,.115,.30,stone,SILL,'FD')
        if side==2: continue
        for j in range(floors):
            y=3*j+1.61
            box(0,j*3,.05,w+.22,.122,.174,'969383',SILL,'FD')
            if side==0:
                for i in range(bays):
                    x=(i-(bays-1)*.5)*3.64
                    stair=i==bays//2
                    balcony=i in (0,bays-1) and j>0
                    if stair:box(x,y,-.039,2.97,3.,.106,accent,WALL,'F')
                    bay(x,y-(.536 if stair else .0),1.16 if stair else 2.27 if balcony else 1.94,balcony,stair,accent)
            else:
                bay(1.86*side,y,1.61,False,False,accent)
                if j%2==1:box(-1.76*side,y,.064,1.43,.657,.129,iron,RAIL,'F')
        for x in ([-w/2+.23,w/2-.23,-w/2+3.56,w/2-3.56] if not side else [-w/2+.22,w/2-.22]):
            box(x,height*.5,.217,.112,height+.56,.117,'756859',TRIM,'FLR')
            for j in range(floors):
                box(x,3*j+.64,.217,.156,.069,.149,iron,TRIM,'FLR')
    basis=axes
    base=V([0,0,0])
    box(0,height,0,width,.22,depth,stone)
    box(1,height+1.4,.23,4.11,2.8,3.484,wall,WALL)
    box(1,height+2.87,.23,4.414,.193,3.756,iron)
    box(1,height+1.49,1.99,2.43,.789,.177,iron,RAIL)
    for i in range(bays-1):
        x=(i-(bays-2)*.5)*3.59
        h=rr(1.,2.61)
        box(x,height+.5*h,-2.57,.72,h,.84,'907a68',WALL)
        box(x,height+h,-2.57,.92,.211,1.014,iron)
    box(-width*.31,height+1.92,1.74,.063,3.84,.063,iron)
    for n in range(5):box(-width*.31,height+3.85-n*.224,1.74,1.47-.158*n,.039,.05,iron)
    if floors%2==0:
        for j in range(3):
            box(4.82+j*1.41,height+1.,2.49,1.23,1.63,1.134,'445456',RAIL)
            box(4.82+j*1.41,height+1.87,2.49,1.386,.201,1.224,'979689')
    save(key)

block('walkup',5,6,'c0b7a1','865045')
block('tiled',5,8,'a8b0ac','596b6b')
block('stairwell',3,9,'bca38e','865339')
block('workers',5,5,'bcae93','547368')
