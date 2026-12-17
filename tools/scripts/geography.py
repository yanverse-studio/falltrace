"""Distinct landmarks for each district. Instanced stone columns, eroded arches,
wind-sculpted ice, runoff curtains and the river at the bottom of the cliffs.
All surfaces are geometry in the actual race world, including the far bank.
"""
from ridge import *
R=random.Random(4120+COURSE*103);u=R.uniform

def column(kind):
    # Fractured vertical profile. Not a billboard: the same formation reads from above and below.
    o=Model();r=np.random.default_rng(812*ZONE+kind);n=16 if kind<2 else 10
    height=np.array([-.32,0.,.21,.29,.32,.50,.71,.735,.86,.896,.97,1.,1.04])
    belt=np.array([1.28,1.15,.91,.89,.81,.75,.72,.81,.78,.66,.64,.54,.04])
    if ZONE==2: belt=np.array([1.4,1.21,1.1,1.,.986,.91,.68,.61,.55,.5,.48,.42,.03])
    if ZONE==1: belt=np.array([1.82,1.5,1.23,1.19,1.12,1.,.88,.85,.69,.55,.46,.37,.04])
    seeds=r.uniform(.81,1.18,n);off=r.uniform(-.05,.052,n);ax=r.uniform(-.29,.29);az=r.uniform(-.14,.14)
    phi=np.linspace(0,TAU,n+1);xp=np.cos(phi);zp=-np.sin(phi)
    ex=.62 if ZONE!=1 else .81;xp=np.sign(xp)*abs(xp)**ex;zp=np.sign(zp)*abs(zp)**ex
    scale=r.uniform(.93,1.07,(len(height),n))*seeds[None,:]*belt[:,None]
    scale=np.c_[scale,scale[:,0]];ht=height[:,None]+np.r_[off,off[0]][None,:]*(.4+height[:,None]**3)
    if ZONE==3:ht[:]*=.96;ht[:,1:]+=np.sin(phi[None,1:]*2)*.02
    location=np.stack((xp*scale+ax*ht,ht,zp*scale+az*ht),axis=2);f=grid_f(n+1,len(height)-1)
    # Duplicate vertices across bedding planes; leave some smooth variation on the facets.
    pts=location.reshape(-1,3)[f];face=unit(np.cross(pts[:,1]-pts[:,0],pts[:,2]-pts[:,0]));norm=unit(face[:,None,:]+pts*np.array([.19,.037,.19]))
    colour=np.clip(pts[:,:,1]*.6+.49,.32,.97);color=np.stack((colour,colour,colour,colour*0+1),axis=2)
    o.add('massif',pts.reshape(-1,3),np.arange(len(pts)*3).reshape(-1,3),norm, col=color.reshape(-1,4));return o

def portal(s,part,ice=False):
    # Cross section of a freestanding arch. Stone is thicker at the abutments;
    # a second loop of fragments breaks up the perfect silhouette along the crown.
    o=part(s);w=width(s)+4.8;h=u(8.9,13.8) if not ice else u(8.1,10.2);B=frame(s);foot=world(s)
    for band in range(2):
        phi=np.linspace(-.44,m.pi+.44,33);pts=[];cols=[];twist=u(-.08,.08)
        for i,a in enumerate(phi):
            ca,sa=m.cos(a),m.sin(a);span=w+1.73*abs(ca)**3
            if band:span*=1.29
            base=foot+B[:,0]*span*ca+Y*(h*sa+1.25+.77*m.sin(4.*a+1.4))
            base+=B[:,2]*(1.1*m.sin(a*3.12+.5)+twist*ca*9.-band*2.31)
            thick=(2.13+1.12*abs(ca)+1.06*abs(ca)**3)*u(.89,1.108)*(.84 if band else 1.)
            for j in range(15):
                t=TAU*j/14;cs,sn=m.cos(t),m.sin(t);cs=math.copysign(abs(cs)**.69,cs);sn=math.copysign(abs(sn)**.67,sn)
                if j==14:pts.append(pts[-14]);cols.append(cols[-14]);continue
                p=base+(B[:,0]*ca+Y*sa)*cs*thick*u(.92,1.05)+B[:,2]*sn*thick*u(.74,1.04)
                pts.append(p);cols.append(gray(u(.65,.91)*(.87+.13*cs)))
        o.add('glacier' if ice else 'massif',pts,grid_f(15,len(phi)-1)[:,::-1],col=cols)
    if ice:
        for j in range(64):
            x=u(-w*.9,w*.9);y=1.6+(h-2.)*m.sqrt(1-(x/w)**2);p=foot+B[:,0]*x+B[:,2]*u(-2.,.4)+Y*y
            # Keep every icicle above the rider and the lip of any nearby ramp.
            length=min(y-4.5,u(.18,1.93))
            if length>.075:o.rod('glacier',p+Y*.49,p-Y*length,u(.09,.27),gray(.86),6,.009)

