"""Tour of 32, authored horizontal alignment, gradient, banking and stunt geometry.
Stations are measured in metres along the main trail. Both fork lines use the
same station number; their true (shorter) metres per station drive the simulation.
"""
from geometry import *
from tour import *
from scipy.interpolate import PchipInterpolator
from scipy.ndimage import gaussian_filter1d
CHUNK=48;END=2400;START=-48;POST=END+96;STEP=.5
S=np.arange(START,POST+.001,STEP);CPS=[0,480,960,1440,1920,2400]
FORKS=[(692,836,-1,.94,60,74),(1600,1752,1,1.01,66,81)]
BRIDGES=[(-18,13),(526,608),(681,847),(1167,1195),(1590,1762),(2016,2062),(2376,2428)]
RAMPS=[(157,1.0),(375,1.2),(646,.91),(890,1.48),(1134,1.2),(1316,.9),(1522,1.45),(1828,1.1),(2096,1.25),(2250,1.75),(2351,1.06)]
ROCKS=[(112,1.84,.81),(227,-1.53,.86),(298,1.34,.78),(423,-1.53,.93),(625,1.63,.77),(865,-1.56,.8),(1003,1.4,.93),(1059,-1.36,.86),(1101,1.58,.79),(1235,-1.25,.84),(1284,1.46,.9),(1398,-1.53,.87),(1465,1.36,.9),(1550,-1.42,.75),(1787,1.28,.79),(1884,-1.65,.91),(1964,1.24,.78),(2160,1.41,.91),(2222,-1.32,.74),(2322,1.62,.78)]
# distance / signed lane offset / reach from the edge
LOGS=[(260,-2.0,1.04),(455,1.94,.96),(935,2.,1.26),(1026,-2.05,1.51),(1362,2.,1.43),(1492,-2.04,1.22),(1857,2.1,1.28),(1987,-2.0,1.57),(2192,-2.,1.29),(2296,2.,1.46)]
GATES=[(71,1.22),(128,-1.25),(202,1.24),(270,1.25),(337,-1.22),(409,1.12),(502,1.21),(579,-1.08),(670,-1.2),(871,1.1),(930,-1.21),(980,1.14),(1043,1.21),(1084,-1.25),(1141,-1.06),(1212,1.2),(1265,-1.32),(1344,-1.15),(1414,1.15),(1485,1.26),(1569,-1.18),(1794,-1.36),(1870,1.21),(1954,-1.06),(2010,1.14),(2074,-1.23),(2132,1.26),(2170,-1.18),(2226,1.25),(2311,-1.25),(2370,.98)]
# angle in degrees. Real turns are separated by sight lines and breathers.
BEARINGS=[(-48,0),(15,0),(45,13),(88,-19),(127,20),(170,5),(216,-35),(257,29),(306,-34),(349,25),(383,22),(418,-26),(457,21),(494,-28),(534,7),(558,17),(592,-8),(611,-12),(662,-12),(692,-12),(836,-12),(880,26),(904,16),(949,-35),(985,13),(1018,43),(1068,-34),(1105,20),(1149,-21),(1173,-12),(1192,-18),(1240,37),(1298,-41),(1330,-20),(1372,38),(1415,-28),(1450,2),(1490,34),(1530,-14),(1569,8),(1600,8),(1752,8),(1792,-28),(1836,8),(1878,34),(1924,-29),(1988,30),(2018,-8),(2047,-13),(2094,10),(2120,17),(2176,-36),(2210,10),(2252,22),(2310,-21),(2350,1),(2378,0),(2496,0)]
PITCH=[(-48,0),(7,.026),(24,.22),(51,.17),(85,.105),(130,.27),(174,.15),(212,.22),(249,.11),(305,.21),(362,.16),(408,.24),(453,.106),(494,.29),(531,.137),(598,.122),(641,.25),(685,.134),(845,.135),(863,.26),(933,.22),(982,.158),(1032,.24),(1090,.13),(1126,.27),(1162,.087),(1203,.116),(1232,.212),(1289,.098),(1335,.275),(1387,.11),(1455,.213),(1503,.236),(1560,.29),(1596,.174),(1759,.173),(1786,.22),(1855,.16),(1904,.258),(1942,.2),(2001,.136),(2060,.153),(2097,.298),(2154,.106),(2206,.247),(2278,.18),(2320,.16),(2373,.096),(2400,.045),(2450,0),(2496,0)]
BEARINGS,PITCH,RAMPS,ROCKS,LOGS,GATES=design(BEARINGS,PITCH,RAMPS,ROCKS,LOGS,GATES)
if COURSE:
    # The two optional lines share endpoints with the main bridge, but not its arc.
    FORKS=[(692,836,-1,.9+.027*((COURSE*5)%6),57+COURSE%6,71+COURSE%6),(1600,1752,1,.94+.021*((COURSE*7)%6),62+COURSE%7,77+COURSE%7)]
