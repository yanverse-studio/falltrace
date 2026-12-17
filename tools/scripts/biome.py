"""Instanced western firs, moss, ferns, rock outcrops and the deep valley tree line."""
from geometry import *
from tour import *
from ridge import ledge,vista,smooth,POOL_Y
from ridge import CHUNK,END,POST,START,world,frame,ground_y,width,BRIDGES,FORKS,ROCKS,LOGS,GATES,sample,DITCH,WOOD,HD,WD,XX,ZZ,YY,CURV
from scipy.spatial import ConvexHull
from scipy.spatial.transform import Rotation
R=random.Random(1994);un=R.uniform;choice=R.choice
def tint(g=1,r=1,b=1,a=1):return (g*r,g,g*b,a)
def card(box):return tuple(np.array(box)/2048.)
def shoot(o,p0,axis,wide,height,clr,box,opt=1,tilt=0,n=1,k=1):
    u=unit(np.cross(Y,axis));a=axis*height;b=unit(np.cross(axis,u))
    us=np.linspace(-1,1,k+1);ts=np.linspace(0,1,n+1);t,w=np.meshgrid(ts,us,indexing='ij');t=t.flatten();w=w.flatten();shift=(np.sin(t*np.pi)*tilt)
    pos=p0+w[:,None]*u*wide*.5+t[:,None]*a+shift[:,None]*Y
    if k>1:pos-=np.abs(w)[:,None]*Y*wide*.18
    normals=unit(.86*Y+np.array([axis[0],0,axis[2]])*.56+w[:,None]*u*.43);x0,y0,x1,y1=card(box)
    uv=np.c_[mix(x0,x1,w*.5+.5),mix(y1,y0,t)];c=np.tile(clr,(len(t),1));c=c.astype('float64');c[:,:3]*=(.53+.47*t**.5)[:,None];o.add('leaf',pos,grid_f(k+1,n),normals,uv,c)
def pine(i):
    o=Model();h=[18,24,17,12,7,4][i];r=h*un(.0118,.0176);bare=[.31,.53,.19,.05,.09,.07][i];lean=X*un(-.05,.05)+Z*un(-.037,.037);k=12 if i<=3 else 8
    steps=np.array([-.07,0,.026,.085,.23,.48,.69,.85,1]);pts=steps[:,None]*h*Y+np.square(steps)[:,None]*h*lean
    radii=r*np.array([1.85,1.53,1.153,1,.875,.68,.49,.27,.027]);col=np.array([gray(x)for x in [.24,.52,.7,.87,.91,.80,.61,.5,.4]])
    o.tube('bark',pts,radii,col,k,False,(max(.6,TAU*r/1.93),h/2.05))
    if i<4:
        for b in range(6):
            a=b*TAU/6+un(-.24,.24);rd=X*m.cos(a)+Z*m.sin(a);size=r*un(.4,.82)
            o.tube('bark',[rd*r*.5+Y*r*2.31,rd*r*1.13+Y*.027,rd*r*2.6-Y*.091,rd*r*4.-Y*.54],[size*.67,size,size*.47,size*.14],gray(.75),5,False,(.55,.81))
        for b in range(round(h*1.28)):
            t=un(.134,bare+.24);d=yaw(un(0,TAU))@X;ln=un(.15,.95);p=Y*h*t+lean*h*t*t;v0=(d+Y*un(-.76,.31))*ln
            o.rod('bark',p,p+v0,r*.12,gray(.68),4,r*.024,False,(.42,1))
    n=[80,75,93,78,65,47][i];radius=h*[.185,.125,.169,.249,.253,.278][i];a=0
    for j in range(n):
        t=(j+un(0,.91))/n;t1=t*(1-bare)+bare;a+=un(1.8,2.63);d=yaw(a)@X;start=h*t1*Y+lean*h*t1*t1
        length=(.11+.92*(1-t)**.82)*radius*un(.72,1.23);pitch=-.29+.43*t+un(-.24,.14)
        if t>.89:pitch+=.4
        axis=d+pitch*Y;sag=un(-.115,.18)*length
        if i<4 and t<.75 and not j%2:
            o.rod('bark',start,start+axis*length*.66,r*.104,gray(.59),4,r*.018,False,(.29,.96))
        off=choice((0,1024));width=length*un(.69,1.02);col=tint(un(.55,1.02)*(.73+.23*t),.71,.85)
        shoot(o,start,axis,width,length,col,(off+5,3,off+1014,1022),1,sag,2 if i<4 else 1,2)
        # A pair of small vertical lobes breaks up the horizontal card planes seen at eye height.
        if j%3==0:
            u=unit(np.cross(d,Y));v=d*length;low=Y*(width*.32);p=start+v*.5+pitch*Y*length*.5
            o.panel('leaf',p,low+u*.12,-v-axis*Y*length,[col,col,col,col],card((off+9,4,off+1010,1019)),unit(d+.52*Y))
    return o

