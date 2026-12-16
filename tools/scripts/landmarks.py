"""Set dressing per sector — switchback shelter, working cableway and logging yards."""
from ridge import *
from geometry import *
DARK='212b2b';STEEL='546667';IRON='344342';WHITE0='d1d8cc';YELLOW='d8f441';CARMINE='c53021'

def shelter(part,rect):
    # A timber-roof snow shed; narrow strips of storm light fall across the track.
    a,b=1168,1194
    for s in range(a,b,2):
        o=part(s);r=frame(s);W=width(s);W1=width(s+2);p=world(s);top=5.12;shelf=3.96
        rot=frame(s);side=rot[:,0];front=rot[:,2]
        for sg in [-1,1]:
            j=sg*W;j1=sg*W1
            p0=world(s,j);p1=world(s+2,j1)
            # roof ridge, overhang, timber beams and wrought-iron straps
            o.beam('wood',p0-Y*.23,p0+Y*shelf,.206,.215,gray(1.13),front,tex=.49)
            o.beam('wood',p0+Y*shelf,p+Y*top,.13,.18,gray(.93),front,tex=.48)
            o.beam('wood',p0+Y*(shelf-.85),p+Y*(top-.39)+side*j*.45,.142,.132,gray(.91),front,tex=.63)
            o.beam('wood',p0+Y*(shelf-.17),p1+Y*(shelf-.17),.22,.214,gray(.89),Y,tex=.58)
            a0=p0+side*sg*.64+Y*(shelf-.19);a1=p1+frame(s+2)[:,0]*sg*.64+Y*(shelf-.19)
            o.quad('wood',a0,a1,world(s+2,0,top+.09),p+Y*(top+.09),gray(.79),(0.,0.,1.1,1.92))
            o.beam('alloy',a0,a1,.12,.13,IRON)
            if (s-a)%4==0:
                o.beam('wood',p0+Y*1.13,p1+Y*3.53,.121,.116,gray(.95),front,tex=.59)
            else:o.beam('wood',p0+Y*3.53,p1+Y*1.13,.121,.116,gray(.95),front,tex=.59)
            for dy in [1.27,2.13,3.49]:o.box('alloy',p0+Y*dy,(.238,.11,.248),DARK,rot)
            o.box('paint',p0+Y*1.32,(.248,.035,.255),YELLOW,rot)
            if s==a:
                o.box('paint',p0+Y*1.8+front*.136,(.382,1.66,.09),DARK,rot);o.panel('canvas',p0+Y*1.8+front*.187,side*.38,Y*1.639,WHITE,rect('flag1'))
        o.beam('wood',p+Y*shelf-side*W,p+Y*shelf+side*W,.162,.224,gray(.92),front,tex=.58)
        o.beam('alloy',world(s,0,top),world(s+2,0,top),.26,.27,IRON)
        if (s-a)%6==0:
            o.box('alloy',p+Y*(shelf-.16),(1.44,.139,.14),DARK,rot)
            o.box('reflect',p+Y*(shelf-.27),(1.24,.091,.12),'ffd489',rot)
    for s in [a,b]:
        o=part(s);r=frame(s);p=world(s);o.box('paint',p+Y*4.26,(5.29,.78,.33),DARK,r);o.panel('canvas',p+Y*4.25+.177*r[:,2],r[:,0]*5.3,Y*.77,WHITE,rect('brand1'))

def gondola(rect):
    # 8-seat detachable glass gondola, suspended from local origin.
    o=Model();h=Y*-2.31
    def prism(o,mat,pts,heights,col):
        for (y,w,l),(y1,w1,l1) in zip(heights,heights[1:]):
            for j in range(8):
                o.quad(mat,h+pts[j]*[w,1,l]+Y*y,h+pts[j-1]*[w,1,l]+Y*y,h+pts[j-1]*[w1,1,l1]+Y*y1,h+pts[j]*[w1,1,l1]+Y*y1,col)
    ps=v([[.74,0,1],[1,0,.74],[1,0,-.74],[.74,0,-1],[-.74,0,-1],[-1,0,-.74],[-1,0,.74],[-.74,0,1]])
    prism(o,'paint',ps,[(-1.45,.93,.91),(-1.29,1.14,1.02),(-.77,1.19,1.065),(-.64,1.208,1.064)],'dc4022')
    prism(o,'glass',ps,[(-.64,1.208,1.064),(.43,1.16,1.05)],'355160')
    prism(o,'alloy',ps,[(.43,1.17,1.06),(.62,1.21,1.09),(.77,1.,.91)],'363d3e')
    for j,p in enumerate(ps):
        o.rod('alloy',p*[1.208,1.,1.065]+h-Y*.64,p*[1.169,1.,1.061]+h+Y*.56,.045,DARK,7)
        if j%2==0:
            n=unit(p+ps[j-1]);pp=h+n*[1.201,1,1.067]
            o.rod('alloy',pp-Y*1.32,pp+Y*.52,.035,DARK,8)
            o.panel('canvas',pp-n*.025-Y*.978,np.cross(Y,n)*1.395,Y*.23,WHITE,rect('brand3'))
    o.box('alloy',h+Y*.739,(1.91,.103,1.94),STEEL);o.box('paint',h-Y*1.39,(1.96,.155,1.85),DARK)
    for off in [-.12,.12]:o.tube('alloy',[Y*.06+off*X,Y*-.37+off*X,Y*-.78+off*X+Z*.47,Y*-1.46+off*X+Z*.47],.068,'879190',9)
    o.box('alloy',Y*-.038,(.71,.23,.22),DARK)
    return o