RAMP_HALF=5.5

def smooth(a,b,t):
    f=np.clip((t-a)/(b-a),0.,1.);return f*f*(3-2*f)
def gate(x,a,b,k=1):return smooth(a-k,a,x)*smooth(b+k,b,x)
def curve(p,x):return PchipInterpolator(*np.array(p).T)(x)
def integral(samples):return np.cumsum((samples+np.roll(samples,1))*.5*STEP)
def sample(ar,s):return np.interp(s,S,ar)
def cliproad(x):return np.clip(x,-1,1)

def heading():
    hd=np.deg2rad(curve(BEARINGS,S));
    for a,b,sg,amp,_,__ in FORKS:
        t=(S-a)/(b-a);mask=(t>0)&(t<1);hd[mask]+= -sg*amp*np.sin(TAU*t[mask]);
    return hd
HD=heading();GR=curve(PITCH,S)
# grade is dh per metre of projected centreline
HC=1/np.sqrt(1+GR**2);XX=integral(np.sin(HD)*HC); ZZ=integral(-np.cos(HD)*HC); YY= -integral(GR*HC);
XX-=sample(XX,0);ZZ-=sample(ZZ,0);YY-=sample(YY,0)
WOOD=np.zeros_like(S);DITCH=WOOD.copy()
for a,b in BRIDGES:
    WOOD=np.maximum(WOOD,gate(S,a,b,.25))
    DITCH=np.maximum(DITCH,gate(S,a+6,b-6,7)*(14 if b-a>74 else 3.2))
LIP=np.zeros_like(S)
for j,h in RAMPS:
    LIP+=np.clip((S-j+RAMP_HALF)/RAMP_HALF,0,1)**1.6*h*smooth(j+1,j+.12,S)
ROUGH=np.sin(S*.263)*.107+np.sin(S*.088)*.25+np.sin(S*.64)*.034+np.sin(S*.113)*.082
YY+=ROUGH*(1-smooth(.01,.9,DITCH))*(1-gate(S,-48,14,5))*(1-gate(S,2378,2499,8))
CURV=np.gradient(HD,STEP);WD=3.24+.23*np.sin(S*.074)+.32*np.sin(S*.026)+.15*np.sin(S*.225)+.21*np.cos(S*.011)
WD+=np.minimum(abs(CURV)*15,.54);WD-=.31*gate(S,970,1420,60);WD+=.52*gate(S,5,80,30)+gate(S,2330,2475,48)
if COURSE:
    WD+=ROUTE.width+.13*np.sin(.041*S+COURSE)
    WD=np.maximum(WD,2.48 if ZONE==1 else 2.63)
for a,b in BRIDGES:WD=mix(WD,4.94 if a<0 else (5.35 if b>2400 else (3.48 if b-a>120 else 2.62)),gate(S,a-1,b+1,11))
BANK=-cliproad(CURV*26)*.185*(1-WOOD*.83);BANK*=smooth(12,36,S)*smooth(2392,2350,S)
ALT_X=XX.copy();ALT_Z=ZZ.copy();ALT_Y=YY.copy();ALT_H=HD.copy();ALT_V=np.ones(len(S));ALT_W=WD.copy();ALT_K=CURV.copy();ALT_B=BANK.copy()
for a,b,sg,amp,l1,l2 in FORKS:
    idx=(S>=a)&(S<=b);t=(S[idx]-a)/(b-a);r=sg*1.35*np.sin(t*np.pi)**.85;h=sample(HD,a);rx=np.cos(h);rz=np.sin(h)
    for ar,orig,dir in [(ALT_X,XX,rx),(ALT_Z,ZZ,rz),(ALT_Y,YY,0)]:
        ar[idx]=mix(sample(orig,a),sample(orig,b),t)+r*dir
    ALT_Y[idx]+=1.08*gate(S[idx],a+l1,a+l1+.5,6)*smooth(a+l1+2,a+l1,S[idx]);ALT_W[idx]=1.65+1.2*(1-gate(S[idx],a+25,b-25,21))
    ALT_V[idx]=np.hypot(sample(XX,b)-sample(XX,a),sample(ZZ,b)-sample(ZZ,a))/((b-a)*sample(HC,a));ALT_H[idx]=h;ALT_B[idx]=0;ALT_K[idx]=0
    print('fork',a,b,'ratio',ALT_V[idx][0], 'gap',ALT_V[idx][0]*(l2-l1))