def distant(kind):
    o=Model();
    for t in [0,1.047,2.094]:o.panel('far',Y*8.3,yaw(t)@X*8.55,Y*18,tint(.74,.76,.92),card((9+512*kind,1030,506+512*kind,2040)),Y)
    return o

def fern():
    o=Model()
    for i in range(17):
        angle=i*2.399;rd=yaw(angle)@X;ln=un(.32,.92);sg=choice([1,-1]);a=un(.37,1.26);f=R.randrange(3);off=1026+f*170
        shoot(o,-Y*.081+rd*.052,rd+a*Y,ln*un(.135,.25),ln*.97,tint(un(.68,1.12),.87,.71),(off+1,1033,off+162,1870),1,ln*un(.23,.47),5,1)
    return o

def grass(kind):
    o=Model();h=[.42,.54,.64][kind];k=[5,6,5][kind]
    for i in range(k):
        angle=i*2.399;rd=yaw(angle)@X;ln=un(.75,1.16);up=Y+rd*un(.06,.38);origin=rd*un(.045,.25)-Y*.093
        j=R.randrange(2)if kind==0 or i<2 else kind+1
        c=tint(un(.64,1.2),1.02 if j<2 else 1.13,.93);off=[1034,1271,1512,1768][j];x=[1567,1567,1553,1553][j]
        shoot(o,origin,up,h*ln*2.16,h*ln,c,(x,off,x+[462,462,489,489][j],off+[222,222,241,241][j]))
    return o

def rock(kind):
    o=Model();n=84 if kind>0 else 27;A=np.random.default_rng(600+kind);arr=unit(A.normal(size=(n,3)));corners=np.sign(arr)*np.abs(arr)**.71* A.uniform(.74,1.06,size=(n,1));corners[:,1]*=.68
    if kind==2:corners[:,0]+=corners[:,1]*.36
    faces=ConvexHull(corners).simplices;verts=[];norms=[];uvs=[];cols=[]
    for f in faces:
        tri=corners[f];u,w,t=tri;n=unit(np.cross(w-u,t-u));
        if np.dot(n,u)<0:n=-n;tri=tri[::-1]
        for p in tri:
            verts.append(p);norms.append(unit(n*.69+(p*[.91,1.26,.91])*.46));uvs.append(np.delete(p,np.argmax(abs(n)))*(.63 if kind>0 else .21));cols.append(tint(np.clip(.61+p[1]*.77,.28,1),1.,1.03))
    o.add('stone',verts,np.arange(len(verts)).reshape(-1,3),norms,uvs,cols)
    return o

def stump():
    o=Model();o.tube('bark',[-.31*Y,Y*.17,Y*.84],[.51,.34,.296],gray(.92),11,False,(.98,.87));o.rod('wood',Y*.83,Y*.857,.294,gray(1),11);return o

def fallen():
    o=Model();o.rod('bark',-X,X,.24,gray(.89),11,.205,False,(.77,1.3));
    for sg in [1,-1]:o.rod('wood',X*sg*.99,X*sg*1.009,(.201 if sg>0 else .235),(.98,.86,.62,1),11)
    for t in [-.6,.28,.65]:o.rod('bark',t*X,t*X+un(.24,.42)*Y+Z*un(-.31,.29),.058,gray(.8),5,.026)
    return o