def herb():
    o=Model()
    for k in range(22):
        a=2.399*k;f=k/22.;b=yaw(a);side=b[:,0];forward=b[:,2]
        h=(f*.68+.14)*u(.67,1.32);broad=u(.061,.14);v=forward*(1.21-f)*u(.39,.65)
        col=R.choice(['85874b','7c8247','a5944f','827137','487355'])
        p=Y*h*.44+v*.29;o.add('paint',[-Y*.172,p-side*broad,p+Y*.06,p+side*broad,v+Y*h],[(0,1,2),(0,2,3),(2,1,4),(3,2,4)],col=col)
    return o

def cactus():
    o=Model();col='5f7738';o.rod('paint',-Y*.62,Y*2.98,.22,col,9,.154);o.bulb('paint',Y*2.98,.155,col,s=8,h=4)
    for k in range(7):
        f=yaw(TAU*k/7.)@X;o.rod('paint',Y*.09+f*.21,Y*2.98+f*.153,.016,'b3ae5b',4,.012)
    for d in [1,-1]:
        p=Y*(1.43+.49*d);q=p+X*.69*d+Y*.24;top=Y*(2.37+.29*d)+X*.69*d
        o.tube('paint',[p,p+X*.41*d,q,q+Y*.15,top],.138,'465f2e',8);o.bulb('paint',top,.139,'76853c',s=7,h=4)
    return o

def cascade(s,side,part):
    o=part(s);x=side*(width(s)+.44);p=world(s,x)+.43*Y;B=frame(s);along=B[:,2];rd=B[:,0]*side
    # A spring shoots over the edge. The falling surface widens, vanishing in mist below.
    for layer in range(2):
        st=np.linspace(.0,1.,34);pts=[];uv=[];cols=[]
        for t in st:
            for j in range(9):
                off=(j/8.-.5);a=p+rd*(t*17+1.2*t*t+layer*.36+.42*m.sin(t*6+off*8)) -Y*72*t*t
                a+=along*off*(7.1+6.*t)*(.7 if layer else 1.)
                pts.append(a);uv.append((off+0.5,t));cols.append(gray(.8))
        o.add('cascade',pts,grid_f(9,len(st)-1),col=cols,uv=uv)