# The canyon floor follows the straight chord so off-trail terrain never folds over
# at the inside of the radius. The riding deck itself keeps both alignments.
BASEX,BASEZ,BASEH=XX.copy(),ZZ.copy(),HD.copy()
for sa,sb,*etc in FORKS:
    win=(S>=sa)&(S<=sb);t=(S[win]-sa)/(sb-sa)
    BASEX[win]=mix(sample(XX,sa),sample(XX,sb),t);BASEZ[win]=mix(sample(ZZ,sa),sample(ZZ,sb),t);BASEH[win]=sample(HD,sa)
DROP=round(-sample(YY,END));print('drop',DROP,'max turn',max(abs(CURV)))

def pathmap():
    # parallel windows with a fixed row width, optionally using the chord through either fork
    ride_y=ALT_Y.copy()
    for a,b,side,amp,edge,end in FORKS:
        q=(S>=a)&(S<=b)
        ride_y[q]=np.interp(S[q],[a,b],[sample(YY,a),sample(YY,b)])
    return np.column_stack([XX,YY,ZZ,HD,GR,CURV,WD,BANK,WOOD,LIP,ALT_X,ride_y,ALT_Z,ALT_H,ALT_V,ALT_W,ALT_K,ALT_B])

def frame(s,alternate=False):
    h=sample(ALT_H if alternate else HD,s);return yaw(-h)
def ledge(s):
    return sum((side*gate(s,sa,sb,8.) for sa,sb,side in LEDGES),start=0.)

# A single, continuous sight line drives the slope, planted areas and outcrops.
# Work in station space, not in scatter order: each bank can open independently
# and all density transitions span several seconds of riding. Never edit pathmap.
def aspect(s):
    side=np.sin(s*.016)*.29+.06
    side+=.49*gate(s,5,88,35)-.52*gate(s,486,650,50)+.43*gate(s,964,1185,42)-.35*gate(s,1228,1430,56)+.73*gate(s,1445,1585,25)-.64*gate(s,1765,1920,43)+.56*gate(s,2079,2120,55)
    return side

def exposure(side):
    # The outer verge faces the line of approach to a turn. Long glades take
    # precedence over short changes of heading in a series of switchbacks.
    turn=sample(HD,S-26)-sample(HD,S+14)
    valley=aspect(S)+.34*np.sin(S*.022+ROUND*1.72)+.34*turn
    reveal=smooth(-.25,.28,side*valley)
    col=np.zeros_like(S)
    for s,h in RAMPS:
        col=np.maximum(col,gate(S,s-4,s+44,32)*min(.96,.42+.34*h))
    for a,b in BRIDGES:
        col=np.maximum(col,gate(S,a-10,b+27,43))
    # Keep some enclosed stretches, particularly on the woodcutters' trail.
    grove=gate(S,227,268,45)+gate(S,410,451,39)+gate(S,966,1064,52)+gate(S,1357,1419,49)+gate(S,1940,1984,34)+gate(S,2123,2167,34)
    view=np.maximum(reveal,col)*(.99-[.87,.49,.55,.56][ZONE]*grove)
    for a,b,lip in LEDGES:
        g=gate(S,a-7,b+19,44)
        view=np.maximum(view,g) if side==lip else view*(1.-g)
    view=np.maximum(view,smooth(2314.,2376.,S))
    return gaussian_filter1d(view,7./STEP)

WINDOWS=[exposure(-1),exposure(1)]
def vista(s,x):
    return np.where(np.asarray(x)<0.,sample(WINDOWS[0],s),sample(WINDOWS[1],s))

# Shared shore elevations for the near terrain and the outer valley mesh.
# A sequence of pools, separated by rocky steps. Nearly level water along
# the long axis of each pool, even though the road descends quite rapidly.
POOL_BASE=gaussian_filter1d(YY,48./STEP,mode='nearest')
POOL_BASE=POOL_BASE-[31.,51.,33.,49.][ZONE]
POOL_STEP=46.
POOL_Y=POOL_BASE-np.sin(POOL_BASE*(TAU/POOL_STEP))*(POOL_STEP/TAU)

