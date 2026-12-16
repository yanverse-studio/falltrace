"""Construct timber spans, course furniture, hazards and the finish camp."""
from ridge import *
from collections import defaultdict
R=random.Random(171);un=R.uniform
zones=json.load(open(src/'signs.json'))
def rect(tag,flip=False):
    x,y,w,h=np.array(zones[tag])/2048
    return (w,y,x,h) if flip else (x,y,w,h)
BL='101a1b';LI='d9ff28';WH='f3f6ed';OR='fb491b';GREY='4a5451'
chunks=defaultdict(Model)
def part(s):return chunks[int(s//CHUNK)]
lib=Library()

def flag(tag):
    o=Model();h=4.75
    o.rod('alloy',-Y*.65,Y*(h-.07),.026,BL,7,.019);o.rod('alloy',Y*h*.76,Y*h*.81,.034,LI,7)
    for i in range(2):o.rod('alloy',Y*(h*.1+i*.15),Y*(h*.1+i*.15+.075),.03,OR,7)
    o.box('paint',Y*.09,(.32,.18,.37),BL)
    u0,v0,u1,v1=rect('flag'+str(tag));n=11;pos=[];uv=[]
    for k in range(n+1):
        t=k/n;p=Y*(.93+t*3.72)+Z*(.07*m.sin(t*TAU*1.55));w=.9*(1.02-.039*t-.397*t**10)
        for j in range(2):
            pt=p+j*(X*w+Z*(.12*m.sin(t*TAU+.4)));pt+=Y*(j*.21*(1-t)-.28*(1-j)*t**6);pos.append(pt);uv.append((mix(u0,u1,j),mix(v1,v0,t)))
    o.add('canvas',pos,grid_f(2,n),None,uv)
    return o

def arch(s,tag,idx):
    o=part(s);b=frame(s);right=b[:,0];f=b[:,2];w=(4.28 if idx==0 else (5.05 if idx==5 else width(s)+.47));p=world(s);h=(4.5 if idx==0 else (5.2 if idx==5 else 4.08))
    o.box('paint',p+h*Y,(2*w+.63,w*.282,.41),BL,b);o.panel('canvas',p+h*Y+f*.211,right*(2*w+.64),Y*(w*.282),WHITE,rect(tag))
    for side in [-1,1]:
        q=p+side*w*right
        for j in [-1,1]:
            for k in [-1,1]:o.rod('alloy',q+right*.164*j+f*.14*k-Y*.74,q+right*.164*j+f*.14*k+Y*h,.035,'5c6360',6)
        for i in range(15):
            y=i*h/15;st=1-2*(i%2);o.beam('alloy',q+f*.14+right*.164*st+Y*y,q+f*.14-right*.164*st+Y*(y+h/15),.04,None,GREY)
        o.box('paint',q+Y*.73,(.76,2.61,.73),BL,b);o.box('paint',q+Y*2.035,(.74,.08,.75),LI,b)
        if idx in (0,5):o.panel('canvas',q+Y*1.28+f*.38,right*.68,Y*.68,WHITE,rect('arrow3'))
        else:o.panel('canvas',q+Y*1.15+f*.38,right*.74,Y*.95,WHITE,rect('cp'+str(idx-1)))
        for j in range(3):o.box('paint',q+Y*(.064+j*.155),(.78,.061,.76),LI,b)
        lib.place('flag'+str((idx+(side+1)//2)%2),(s+3)//CHUNK,world(s+3,side*(w+.22)),b@yaw(-side*.6),1.18)
    # A start/finish stripe at ground level.
    if tag!='split':
        for j in range(-14,14):
            for k in range(2):
                if not (j+k)%2:continue
                f0=world(s+.226*k,(j+.5)*w*.0662,.039);o.box('paint',f0,(w*.066,.023,.227),WH,b@rotate(X,-sample(GR,s)))

def deck(a,b,branch=False,excluded=None):
    # One continuous, cambered surface, with fascia boards, timber trestles and cable rails.
    fn=lambda s,x=0,h=.0:world(s,x,h,branch=branch)
    wh=lambda s:sample(ALT_W,s) if branch else width(s)
    for k in range(a//CHUNK,(b-1)//CHUNK+1):
        o=chunks[k];u=max(a,k*CHUNK);q=min(b,(k+1)*CHUNK);ss=np.linspace(u,q,(q-u)*2+1);w=wh(ss)
        for sg in [-1]:
            xx=np.stack([-w,w],axis=1);pg=fn(ss[:,None],xx,.007 if branch else .0);uv=np.dstack([xx*.369,np.repeat(ss[:,None],2,axis=1)*.34]);ii=grid_f(2,len(ss)-1)
            o.add('wood',pg,ii,None,uv,gray(.97 if branch else .88))
        for side in [-1,1]:
            for dh in [0,.2]:
                ax=side*w;tp=fn(ss,ax,-dh);other=fn(ss,ax,-dh-.208)
                uv=np.empty((len(ss),2,2));uv[:,:,0]=ss[:,None]*.36;uv[:,:,1]=np.array([0,.1])
                o.add('wood',np.stack([other,tp],axis=1),grid_f(2,len(ss)-1)[:,::side],None,uv,gray(.62))
            if not branch:
                for h in [0.12]:
                    p=fn(ss,side*(w-.085),.027);r1=fn(ss,side*(w-.085-h),.029);o.add('paint',np.stack([p,r1],axis=1),grid_f(2,len(ss)-1)[:,::-side],None,None,'d5bd67' if s_is_start(a)else 'bd743d')
    for j in range(a,b,4 if not branch else 3):
        o=part(j);d=min(j+(4 if not branch else 3),b);w0=wh(j);w1=wh(d);h=.9 if not branch else .34;B=frame(j,branch)
        for sg in [-1,1]:
            p=fn(j,w0*sg);p1=fn(d,w1*sg)
            if (j-a)%12==0:
                o.box('wood',p-sg*B[:,0]*.32-Y*16.73,(.43,33.13,.43),gray(.62),B,.6);o.beam('wood',p-Y*.45,p-Y*7.76-sg*B[:,0]*(w0*1.72),.23,.22,gray(.64),tex=.66)
            skip=False
            for s0,s1,dr,*_ in FORKS:
                if branch and s0<=j<=s1 and (j<s0+20 or j>s1-19):skip=True
                if not branch and sg==dr and(s0-3<=j<=s0+18 or s1-21<=j<=s1+1):skip=True
            if skip:
                if not branch and any(s0-3<=j<s0 for s0,s1,*etc in FORKS):
                    o.box('wood',p+Y*.225,(.124,.7+h,.124),gray(.76),B,.55)
                continue
            o.box('wood',p+Y*.225,(.124,.7+h,.124),gray(.76),B,.55);o.box('paint',p+Y*(h*.98),(.133,.19,.133),LI if branch else OR,B)
            o.box('paint',p+Y*(h-.115),(.13,.049,.13),WH,B)
            if not branch:
                o.beam('wood',p+Y*(h-.01),p1+Y*(h-.01),.107,.121,gray(.83),Y,tex=.57)
                o.beam('alloy',p+Y*.34,p1+Y*.34,.025,.025,'46453f')
                if a<=0 or a>2300 or (j-a)%12==0:
                    r=sg*B[:,0];o.quad('canvas',p+Y*.27-r*.069,p1+Y*.27-r*.069,p1+Y*.811-r*.069,p+Y*.811-r*.069,WHITE,rect('brand'+str(int(j//4)%2),sg>0))
            else:
                for q in range(2):
                    x=sg*(wh(j+q)-.18);o.quad('canvas',fn(j+q,x-.1,.023),fn(j+q,x+.1,.023),fn(j+q+1,x+.1,.023),fn(j+q+1,x-.1,.023),WHITE,rect('stripe0'))

def s_is_start(a):return a<=0 or a>2300

def takeoff(s,h):
    o=part(s);w=min(2.4,width(s)-.22);ss=np.linspace(s-RAMP_HALF,s,13);xs=np.array([-w,w]);p=world(ss[:,None],xs,sample(LIP,ss)[:,None]+.04)
    uv=np.dstack([np.tile(xs[None,:],(13,1))*.44,np.tile(ss[:,None],(1,2))*.37]);o.add('wood',p,grid_f(2,12),None,uv)
    for i in range(2):
        sg=i*2-1;r1=p[:,i,:];o.beam('wood',r1[0]-Y*.075,r1[-1]-Y*.1,.134,.16,gray(.8),Y,tex=.62)
        for j in range(4,13,4):o.beam('wood',r1[j]-Y*1.94,r1[j],.168,.132,gray(.72))
        for j in range(0,12,3):
            z=r1[j:j+4]+.027*Y;r=z-sg*frame(s)[:,0]*.18;col=LI if j%2==0 else BL;o.add('paint',np.stack([z,r],axis=1),grid_f(2,3)[:,::-sg],None,None,col)
    dv=p[8:12,0]*.5+p[8:12,1]*.5;ri=frame(s)[:,0];o.quad('canvas',dv[0]-ri*.67+Y*.031,dv[0]+ri*.67+Y*.031,dv[3]+ri*.67+Y*.031,dv[3]-ri*.67+Y*.031,WHITE,rect('arrow4'))

def flagline(s0,s1,spacing,sides,banners=(0,1),gap=.03,scale=1):
    for j,s in enumerate(np.arange(s0,s1,spacing)):
        for sg in sides:
            x=sg*(width(s)+(-.04 if timber(s) else gap));t=world(s,x,terrain=not timber(s) and sg*ledge(s)<.05);b=frame(s);lib.place('flag'+str(banners[j%len(banners)]),s//CHUNK,t,b@yaw(-sg*.79+.075),scale)
def corner(s,sg,count,dt=4.1):
    if sg*ledge(s)>.12:count=min(2,count)
    for k in range(count):
        t=s+(k-(count-1)*.5)*dt;b=frame(t);x=sg*(width(t)+(-.048 if timber(t) else (.09 if ZONE else .43)));o=part(t);p=world(t,x);B=b@yaw(-sg*.46)
        o.box('wood',p+Y*.53,(.116,2.36,.11),gray(.76),B,.5);o.box('paint',p+Y*1.35,(.91,.91,.072),BL,B)
        o.panel('canvas',p+Y*1.35+B[:,2]*.048,B[:,0]*.88,Y*.88,WHITE,rect('arrow0' if k%2==0 else 'arrow1',sg>0))

def fence(start,end,sg,w=.39,tag=-1,spacing=3.36):
    ss=np.linspace(start,end,round((end-start)/spacing)+1);prev=None
    for k,t in enumerate(ss):
        if timber(t) or sg*ledge(t)>.08:prev=None;continue
        o=part(t);b=frame(t);x=sg*(width(t)+w);p=world(t,x,.0,True);h=1.04 if tag>=0 else .86
        o.rod('alloy',p-Y*.36,p+Y*h,.037,'252d2d',5);o.rod('paint',p+Y*(h-.164),p+Y*(h+.02),.044,OR if tag<0 else LI,6)
        if prev is not None:
            if tag<0:
                q=prev+Y*.75;q1=p+Y*.75;o.quad('canvas',q-Y*.03,q1-Y*.03,q1+Y*.054,q+Y*.054,WHITE,rect('stripe1',sg>0))
            else:
                q=prev+Y*.24;q1=p+Y*.24;o.quad('canvas',q,q1,q1+Y*.64,q+Y*.64,WHITE,rect('brand'+str(tag if tag>=2 else (k+tag)%2),sg>0))
        prev=p

def approach(a,b,sg,amp,l0,l1):
    s=a-16;b0=frame(s);p=world(s,sg*(width(s)-.5));o=part(s);u=b0[:,0];f=b0[:,2];
    o.box('paint',p+Y*1.35,(.12,3.3,.14),BL,b0);o.box('paint',p+Y*2.26,(2.8,1.1,.11),BL,b0);o.panel('canvas',p+Y*2.26+f*.064,u*2.74,Y,WHITE,rect('fast'))
    for t in np.arange(a-8,a+1,2.54):
        u1,u2=sg*.54,sg*2.49;h=.08 if sample(WOOD,t)>0 else .154
        o=part(t);o.quad('canvas',world(t,u1,h),world(t,u2,h),world(t+1.91,u2,h),world(t+1.91,u1,h),WHITE,rect('arrow4'))
    for ofs in range(l0-10,l0-1,3):
        q0=a+ofs;q1=q0+2.;o=part(q0);o.quad('canvas',world(q0,-.63,.19,False,True),world(q0,.63,.19,False,True),world(q1,.63,.16,False,True),world(q1,-.63,.16,False,True),WHITE,rect('arrow4'))
    for t in [a+l0-1.,a+l1+.4]:
        for side in [-1,1]:lib.place('flag2',t//CHUNK,world(t,1.81*side,branch=True),frame(t,True)@yaw(-side*.49),.89)
    flagline(a-24,a-7,8.,[sg],(2,),.45,.86)

def markers():
    # soft course bollards + fabric apex markers, not walls
    o=Model();o.box('paint',Y*.27,(.078,1.36,.082),BL);o.box('paint',Y*.94,(.085,.215,.09),OR);o.box('paint',Y*.783,(.085,.076,.09),WH);lib.add('peg',o)
    o=Model();o.rod('paint',-Y*.18,Y*.89,.034,BL,6);o.rod('paint',Y*.21,Y*.81,.035,LI,6);o.panel('canvas',Y*.87+X*.11,X*.34,Y*.42,WHITE,rect('arrow4'));o.box('paint',Y*.055,(.205,.126,.214),BL);lib.add('apex',o)
    for t in np.arange(20,2370,13.77):
        if timber(t):continue
        for sg in [-1,1]:
            lib.place('peg',t//CHUNK,world(t,sg*(width(t)+.04),terrain=True),frame(t)@rotate(Z,sg*-.06),un(.83,1.06))
    for t,x in GATES:
        for sg in [-1,1]:
            p=world(t,x+sg*.95);bb=frame(t);lib.place('apex',t//CHUNK,p,bb@yaw(sg*.22),.83)
        o=part(t);p=world(t,x,.058);b=frame(t);o.panel('canvas',p,b[:,0]*1.52,-b[:,2]*.29+Y*(-sample(GR,t))*.29,WHITE,rect('stripe0'))
    for t,x,r in ROCKS+LOGS:
        sg=np.sign(x);o=part(t);b=frame(t);p=world(t,sg*width(t),.02)
        o.box('alloy',p+Y*.48,(.047,1.71,.046),BL,b);o.panel('canvas',p+Y*1.16+b[:,2]*.063,b[:,0]*.49,Y*.51,WHITE,rect('arrow5'))
    for t,dp in [(90,5),(246,4),(316,4),(427,4),(511,3),(717,4),(769,5),(811,3),(905,3),(958,4),(1048,6),(1095,4),(1232,3),(1274,6),(1353,4),(1394,4),(1512,3),(1620,4),(1676,5),(1725,3),(1822,3),(1905,3),(1958,3),(2151,5),(2200,3),(2288,4)]:
        slope=sample(CURV,t);side=1 if slope<0 else -1;corner(t,side,dp)
    for b in [(19,52,1,.32,1),(17,39,-1,.68,0),(72,105,-1),(118,132,1),(191,214,1),(226,259,-1),(267,312,1),(316,355,-1),(391,422,1),(425,452,-1),(476,499,-1,.61,1),(612,640,-1),(950,978,-1,.61,1),(1000,1063,1),(1124,1152,1),(1202,1247,-1),(1328,1381,-1),(1436,1540,1),(1541,1573,1,.34,1),(1779,1831,-1),(1855,1920,-1),(1971,2003,1),(2122,2173,1),(2193,2241,-1),(2280,2336,1),(2334,2375,-1,.36,0),(2340,2374,1,.38,1)]:fence(*b)
    for s in [0,1,2,3]:lib.add('flag'+str(s),flag(s))
    flagline(11,47,9,[-1,1],(1,0),.58);flagline(140,158,9,[-1],(2,0),.51,.81)
    for t in CPS[1:-1]:flagline(t-13,t,6,[-1,1],(3,0,1),.81,.86)
    flagline(524,608,19,[1],(1,0),.35,.93);flagline(900,930,9,[-1,1],(1,0),.78,.93);flagline(1515,1528,10,[1,-1],(2,),.36,.84)
    flagline(2247,2264,6,[-1,1],(2,0),.43,.92);flagline(2324,2418,7,[-1,1],(1,0),.58,1.16)

def camp():
    for t in (1,2):
        o=Model();h=2.49;w=2.21;c=[BL,OR,LI][t];
        for j in range(4):
            r=yaw(j*np.pi/2);a=r@np.array([-w,h,w]);b=r@np.array([w,h,w]);p=Y*(h+1.28)
            o.rod('alloy',a,a-Y*4,.038,'a7a69e',5);o.panel('canvas',.5*(a+b),b-a,Y*.59,WHITE,rect('brand'+str([0,3,0][t])));o.add('paint',[a+Y*.28,b+Y*.28,p],[(0,1,2)],None,None,c)
        o.box('paint',Y*.46,(3.44,.92,1.22),BL);lib.add('tent'+str(t),o)
    for i,t in enumerate((2361,2370,2383,2392,2401,2410,2419,2428)):
        for side in [-1,1]:
            s=world(t,side*(width(t)+3.64));lib.place('tent'+str((i+side)%2+1),t//CHUNK,s,frame(t)@yaw(-side*1.48),un(.89,1.13))

def compile_map():
    for k,model in terrain():lib.add('hill%d'%k,model,k,0,False)
    for a,b in BRIDGES:deck(a,b)
    for t,h in RAMPS:takeoff(t,h)
    for a,b,sg,amp,l0,l1 in FORKS:
        # Blue-grey mountain stream, glimpsed between the trestles.
        ss=np.linspace(a+35,a+106,30);xx=np.linspace(-81,81,77);sx,st=np.meshgrid(xx,ss);pp=world(st,sx,terrain=True);pp[:,:,1]=sample(YY,st)-25.46+.12*np.sin(.62*sx+st*.36)
        part(a+68).add('water',pp,grid_f(len(xx),len(ss)-1),None,np.dstack([sx/5.,st/5.]))
        deck(a+3,a+l0,True);deck(a+l1,b-3,True);approach(a,b,sg,amp,l0,l1)
    markers();camp()
    for i,d in enumerate([7,480,960,1440,1920,2400]):arch(d,'start' if i==0 else ('finish' if i==5 else 'split'),i)
    if ZONE:
        from geography import signature
        signature(part,lib)
    from landmarks import landmarks
    landmarks(part,lib,rect)
    for k,model in chunks.items():lib.add('deco%d'%k,model,k)
    lib.extras|={'length':END,'step':STEP,'start':START,'block':CHUNK,'drop':DROP,'sections':CPS,'ramps':RAMPS,'forks':FORKS,'bridges':BRIDGES,'rocks':ROCKS,'logs':LOGS,'gates':GATES,'headings':BEARINGS,'zone':ZONE,'route':COURSE,'edges':LEDGES};lib.extra_arrays['alignment']=pathmap();lib.save('ridge'+SUFFIX,compressed=bool(COURSE))
if __name__=='__main__':compile_map()