def signature(part,lib):
    for k in range(4):lib.add('tor%d'%k,column(k))
    def rock(s,x,p,w,h,depth,tilt=.0,shadow=True,outcrop=False):
        b=yaw(u(-.87,.87))@rotate(Z,tilt);k=R.randrange(4)
        shade=gray(u(.71,1))
        if outcrop:
            # Keep the portals and structural ledge ribs. Drop isolated pillars
            # from the valley side without changing the random stream for arches.
            window=float(vista(s,x))
            cluster=.5+.5*m.sin(s*.083+COURSE*.63+abs(x)*.081)
            if window>.81 or cluster<.23+window*.39:return
            if abs(x)>66.:return
            h*=max(.21,1.-window)*(.62+.38*cluster)
        lib.place('tor%d'%k,s//CHUNK,p,b,(w,h,depth),shade,0,shadow)
    if ZONE==3:
        lib.add('agave',herb());lib.add('saguaro',cactus())
    if ZONE==1:
        # Broken retaining face. Long granite ribs on the wall side contrast
        # with the light, unobstructed view over open air on the other.
        for a,b,side in LEDGES:
            for t in range(a,b,4):
                s=t+u(.25,1.7);x=-(width(s)+u(3.5,5.3))*side
                origin=world(s,x,-3.)
                rock(s,x,origin,1.63,u(9.,23.),u(1.05,2.14),side*.042)
    # Alternate tree-covered benches and outcrops. Only grow large formations on the high side.
    for j in range(520 if ZONE==3 else 318):
        s=u(24.,2360.);sg=R.choice([-1,1]);d=u(3.7,18);x=sg*(width(s)+d)
        if timber(s) or sg*ledge(s)>.08:continue
        if ZONE==2 and not (88<s<218 or 307<s<407 or 1180<s<1410 or 2030<s<2340):continue
        p=world(s,x,terrain=True);w=min(d*.32,u(.91,6.3));h=w*u(.93,5.25) if ZONE!=1 else w*u(.68,3.9)
        if ZONE==2:h*=.69
        rock(s,x,p-Y*.53,w,h,w*u(.59,1.3),u(-.13,.13),outcrop=True)
    for j in range(770 if ZONE==3 else 364):
        s=u(-28,2455.);sg=R.choice([-1,1]);x=sg*u(28,116);w=u(3.4,min(18.,.288*abs(x)))
        if any(a-20<s<b+23 for a,b,*_ in FORKS) and abs(x)<68:continue
        if abs(x)<49 and any(a-47<s<b+47 and sg==sd for a,b,sd in LEDGES):continue
        if ZONE==1 and any(a-31<s<b+31 and sg==sd for a,b,sd in LEDGES) and j%6!=0:continue
        p=world(s,x,terrain=True);h=w*u(1.2,3.91)
        if ZONE==2:h*=.76
        rock(s,x,p-Y*2.,w,h,w*u(.76,1.36),u(-.08,.08),False,True)
    if ZONE==1:
        for a,b,side in LEDGES:
            for j in range(a+1,b,8):
                # Narrow outcrops emerge below the ledge; no rail between the pegs.
                x=side*(width(j)+4.6);p=world(j,x,-74.)
                rock(j,x,p,3.87,u(44.,56.),4.73,0.,False)
            for j in np.arange(a+3,b-2,4.9):
                o=part(j);B=frame(j);p=world(j,side*(width(j)-.045),.02)
                o.box('paint',p+Y*.13,(.093,.68,.091),'12202a',B);o.box('paint',p+Y*.385,(.12,.22,.103),'ff591c',B)
                o.box('paint',p+Y*.324,(.123,.041,.106),'ffdfa6',B)
        for t in [126,301,447,915,1289,1500,1876,2246]:cascade(t,1 if ledge(t)>0 else -1,part)
    if ZONE==3:
        for j in range(1680):
            t=u(20,2367);sg=R.choice([1,-1]);x=sg*(width(t)+u(.46,11.))
            if timber(t) or sg*ledge(t)>.06:continue
            p=world(t,x,terrain=True);h=u(.43,1.54)
            lib.place('saguaro' if j%6==0 else 'agave',t//CHUNK,p,yaw(u(0.,6.28)),h,gray(u(.75,1.)),1,True)
        for s in [81,138,394,497,642,1163,1185,1511,2122,2312]:portal(s+int(u(-8.,8.)),part)
    if ZONE==2:
        for s in [124,318,397,1065,1296,1327,2184]:portal(s+int(u(-7.,7.)),part,True)