def ground_y(s,x):
    w=sample(WD,s);u=np.abs(x);r=np.maximum(0,u-w);edge=smooth(w*.54,w+.8,u);sway=np.sin(.119*s+x*.25)+np.sin(s*.16+1.31*x)*.38
    side=aspect(s)
    shoulder=np.where(x*side>0,1,-1);sl=np.abs(side)**1.08; steep=(np.where(shoulder>0,-1.,1.)*sl+.082)*(.88+.28*np.sin(.049*s))
    dy=np.minimum(r,16)*steep+np.maximum(0,r-16)*steep*.6
    dy+=.082*(np.minimum(r,3))+np.sin(s*.094+x*.16)*np.minimum(r*.13,2.5)+(.21*np.sin(s*1.385+x*.23)+.33*np.cos(s*.635+x*.65)+sway*.54)*smooth(0,3.5,r)
    bank=sample(BANK,s)*np.clip(x,-w-.6,w+.6);curve=np.abs(sample(CURV,s)); outside=smooth(-.01,.1,bank)
    curb=(.07+.09*np.sin(s*.4+x*.96)+np.minimum(.22,curve*9)*outside)*edge*(1-sample(WOOD,s))
    ripple=(.019*np.sin(x*4.2+np.sin(s*.4))+.013*np.cos(x*4.56+s*2.48)+.009*np.sin(x*15.-s*1.54))
    # Keep the staging decks close to grade; only the gorge opens into a deep valley.
    depth=sample(DITCH,s);valley=gate(s,690,838,10)+gate(s,1599,1754,10)
    under=dy*smooth(0,1.8,r)-depth*(1+smooth(6,25,u)*.64)
    mount=(u-39+6*np.sin(s*.084))*.46
    cliffs=4.1*np.sin(x*.069+s*.061)+1.9*np.cos(x*.105-s*.067)+1.8*np.sin(.283*s+.17*x)+.63*sway
    channel=smooth(13,21,np.abs(s-762+6*np.sin(x*.122)))*smooth(11,20,np.abs(s-1673+7*np.cos(x*.142)))
    canyon=-22.5+np.maximum(0,mount)*1.12+cliffs
    canyon=mix(canyon,sample(POOL_Y,s)-sample(YY,s)-4.+cliffs*.52,1.-channel)
    under=mix(under,canyon,valley)
    # Round off the shoulder into a downslope. Keep the driveable surface,
    # stakes, ramps, junctions and the first metre of verge at original grade.
    view=vista(s,x)
    apron=-np.maximum(r-1.4,0.)*(.59+.13*np.cos(.036*s+.028*x))
    apron+=smooth(2.,29.,r)*(.60*cliffs+.57*sway)
    under=mix(under,np.minimum(under,apron),smooth(.16,.95,view)*smooth(1.2,6.6,r))
    if ZONE:
        wall=ledge(s);fall=np.clip(wall*np.sign(x),0.,1.);solid=np.clip(-wall*np.sign(x),0.,1.)
        cut=r+.12*np.sin(s*1.7+x)+.085*sway
        # The switchback is chiseled out of the face. A narrow lip and a long vertical drop
        # read clearly even from eye height. Ridgelines stand opposite the open edge.
        deep=[0.,78.,46.,54.][ZONE]; wav=.5+.32*np.sin(s*.063)+.18*np.sin(s*.26+x*.41)
        abyss=-(deep*(.9+.09*wav))*smooth(.26,3.8,cut)**1.42+3.3*smooth(4.,15.,r)*sway
        abyss+=smooth(17.,67.,r)*(deep*.19+5.*sway+15.*np.sin(s*.052+x*.039))
        wallheight=[0.,18.,10.,13.][ZONE]
        bluff=(wallheight*(.75+.43*wav)+1.3*sway)*smooth(.16,5.+wav*3.,cut)**.88
        bluff+=smooth(4.,38.,r)*(12.+cliffs)+.16*np.maximum(r-21,0.)
        if ZONE==2:
            drifts=(1.2+.56*sway+.4*np.cos(s*.21+x))*smooth(.02,2.83,cut)+smooth(2,15,r)*(3.+2.6*np.sin(s*.092+x*.15))
            under+=drifts*(1-smooth(0,4.,depth))
        elif ZONE==3:
            mesa=(2.2+3.6*np.sin(s*.031+x*.064)+.32*cliffs)*smooth(.18,9.,r)
            under=mix(under,mesa+3.7*smooth(9.,34.,r),.67*(1.-smooth(0,3.,depth)))
        if ZONE==1:
            # Keep the down-slope side well under the sight line even where
            # two ledges meet the broad approach to a timber bridge.
            slope_end=sum((np.maximum(0.,np.sign(x)*side)*gate(s,sa,sb,75.) for sa,sb,side in LEDGES),start=0.)
            under-=np.clip(slope_end,0.,1.)*np.maximum(under+np.minimum(r*1.25,65.),0.)*smooth(7.,48.,r)
        under=mix(under,bluff,solid);under=mix(under,abyss,fall)
    # Do not leave a wall at the end of a bridge or snow drift. Submerge
    # the outer strip so it overlaps the basin without a visible cut edge.
    shore=sample(POOL_Y,s)-sample(YY,s)
    low=shore-11.+.58*cliffs
    under=mix(under,np.minimum(under,apron),smooth(3.,16.,r)*smooth(.43,.96,view))
    under=mix(under,low,smooth(49.+cliffs,114.,u))
    return sample(YY,s)+bank+curb+ripple*(1-sample(WOOD,s))+under-.15*sample(WOOD,s)