def cableway(part,lib,rect):
    lib.add('gondola',gondola(rect));runs=[]
    for ss,alt in [(553,9.6),(1538,10.8),(1636,8.8),(2320,10.9)]:
        o=part(ss);B=frame(ss);xx=B[:,0];zz=B[:,2];center=world(ss,0.,alt);direction=unit(xx+zz*.23);rot=yaw(-m.atan2(direction[2],direction[0]));ang=m.atan2(direction[2],direction[0]);normal=rot[:,2]
        for side in [1,-1]:
            posts=center+direction*side*34.;ax=posts-1.5*Y
            o.rod('alloy',posts-72*Y,ax,.762,STEEL,12,.402);o.box('alloy',posts-1.14*Y,(.72,.84,7.4),STEEL,rot)
            for dr in [-1,1]:
                n=dr*normal
                o.beam('alloy',ax-Y*3.38,posts-Y+n*2.77,.37,.39,STEEL);o.box('paint',ax+Y*.953+3.28*n,(2.6,.43,.51),'7d8888',rot)
                for j in range(6):
                    p=posts+n*3.28+(j-2.5)*direction*.53-Y*.248;o.rod('alloy',p-normal*.14,p+normal*.14,.243,DARK,9)
            for x in [-.61,.61]:o.rod('alloy',ax+x*direction,posts+2.65*Y+x*direction,.078,IRON,8)
            o.box('paint',ax+direction*.06-Y*4.82,(1.26,1.28,1.26),'9e9d81',rot)
        for dz in [-3.28,3.28]:
            yz=normal*dz;R=2.6 if dz<0 else 1.4
            for dx in [-1,0,1]:
                p=center+yz
                if dx==0:
                    rope=[p+direction*k-Y*.71*(1.-(k/34.)**2)for k in np.linspace(-34.,34.,23)]
                else:rope=[p+direction*34*dx,p+direction*103*dx-6.1*Y]
                o.tube('alloy',rope,.034,DARK,5,False)
            runs.append([ss,(center+yz).tolist(),direction.tolist(),ang,1 if dz<0 else -1,round(ss/113.74,3)])
    lib.extras['lifts']=runs

def logging(part,lib,rect):
    R=random.Random(645);o=Model()
    for y in range(4):
        for j in range(6-y):
            x=(j-2.5+y*.5)*.444;h=.08+y*.365;p=X*x+Y*h;hi=p+Z*R.uniform(2.03,2.43);lo=p-Z*R.uniform(1.9,2.58);r=R.uniform(.183,.232)
            o.rod('bark',lo,hi,r,gray(R.uniform(.72,.99)),8,r*.92,False,(.88,2.76))
            for sg,p1 in [(-1,lo),(1,hi)]:
                v=p1+sg*Z*.016;o.rod('wood',p1-Z*sg*.022,v,r*(.91 if sg>0 else 1.),(1,.85,.57,1),8)
                o.rod('wood',v,v+sg*Z*.004,r*.67,(.9,.68,.44,1),8)
                if j%2==0:o.rod('paint',v,v+sg*Z*.008,r*.26,'d88847',6)
    for dx in [-1.4,1.4]:
        for z in [-1.61,1.61]:o.box('wood',X*dx+Z*z+Y*.23,(.109,2.62,.109),gray(.81),tex=.58)
    lib.add('lumber',o)
    for state,sg in [(1846,1),(1932,1),(1993,1),(2069,-1),(2177,1),(2194,1),(2270,-1)]:
        for i in range(3):
            s=state+i*5.16;B=frame(s);p=world(s,sg*(width(s)+1.74),.114,True)
            lib.place('lumber',s//CHUNK,p,B@rotate(X,-sample(GR,s)),1.)
    for t in [1925,2058,2316,2365]:
        o=part(t);B=frame(t);p=world(t,0,5.84);w=width(t)+.27;u=B[:,0]
        for sg in [-1,1]:o.rod('wood',p+sg*u*w-Y*6.92,p+sg*u*w+Y*.24,.067,gray(.83),7,tex=(.41,3.))
        pts=[]
        for i in range(21):
            q=p+u*(i-10)*w*.1-Y*(1.-((i-10)*.1)**2)*.914;pts.append(q)
            if i>0:
                a=pts[-2];c=(a+q)*.5-.483*Y+Z*.13;o.add('paint',[a,q,c],[(0,1,2)],None,None,[DARK,YELLOW,WHITE0,CARMINE][i%4])
        o.tube('alloy',pts,.017,DARK,5,False)

def landmarks(part,lib,rect):
    if ZONE!=3:shelter(part,rect)
    if ZONE!=3:cableway(part,lib,rect)
    else:lib.extras['lifts']=[]
    if not ZONE:logging(part,lib,rect)