def scatter(lib):
    for i in range(6):lib.add('fir%d'%i,pine(i))
    for i in range(2):lib.add('far%d'%i,distant(i))
    for i in range(3):lib.add('stone%d'%i,rock(i));lib.add('grass%d'%i,grass(i))
    lib.add('fern',fern());lib.add('snag',stump());lib.add('timber',fallen())
    A=np.random.default_rng(234+COURSE*101);uniform=A.uniform
    thin=np.random.default_rng(13457+COURSE*307)
    def fill(density,lateral,fn,can_bridge=False):
        n=int(density*(POST-START-2));s=uniform(START+1,POST-1,n);side=A.choice([-1.,1.],n);r=uniform(*lateral,n);x=(width(s)+r)*side
        ok=np.full(n,True)
        if not can_bridge:ok&=(sample(WOOD,s)<.05)
        if can_bridge:
            for a,b,sg,_,__,___ in FORKS:ok&=~((s>a-7)&(s<b+6)&(side!=sg)&(r<46))
        # Prevent remote tree lines from poking through a neighbouring sharp bend.
        ok&=np.abs(x*sample(CURV,s))<2.25
        if ZONE:
            f=side*ledge(s)
            ok&=(f<.11)|((r<.02)&(r> -1.5))
            if ZONE==1 and fn in [tree,grove,small]:ok&=(f>=-.1)|((s>310)&(s<365))
            if ZONE==1 and fn==blades:ok&=(r<.6)|(abs(f)<.2)
            if ZONE==1 and fn==cliff:ok&=(r<1.7)|(r>4.1)|(abs(f)<.2)
            if ZONE==2 and fn in [tree,grove,small]:ok&=~(((s>70)&(s<172)|(s>309)&(s<394)|(s>2089)&(s<2255)) & (side>0))
            if ZONE==2 and fn==tree:ok&=(r>2.1)
        if fn in (tree,grove,small,cliff):
            # Plant clumps rather than a constant-width tunnel. Clear both
            # full-detail firs and the cards behind them at a lookout. Small
            # rocks, ferns, grasses and course pegs still give a speed cue.
            open_side=smooth(.05,.91,vista(s,x))
            patch=.5+.5*np.sin(.152*s+side*1.6+COURSE+.076*r)
            if fn==tree:
                rate=(.33+.46*patch)*(1.-open_side)**2+.005
            elif fn==grove:
                rate=(.20+.50*patch)*(1.-open_side)**2+.008
            elif fn==small:
                rate=(.55+.40*patch)*(1.-.89*open_side)
            else:
                rate=1.-(.36+.53*smooth(.6,4.,r))*open_side
            ok&=thin.random(n)<rate
        s=s[ok];x=x[ok];r=r[ok];p=world(s,x,terrain=True)
        dry=p[:,1]>sample(POOL_Y,s)+2.8
        for t,u,w,o in zip(s[dry],x[dry],r[dry],p[dry]):fn(float(t),u,w,o,int(t//CHUNK))
    def tree(t,x,r,o,k):
        if ((-14<t<61 and x>0)or(1450<t<1590 and x>0)or (1783<t<1928 and x<0)or 2350<t<2449) and R.random()<.84:return
        if (526<t<606 or 677<t<847 or 1580<t<1763):return
        typ=choice([0,0,0,1,1,1,1,1,2,3] if r<4 else [0,0,1,2,3,2,1,1]);sz=un(.58,1.12)
        if typ==3 and r<1.67:typ=1
        lib.place('fir%d'%typ,k,o-Y*.21,yaw(un(0,6.28)),(sz,sz*un(.81,1.18),sz),tint(un(.65,1),un(.8,1.06),un(.87,1.16)))
    def grove(t,x,r,o,k):
        if 0<t<105 and x>0 and R.random()<.84:return
        if (1427<t<1608 and x>0) or (1750<t<1918 and x<0):return
        if sample(DITCH,t)>1 and r<13:return
        if (680<t<854 or 1580<t<1767) and r>53:o-=Y*2.36
        h=un(.46,1.03);lib.place(choice(['far0','far1']),k,o-Y*un(.23,1.77),yaw(un(-.6,.6)),(h*1.36,h,h*1.36),tint(un(.64,1),un(.84,1.04),un(.87,1.18)),2,False)
    def small(t,x,r,o,k):
        f=choice([4,5,5,5,5]);sz=un(.28,.89)
        if (-10<t<84 and x>0)or(2358<t<2432)or(1450<t<1590 and x>0)or(1770<t<1900 and x<0):sz*=.27
        lib.place('fir%d'%f,k,o-Y*.056,yaw(un(0,6.28)),(sz,sz*un(.8,1.25),sz),tint(un(.78,1),un(.77,1.08),un(.82,1.2)),1,True)
    def ferns(t,x,r,o,k):
        h=un(.35,.89)*(1.27 if 928<t<1460 else 1);lib.place('fern',k,o,yaw(un(0,6.28)),(h,h*un(.62,.96),h),tint(un(.62,1),un(.85,1.24),un(.87,1)),3,False)
    def blades(t,x,r,o,k):
        a=np.sin(o[0]*.28+t*.093)*.5+.5;h=un(.46,1.58)*(.69+a*.39);typ=0 if R.random()>.21 else (1 if a>.25 else 2);g=un(.66,1)
        if r<.18:h*=.54
        lib.place('grass%d'%typ,k,o,yaw(un(0,6.28)),(h,h*un(.69,1.12),h),tint(g,un(.89,1.24),un(.84,1.18)),3,False)
    def debris(t,x,r,o,k):
        h=un(.026,.19);lib.place('stone0',k,o-Y*h*.092,yaw(un(0,6.28)),(h,un(.12,.49)*h,h*un(.5,1.2)),gray(un(.5,1)),3,False)
    def cliff(t,x,r,o,k):
        h=un(.28,1.47)
        if r>2.95:h*=2.5
        if (958<t<1450 or 380<t<475 or 1850<t<1923)and r>1.2:h*=1.57
        h=min(h,r+.21);ht=h*un(.58,1.41)
        if (-8<t<82 and x>0)or(2340<t<2438):h*=.45;ht*=.29
        lib.place(choice(['stone1','stone2']),k,o-Y*.19,yaw(un(0,6.28)),(h,ht,h*un(.62,1.14)),tint(un(.67,1.0),un(.91,1.13),un(.95,1.04)),1 if h<1.2 else 0,True)
    def border(t,x,r,o,k):
        typ=choice(['snag','snag','timber']);h=un(.61,1.12);sz= (h,h*un(.7,1.25),h) if typ=='snag'else(h*un(1.3,2.8),h,h)
        lib.place(typ,k,o+Y*(.09 if typ=='timber' else -.02),frame(t)@yaw(un(1.3,1.84)),sz,gray(un(.66,.99)),1,True)
    if ZONE==1:
        fill(.79,(.88,14),tree);fill(2.73,(14,46),grove,True);fill(.57,(1.01,6.),small);fill(2.63,(.57,8.),cliff)
        fill(4.2,(-.28,1.25),blades);fill(2.05,(1.21,3.7),blades);fill(4.52,(-1.28,.68),debris)
    elif ZONE==2:
        fill(.70,(1.,12),tree);fill(2.74,(13,57),grove,True);fill(.6,(1.44,12.),small);fill(1.11,(.81,6.9),cliff);fill(.61,(-.78,.44),debris)
    elif ZONE==3:
        fill(1.83,(.76,9.3),cliff);fill(2.16,(-.26,2.9),blades);fill(3.81,(-1.3,1.1),debris)
    else:
        fill(1.06,(.82,11.2),tree);fill(.51,(7.2,16.3),tree);fill(5.6,(15,68),grove,True);fill(1.26,(1.01,10.4),small);fill(1.56,(.62,8.7),cliff)
        fill(.28,(1.64,5.5),border);fill(4.35,(.02,5.2),ferns);fill(11.2,(-.55,1.44),blades);fill(9.6,(1.24,6.7),blades);fill(5.3,(-1.48,.96),debris)
    # Lower the saplings under the viaducts. Leave the far shore unobstructed.
    for a,b,sg,amp,st,ed in FORKS:
        for i in range(0 if ZONE==3 else (184 if ZONE else 430)):
            d=un(a-4,b+4);lx=un(-84,84);k=d//CHUNK;z=world(d,lx,terrain=True)
            if abs(lx)>47:
                continue
            elif abs(d-a-72+un(-4,4))<19 or i%3==0:
                h=un(1.02,4.03);lib.place('stone2',k,z-Y*.82,yaw(un(-3,3)),(h,h*1.12,h),tint(un(.5,.87)),0,False)
            elif a+4<d<b-4 and z[1]>sample(POOL_Y,d)+2.8:
                h=un(.37,.77);lib.place(choice(['far0','far1']),k,z-Y*1.66,yaw(un(-.65,.84)),(h*1.18,h,h*1.18),tint(un(.53,.92),.92,.95),2,False)
    for s,x,rad in ROCKS:
        lib.place('stone1',s//CHUNK,world(s,x,.11),frame(s)@yaw(un(-.32,.32)),(rad,rad*1.52,rad*.91),tint(.89,1.06,1))
        for i in range(6):
            f=un(.12,.23);lib.place('stone0',s//CHUNK,world(s+un(-1.2,1.),x+un(-1.05,1.1),.02),yaw(un(0,6.28)),(f,f*.83,f),gray(un(.55,1)))
    for s,x,r in LOGS:lib.place('timber',s//CHUNK,world(s,x,.19),frame(s)@yaw(un(-.29,.29)),(r,.98,.98),gray(.98))
if __name__=='__main__':
    L=Library();scatter(L);L.save('trees'+SUFFIX,compressed=bool(COURSE))