def world(s,x=0,h=0,terrain=False,branch=False):
    a,b,c,d,e=(ALT_X,ALT_Y,ALT_Z,ALT_H,ALT_B) if branch else (XX,YY,ZZ,HD,BANK)
    if terrain:a,c,d=BASEX,BASEZ,BASEH
    hd=sample(d,s)
    y=ground_y(s,x) if terrain else sample(b,s)+sample(e,s)*x
    close=np.clip(x,-13,13)
    return np.stack(np.broadcast_arrays(sample(a,s)+np.cos(hd)*close+(x-close),y+h,sample(c,s)+np.sin(hd)*close),axis=-1)
def heading_at(s):return sample(HD,s)
def width(s):return sample(WD,s)
def timber(s):return any(a-.2<=s<=b+.2 for a,b in BRIDGES)

def terrain():
    x=np.r_[0,.47,.94,1.41,1.88,2.35,2.82,3.29,3.76,4.23,4.70,5.17,5.64,6.2,6.85,7.6,8.5,9.6,10.9,12.4,14.4,17.2,20.8,25,31,39,49,64,88,128]
    if ZONE:
        # Extra vertical resolution across the cliff lip.
        x=np.r_[x[:13],6.,6.45,6.93,7.55,8.4,9.6,11.,13.,16.,20.,25.,32.,41.,53.,67.,83.,104.,132.,168.]
    x=np.r_[-x[:0:-1],x]
    s=np.arange(START,POST+.01,1.);q=len(x);a,b=np.meshgrid(x,s);ps=world(b,a,terrain=True)
    norms=unit(np.cross(np.gradient(ps,axis=1),np.gradient(ps,axis=0)));shade=np.ones_like(a);sides=abs(a)-width(b)
    shade*=1-smooth(-.92,.83,sides)*.22
    if not ZONE:shade*=1-.57*gate(b,945,1425,85)*smooth(1.,6.,sides)*.6
    shade*=1-.6*smooth(0,6,sample(DITCH,b));cloud=smooth(0,1,np.sin(b*.026-.71)+.28*np.sin(b*.072))
    color=np.stack([shade,cloud,smooth(2,18,sides),np.ones_like(a)],axis=-1)
    uv=np.stack([a,b],axis=-1);uv2=np.stack([width(b),sample(DITCH,b)],axis=-1)
    for chunk in range(-1,round(POST/CHUNK)):
        start=chunk*CHUNK-START;i=slice(start,start+CHUNK+1);geom=Model();geom.add('ground',ps[i],grid_f(q,CHUNK),norms[i],uv[i],color[i].reshape(-1,4),uv2[i])
        if chunk in (-1,POST//CHUNK-1):
            # Taper both ends into the basin. Without a wooded screen a
            # square cut behind the finish camp is visible from the last jump.
            back=chunk==-1
            end=0 if back else -1
            d=np.arange(0.,186.,6.)[:,None]
            land=np.tile(ps[end],(len(d),1,1))
            land[:,:,2]+=d*(1. if back else -1.)
            foot=POOL_Y[end]-17.+np.sin(x*.05+d*.07)*4.
            land[:,:,1]=mix(land[:,:,1],foot,smooth(0.,165.+12.*np.sin(x*.061),d))
            light=unit(np.cross(np.gradient(land,axis=1),np.gradient(land,axis=0)))
            geom.add('foothill',land,grid_f(q,len(d)-1),-light if back else light,
                     col=(.96,.36,.53,1.))
        yield chunk,geom

if __name__=='__main__':
    from PIL import Image,ImageDraw
    im=Image.new('RGB',(2300,600),'#0b2626');d=ImageDraw.Draw(im)
    for x,z,c in [(XX,ZZ,'#abcb2a'),(ALT_X,ALT_Z,'#db7626')]:
        d.line(list(zip((28-z)*1.,x+230)),fill=c,width=3)
    for s in range(0,2401,100):d.text((28-sample(ZZ,s),sample(XX,s)+232),str(s))
    im.save(test/'plan.png');print(np.min(XX),np.max(XX),np.min(ZZ));
