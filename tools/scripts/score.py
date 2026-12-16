"""Falltrace / Timberline. Original, model-free DSP soundtrack + foley.
44.1 kHz. Synthesized instruments, equal-length intensity stems, deterministic field noise.
"""
import numpy as np, scipy.signal as sig, scipy.ndimage as ndi, soundfile as sf,math,sys
from pathlib import Path
root=Path(__file__).resolve().parents[1];out=root.parent/'game'/'audio'
SR=44100;TAU=2*np.pi;R=np.random.default_rng(5910);un=R.uniform
f32=np.float32
def tvec(d):return np.arange(round(d*SR),dtype=f32)/SR
def noise(n):return R.standard_normal(n,dtype=f32)
def filt(x,f,kind='lowpass',order=2):return sig.sosfilt(sig.butter(order,f,kind,output='sos',fs=SR),x,axis=0).astype('f')
def band(x,a,b):return filt(x,[a,b],'bandpass')
def norm(x):return x/max(.00001,np.max(abs(x)))
def hz(midi):return 440*2**((midi-69)/12)
def osc(f,t,p=0.):return np.sin(t*TAU*f+p)
def msin(m,t):return osc(hz(m),t)
def save(name,a,peak=.75,cyclic=False):
    if cyclic:
        k=round(SR*.38);f=np.linspace(0,1,k,dtype='f');f=f[:,None] if a.ndim==2 else f;a[:k]=a[:k]*np.sqrt(f)+a[-k:]*np.sqrt(1.-f);a=a[:-k]
    else:
        k=min(512,len(a)//8);f=np.linspace(0,1,k,dtype='f');f=f[:,None] if a.ndim==2 else f;a[:k]*=f;a[-k:]*=f[::-1]
    a=norm(a)*peak
    with sf.SoundFile(out/(name+'.ogg'),'w',SR,channels=(a.ndim),format='OGG',subtype='VORBIS',compression_level=.28) as file:
        for start in range(0,len(a),2048):file.write(a[start:start+2048])
    print(name,len(a)/SR,'peak %.2f, rms %.3f'%(np.max(abs(a)),np.sqrt((a*a).mean())),flush=True)
def paint(a,s,x,pan=0.,g=1.,wrap=False):
    p=round(s*SR)%len(a);l=min(len(x),len(a)-p);v=np.array([np.sqrt(1-pan),np.sqrt(1+pan)],dtype=f32)*g
    add=x[:,None]*v if x.ndim==1 else x*v
    a[p:p+l]+=add[:l]
    if wrap and p+l==len(a):a[:len(x)-l]+=add[l:]
def env(t,a,d,r=0.):return (1-np.exp(-t/a))*np.exp(-t/d)*np.minimum(1,(t[-1]-t)/max(.0001,r))
def interp(t,rate):return np.interp(t,np.linspace(0,t[-1],int(rate*t[-1])+3),R.random(int(rate*t[-1])+3)).astype('f')
def pan_noise(t,a,b,relation=.62):
    v0=band(noise(len(t)),a,b);v1=band(noise(len(t)),a,b);return np.stack((v0+v1*(1-relation),v0-v1*(1-relation)),axis=1)
def tone(t,f,end,bend=26):return np.sin(TAU*(end*t+(f-end)*(1-np.exp(-t*bend))/bend))
def hat(d=1.,hi=1.):
    t=tvec(.31*d);x=band(noise(len(t)),6240*hi,13600);y=osc(8361*hi,t)+.41*osc(6357*hi,t)+.45*osc(9462*hi,t);return norm((x+.139*y)*env(t,.00048,.028*d))
def snare():
    t=tvec(.49);s=band(noise(len(t)),1860,9601);s2=band(noise(len(t)),1048,3438)
    return norm(np.tanh(tone(t,413,199,105)*env(t,.001,.063)*1.28+tone(t,723,329)*env(t,.0014,.03)*.61+s*env(t,.0067,.081)*1.48+s2*env(t,.002,.066)*1.57))
def kick():
    t=tvec(.48);return norm(np.tanh(1.88*(tone(t,211,49,45)*env(t,.0015,.092)+.2*band(noise(len(t)),2420,4220)*env(t,.001,.012))))
def room(a,delay,gain,cross=.42):
    p=round(delay*SR);v=1.-cross;a+=gain*(v*np.roll(a,p,axis=0)+cross*np.roll(a[:,::-1],p+int(.008*SR),axis=0));return a
def saw(t,f):return (t*f%1*2-1)
def warm(t,f):return np.arcsin(osc(f,t))
def regular(t,f,k=4):
    return sum((1-np.cos(2*np.pi*h*.27))*osc(f*h,t,.12*h)/h for h in range(1,k+1))

def score():
    global R
    R=np.random.default_rng(5910)
    bars=64;beat=60./168.;mn=round(beat*SR);L=round(bars*beat*4*SR);print('length',L,flush=True)
    def track():return np.zeros((L,2),dtype='f')
    def note(dst,pos,s,g=1.,pan=0.):paint(dst,pos*beat,s,pan,g,True)
    def pad(m):
        t=tvec(beat*5.5);f=hz(m);e=(1.-np.exp(-t/.34))*np.minimum(1.,(t[-1]-t)/.57)*(.93+.07*osc(.84,t));a=[]
        for i in [1,-1]:
            z=.33*saw(t,f*.994)+.4*warm(t,f*(1+.0027*i))+.42*warm(t,f*(1-.004*i))+.23*osc(1.997*f,t)+.089*osc(f*3.996,t)
            a.append(filt(z,809)*e)
        return np.stack(a,axis=1)
    def bass(m,l):
        t=tvec(beat*l);f=hz(m);e=env(t,.008,3.93,.039)
        sub=osc(f,t)+.18*osc(f*2,t)+.21*warm(t,f);zz=.62*saw(t,2.014*f)+.58*saw(t,1.985*f)+.54*osc(f*3,t)
        return np.tanh(sub+.53*filt(zz,438)*(.39+.69*np.exp(-t*7)))*e
    def pluck(m,d):
        t=tvec(d*beat);f=hz(m);e=env(t,.004,.21,.042);st=(.72*warm(t,f)+.48*warm(t,.997*f)+.123*osc(2.0023*f,t)+.15*osc(3.002*f,t)+.073*osc(4.004*f,t))*e
        return np.tanh(.86*st+filt(saw(t,f*2.001),1198)*.52*env(t,.006,.052))
    def melody(m,d):
        t=tvec(d*beat);f=hz(m);e=env(t,.037,1.21,.115);v=t+np.sin(TAU*5.19*t)*.000066
        return np.tanh(.78*(warm(v,f)+.58*warm(v,f*.995)+.51*regular(v,f*1.004,4)))*e
    def swell():
        t=tvec(beat*9);u=norm(pan_noise(t,1700,8900,.49));r=np.exp(-np.abs(t-4*beat)*2.06);w=norm(pan_noise(t,440,1240,.71));return (u*.82+w*.57)*r[:,None]
    # D minor / Bb Lydian color. A 64-bar dynamic break with live hat variations and two drops.
    chords=[(31,[55,62,65,69]),(34,[58,62,65,72]),(38,[57,62,65,69]),(36,[55,60,64,69]),(34,[53,58,62,69]),(36,[55,60,62,64]),(38,[57,62,65,72]),(33,[52,57,60,67])]
    pad_bus=track();key_bus=track();low=track();high=track();drums=track();lead=track()
    k=kick();sn=snare();cym=swell()
    for bar in range(bars):
        j=bar*4;part=bar//8;b=bar%8;root,keys=chords[(bar//2)%8];intense=part in (1,2,3,6,7)
        if part==4:root,keys=chords[(bar//2+4)%8]
        for i,no in enumerate(keys):note(pad_bus,j,pad(no),.068 if not intense else .053,[-.44,.28,-.14,.46][i]);
        if part in [1,6] or part in [2,7] and b<4:
            motif=[(74,1.41),(72,.47),(69,1.52),(65,1.84),(67,.74),(69,1.04),(72,.94),(69,1.46),(77,1.62),(76,.54),(74,1.46),(72,1.6),(69,.86),(67,.73),(65,1.2),(69,1.4)]
            for ix,t0 in enumerate(([.5,2.23,3.] if b%2==0 else [1.])[0:]):
                m,d=motif[(b//2*4+ix+(0 if b%2==0 else 3))%16];note(lead,j+t0,melody(m,d),.106 if part!=7 else .083,.114*(-1)**b)
        pat=([0,3,2,1,0,2,3,1]if b%2==0 else[2,1,0,1,2,3,1,2]);
        for i,nn in enumerate(pat):
            if part==4 and i%3!=0:continue
            step=i*.5+(.012 if i%2 else 0);shift=12 if ((i==0 and bar%4==3)or part==4) else 0
            note(key_bus,j+step,pluck(keys[nn]+shift,1.55),(.085 if i%3==0 else .058)*un(.84,1.13),un(-.56,.56))
        if b in (7,3):note(high,j,cym,.18 if b==7 else .081)
        kicks=[0,2.5] if b%2==0 else [0,1.75,2.5]
        if b in (3,6):kicks=[0,.75,2.5,3.75]
        if part in (0,4):kicks=[0,2.5] if b%2==0 else [0,2.75]
        if part==4 and b<4:kicks=[]
        if b==7:kicks=[0,1.75,2.5]
        for x in kicks:note(drums,j+x,k,.586 if x in (0,2.5)else .44)
        for t0 in ([1.,3.] if part!=4 else ([3.] if b>=3 else [])):
            note(drums,j+t0,sn,.35)
            note(high,j+t0+.0063,snare(),.207,-.23 if t0>2 else .29)
        if part!=4:
            for t0 in ([.75,1.75,3.5]if b%2==1 else[1.75,2.25]):note(high,j+t0+.014,snare(),un(.04,.079),.16)
        if b==7:
            for t0 in [2.75,3.,3.25,3.5,3.625,3.75]:note(high,j+t0,snare(),un(.131,.199),un(-.21,.22))
        bassline=[(0,0,1.38),(1.5,0,.46),(2.,12,.33),(2.5,0,1.375)]if b%2==0 else [(0,0,.7),(.75,0,.62),(1.5,7,.38),(2,0,.44),(2.5,0,.7),(3.25,12,.52)]
        if part in (0,4):bassline=[(0.,0,2.37),(2.49,0,1.45)]
        for x,m,d in bassline:note(low,j+x,bass(root+m,d),.295 if part!=4 else .178)
        for i in range(16):
            if part==4 and b<5 and i%4!=2:continue
            step=i*.25+.015*(i%2);h=hat(un(.71,1.22)if i%4!=2 else un(1.44,3.54),un(.8,1.17));note(high,j+step,h,[.108,.035,.154,.058][i%4]*un(.77,1.09),[-.26,.34,.24,-.52][i%4]);
            if i%4==2:note(drums,j+step,h,.062,.474)
    print('mixing',flush=True)
    room(key_bus,beat*.75,.41,.68);room(key_bus,beat*1.5,.28,.52);room(key_bus,beat*3,.16,.94);room(lead,beat*.75,.34,.96);room(lead,beat*1.5,.27,.72);room(lead,beat*3.03,.14,.65)
    for l in [.036,.072,.137,.22]:room(pad_bus,l,.15,.83)
    t=(np.arange(L)%mn).astype(f32)/mn;duck=(.58+.42*(1.-np.exp(-t*5)))[:,None];base=(pad_bus+key_bus)*duck+drums+low*duck
    top=high+filt(lead,5830)*duck
    save('lp_timberline',np.tanh(base*1.32),.784);save('lp_overdrive',np.tanh(top*1.15),.665)
    # A beatless, filtered overture in the paddock
    x=pad_bus[:mn*64]*1.27+key_bus[:mn*64]*.84+filt(low[:mn*64],124)*.186
    save('lp_overture',np.tanh(x*1.5),.584)

def ambient():
    t=tvec(11.38)
    breeze=norm(pan_noise(t,94,863,.48));rustle=norm(pan_noise(t,540,3480,.41));w=np.clip(.71*interp(t,2)+.29*interp(t,9),.12,1.)
    save('lp_wind',(breeze*.8+w[:,None]*rustle*.23+norm(pan_noise(t,39,218,.83))*.69)*(.55+.63*interp(t,3))[:,None],.83,True)
    t=tvec(8.38)
    grit=norm(pan_noise(t,94,244,.78))*.64+norm(pan_noise(t,490,1600,.81))*.29+norm(pan_noise(t,1780,5400,.52))*.19
    hub=np.zeros_like(grit);rattle=np.zeros_like(grit);planks=norm(pan_noise(t,91,350,.8))*.36
    for i in range(1600):
        tt=tvec(un(.008,.037));x=band(noise(len(tt)),530,un(1745,11100));e=env(tt,.00052,un(.002,.005));tone0=osc(un(58,441),tt);paint(grit,un(0,8.38),(x+.46*tone0)*e,un(-.62,.62),un(.082,.52))
    for i in range(648):
        u=tvec(.019);s=(.26*noise(len(u))+.31*osc(3436,u)+.45*osc(1816,u)+.322*osc(936,u))*env(u,.00028,.00197);paint(hub,i/78.91+un(-.00014,.00014),s,.12,un(.19,.36)*(1+.14*math.sin(i*.14)))
    for i in range(540):
        u=tvec(.05);a=un(467,978);x=(band(noise(len(u)),2600,7430)+.51*osc(a,u)+.56*osc(2.81*a,u))*env(u,.00061,un(.0012,.0054));paint(rattle,un(0,8.38),x,un(-.35,.38),un(.16,.83))
    for i in range(730):
        u=tvec(.082);x=(.73*osc(un(112,185),u)+.54*osc(un(318,480),u)+.84*band(noise(len(u)),490,3100))*env(u,.00087,un(.0038,.011));paint(planks,i/86.+un(-.0015,.0015),x,un(-.18,.18),un(.19,.46)*(1.87 if i%9==0 else 1))
    save('lp_hub',filt(hub,9600),.54,True);save('lp_chain',rattle,.71,True);save('lp_gravel',grit*(.78+.47*interp(t,17))[:,None],.86,True);save('lp_planks',planks,.77,True)
    brake=(norm(pan_noise(t,1640,6950,.8))*.57+norm(pan_noise(t,242,1533,.69))*.64)*(.6+.77*interp(t,17))[:,None];brake+=(.054*osc(936,t,3.2*osc(4.3,t))+.031*osc(1957,t,1.18*osc(5.7,t)))[:,None]*interp(t,3)[:,None]
    save('lp_brake',brake,.684,True)
    rain=norm(pan_noise(t,143,550,.55))*.34+norm(pan_noise(t,460,4860,.23))*.56+norm(pan_noise(t,6640,13200,.23))*.35;save('lp_rain',rain,.56,True)
    t=tvec(24.38);breeze=norm(pan_noise(t,182,783,.58));v=norm(pan_noise(t,930,4028,.53));x=(breeze*.53+v*.18)*(.74+.37*interp(t,.6))[:,None];
    for i in range(9):
        f=un(1710,3410);p=un(-.7,.7);start=un(.72,22.31)
        for k in range(R.integers(1,5)):
            d=un(.084,.198);u=tvec(d);s0=tone(u,f*un(.85,1.),f*un(1.03,1.42),13)*np.maximum(0,np.sin(np.pi*u/d))**1.6;paint(x,start+.21*k,s0,p,un(.032,.123))
    save('lp_pines',room(x,.141,.18),.45,True)

def foley():
    def chord(name,pitches,d=.43,g=.64,sep=.054):
        a=np.zeros((round(SR*d),2),dtype='f')
        for i,f in enumerate(pitches):
            t=tvec(d);w=osc(f,t)+.19*osc(f*2,t)+.17*osc(f*3.06,t);paint(a,sep*i,w*env(t,.0036,d*.24,.05),.18*(-1)**i,.588)
        save(name,room(a,min(.138,d*.28),.124),g)
    chord('tick',[988],.126,.51);chord('green',[1174,1760],.481,.58,.016);chord('line',[587,880,1174],.47,.52,.045);chord('finish',[293.66,440,587,739.99,880,1174],2.78,.65,.135)
    t=tvec(.86);s=norm(pan_noise(t,370,5670,.34));save('rush',s*np.exp(-np.abs(t-.23)*6.11)[:,None],.85)
    t=tvec(1.19);s=norm(pan_noise(t,67,1277,.52));s2=norm(pan_noise(t,1380,6230,.31));z=(s*.78+s2*.375)*np.exp(-abs(t-.233)*6.49)[:,None]+(.36*tone(t,226,61,4)*env(t,.024,.258))[:,None];save('flow',z,.81)
    for j in range(4):
        t=tvec([.179,.38,.55,1.15][j]);a=norm(band(noise(len(t)),78,390));b=norm(band(noise(len(t)),412,5462));w=tone(t,143,50+4*j,36);s=(a+.61*w)*env(t,.0025,.052+j*.015)+.79*b*env(t,.002,.046+.021*j)
        for i in range(4+8*j):
            u=tvec(.055);q=(osc(un(440,2280),u)+.71*noise(len(u)))*env(u,.00043,.0073);p=round(SR*un(.005,[.055,.179,.27,.56][j]));s[p:p+len(q)]+=q*un(.04,.265)
        if j==3:s+=.71*(np.roll(s,int(SR*.163))+.41*np.roll(s,int(SR*.342)))+.38*norm(band(noise(len(t)),346,4130))*env(t,.052,.254)
        if j==0:s=filt(s,470,'highpass')
        save(['shift','land','hit','wipe'][j],np.tanh(s*1.53),.84)
if __name__=='__main__':
    for x in [ambient,foley,score]:
        if len(sys.argv)==1 or x.__name__ in sys.argv[1:]: x()
