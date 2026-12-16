"""Original downhill bike family and articulated first-person viewmodel. No downloaded meshes."""
from geometry import *
from textures import Image,ImageDraw,ImageFont,inkfont,symbol,text,LIME,ORANGE,BLACK,PAPER,ui
lib=Library();PALE='d1dcda';SHADOW='0e1417';DARK='20272b';RUBBER='201f1f';AL='838986';STEEL='aeb5b9';GOLD='dd963a';GUN='43484d';BOLTS='bfc5c6';IVORY='e7e5d8';INK='13191a';NEON='daff26';RED='fd4922';BLUE='277ab6'
STEM=v([0,1.089,-.32]);BAR=STEM+v([0,.046,-.056]);F_AX=v([0,.369,-.648]);R_AX=v([0,.369,.642]);BB=v([0,.39,.185]);HEAD=STEM+v([0,-.159,-.064]);NUT='bright'

def decals():
    tex=Image.new('RGBA',(2048,1024));d=ImageDraw.Draw(tex)
    for j,c in enumerate((PAPER,BLACK,LIME)):
        symbol(d,5,12+176*j,178,c);text(d,(205,69+176*j),'FALLTRACE',188,c,'lm');
        for k in range(3):d.polygon([(954+40*k,j*176+15),(979+40*k,j*176+15),(937+40*k,j*176+149),(914+40*k,j*176+149)],c)
        symbol(d,1157,6+j*176,180,c)
        text(d,(1648,67+176*j),'VECTOR',174,c)
    for k,c in enumerate((PAPER,LIME)):
        text(d,(318,609+k*151),'V E R T   /   0 1',108,c);text(d,(1021,602+k*151),'FT    35.0    /    800',83,c,bold=True)
    for k in range(6):text(d,(1520+(k%3)*205,620+188*(k//3)),f'0{k+1}',190,PAPER)
    for i in range(32):
        x=5+i*42;d.rectangle((x,884,x+6,974-34*(i%4!=0)),fill=PAPER)
    tex.save(ui/'transfer.png')
    # Seamless rubber and glove nap detail.
    rand=np.random.default_rng(6);a,b=np.mgrid[0:512,0:512];h=rand.normal(0,.25,(512,512))+.42*np.cos((a+b)*np.pi/4)*np.sin((a-b)*np.pi/4)
    im=Image.fromarray(np.clip(122+76*h,0,255).astype('uint8'));im.save(ui/'weave.png')

def decal(o,p,axis,up,kind=0,c=0):
    box=[(0,c*176,1106,175+c*176),(1154,c*176,1369,175+c*176),(1371,c*176,1985,175+c*176),(0,542+151*c,649,677+151*c),(676,546+151*c,1360,675+151*c),(0,852,1344,977),(1419+205*(c%3),540+188*(c//3),1621+205*(c%3),719+188*(c//3))][kind]
    o.panel('transfer',p,axis,up,WHITE,tuple(v(box)/v([2048,1024,2048,1024])))

def bolt(o,p,n,r,mat='bright',color=BOLTS):
    o.rod(mat,p,p+n*r*.24,r,color,12);o.rod('rubber',p+n*r*.22,p+n*r*.29,r*.54,SHADOW,6)
def collars(o,p,n,rows,s=18):
    for a,b,w,c,mat in rows:o.rod(mat,p+n*a,p+n*b,w,c,s)
# A full mechanical kit is built for each bike. Wheel, damper, brake and glove
# pivots go in the same file as the geometry so the viewmodel can use them too.
SPECS=json.loads((art.parent/'game'/'bikes.json').read_text())
TOP=unit(Y+.61*Z);UP=unit(.61*Y-Z)

def stickers():
    t=Image.new('RGBA',(2048,1024));d=ImageDraw.Draw(t)
    for j,r in enumerate(SPECS):
        y=156*j+66;cc='#'+r['paint'];c=PAPER if j!=3 else '#ffffff'
        # Centered logotype, large number, lighter name and spec for tire and fork.
        text(d,(350,y),r['code'],155,c)
        text(d,(834,y),f'0{j+1}',168,c)
        text(d,(1233,y),r['code'],123,BLACK)
        text(d,(1770,y),['ENDURO   /   29','STORM   /   2.8','CARBON   /   35','SINGLE   /   26','POWER   /   E','DH   /   215'][j],79,c,bold=True)
        for x0 in (3,674):
            for k in range(3):
                x=x0+k*11;d.polygon([(x,y+39),(x+7,y+39),(x+32,y-39),(x+25,y-39)],cc)
    t.save(ui/'spec.png')
    t=Image.new('L',(1024,128));d=ImageDraw.Draw(t)
    for x in range(10):text(d,(102.4*(x+.5),57),str(x),155,255,bold=True)
    t.save(ui/'digits.png')

def mark(o,p,axis,up,j,k=0):
    a,b=[(0,712),(735,935),(947,1503),(1510,2044)][k]
    o.panel('spec',p,axis,up,WHITE,(a/2048,(156*j+2)/1024,b/2048,(156*j+148)/1024))

def wheel(kind):
    o=Model();j=100
    wall=['242626','956a48','15191a','b08255','242129','35312b'][kind]
    # front radius is exact; the rear assembly is scaled radially about the hub
    scale=SPECS[kind]['radius']/370; thick=[1.,1.23,.87,.98,1.04,1.42][kind]
    inner=[.29,.291,.242,.292,.273,.28][kind]
    profile=[(-.017,inner),(-.022,.307),(-.021,.323),(-.03,.331),(-.0334,.345),(-.026,.36),(-.016,.364),(0,.365),(.016,.364),(.026,.36),(.0334,.345),(.03,.331),(.021,.323),(.022,.307),(.017,inner)]
    def strip(a,b,mat,c):
        xx,rr=np.array(profile[a:b]).T;aa=np.linspace(0,TAU,j+1)[:,None];r=np.cos(aa)*Y+np.sin(aa)*Z
        p=rr[None,:,None]*r[:,None,:]*scale+X*xx[None,:,None]*thick
        uv=np.stack(np.broadcast_arrays(np.linspace(0,2,len(xx))[None,:],aa*2),axis=-1)
        o.add(mat,p,grid_f(len(xx),j)[:,::-1],None,uv,c)
    strip(2,6,'rubber',wall);strip(5,10,'rubber','222526');strip(9,13,'rubber',wall)
    rim=AL if kind==3 else ('313639' if kind in (1,4) else '16191c')
    strip(0,3,'satin',rim);strip(12,15,'satin',rim);o.ring('satin',N,X,inner*scale+.005,.015,rim,80,9)
    count=[64,52,72,56,64,48][kind]
    for side in [-1,1]:
        o.ring('rubber',side*X*.032*thick,X,.343*scale,.001,'464439' if kind not in (1,3) else 'ba936d',72,4)
        o.ring('coating',side*X*.022*thick,X,[.31,.315,.274,.319,.301,.314][kind]*scale,[.0016,.004,.002,.002,.004,.005][kind],WHITE,86,4)
        o.ring('bright',side*X*.022*thick,X,.322*scale,.0007,'73736e',64,4)
    for i in range(count):
        turn=TAU*i/count;normal=m.cos(turn)*Y+m.sin(turn)*Z;tangent=np.cross(X,normal)
        for side in [-1,1]:
            flip=(i%2)*2-1;rot=rotate(X,turn)@rotate(Z,-side*.178)@yaw(side*.334*flip)
            p=normal*.366*scale+X*side*thick*(.009+.002*flip)+tangent*.004*side
            o.box('rubber',p,(.015*thick,.009,.014*64/count),'1b1c1a',rot)
            p2=unit(normal+.045*tangent)*.355*scale+X*side*.027*thick
            o.box('rubber',p2,(.011*thick,.012,.018*64/count),'1f201e',rotate(X,turn)@rotate(Z,-side*.62))
    if kind==2:
        for i in range(5):
            # swept, lens-section monocoque blades
            a=TAU*i/5;rad=rotate(X,a)@Y;st=rotate(X,a-.29)@Y*.246*scale
            pts=[rad*.019,rad*.059,rad*.116-Z*.0,mix(rad*.142,st,.77),st]
            o.tube('composite',pts,[(.026,.033),(.022,.029),(.016,.021),(.014,.023),(.024,.046)],DARK,14,True,(2,3),np.cross(X,rad))
            for side in [-1,1]:
                d=st+side*X*.016;o.beam('coating',d,d*.81+rad*.01,.007,.005,WHITE)
        o.rod('satin',X*-.033,X*.033,.056,INK,24)
    else:
        n=[32,32,0,28,24,36][kind]
        for i in range(n):
            turn=TAU*i/n;d=1 if i%2==0 else -1;normal=rotate(X,turn)@Y
            a=X*d*.034+rotate(X,turn+(.42 if (i//2)%2 else -.42))@Y*.031;b=normal*inner*scale+X*d*.005
            o.rod('bright',a,b,.0012 if kind!=4 else .0024,STEEL if kind==3 else '363b3d',5,caps=False)
            o.rod('bright',b-normal*.014,b,.0024,AL,6)
    for i in range(4):
        rot=rotate(X,i*TAU/4+.32);p=rot@Y*.343*scale+X*.0347*thick
        mark(o,p,-rot@Z*.132,rot@Y*.022,kind,3)
        if kind in (2,4):mark(o,rot@Y*.29*scale+X*.023*thick,-rot@Z*.156,rot@Y*.028,kind,0)
        for k in [0,1,2]:
            d=rotate(X,i*TAU/4+.594+.031*k);o.box('coating',d@Y*.305*scale+X*.0228*thick,(.001,.016,.004),WHITE,d)
    collars(o,N,X,[(-.066,.066,.015,DARK,'satin'),(-.0415,.0415,.022,GUN,'bright'),(-.038,-.033,.035,DARK,'bright'),(.033,.038,.035,DARK,'bright'),(-.021,.021,.024,WHITE,'coating')])
    for i in range(18):
        a=i*TAU/18;rot=rotate(X,a);rad=rot@Y
        o.box('bright',rad*.096-X*.043,(.0025,.014,.034),STEEL,rot)
        hole=rad*.096-X*.04155
        for k in [-1,1]:o.rod('rubber',hole+rot@Z*.009*k,hole+rot@Z*.009*k+X*.00015,.003,SHADOW,6)
        if i%3==0:
            a0=-X*.043+rad*.024;a1=-X*.043+rotate(X,a+.48)@Y*.092;o.beam('bright',a0,a1,.006,.013,GUN,X);bolt(o,a1,X,.004)
    return o

def fender(o,kind,a,r,first,last):
    w=.054 if kind==1 else .065
    outer='coating' if kind==1 else 'satin';h=r+.043
    for u in [-1,1]:
        p=[]
        for j in range(27):
            q=j/26.;rad=rotate(X,mix(first,last,q))@Y;f=a+rad*h
            p+=[f,f+X*w*u*.74-rad*.008,f+X*w*u-rad*.024]
            if j>0:
                o.beam('coating',prev,f+X*w*u-rad*.024,.009,.013,WHITE)
            prev=f+X*w*u-rad*.024
        o.add(outer,p,grid_f(3,26)[:,::u],None,None,INK if kind==5 else gray(.92))
        for ang in [.35,-.32] if a[2]<0 else [.48,1.28]:
            p=a+(w+.01)*u*X
            o.rod('satin',p,p+rotate(X,ang)@Y*(h-.016),.0042,AL,8)
    if a[2]<0:decal(o,a+Y*(h+.002),X*.055,-Z*.049,1,1 if kind==1 else 0)

def fork(kind):
    u=Model();lower=Model();axis=unit(F_AX-STEM+Z*.017);wide=[.057,.062,.055,.054,.058,.073][kind]
    ln=np.linalg.norm(F_AX-STEM+Z*.017);single=kind in (1,3,4);inverted=kind==5
    seal=ln-[.381,.388,.382,.352,.37,.407][kind]
    leg=[.025,.026,.024,.021,.024,.033][kind];chrome=[GOLD,'c8d1d2','61544e','b1baba','131319',GOLD][kind]
    for sg in (-1,1):
        p=STEM+sg*X*wide;n=axis;l=leg;first=.16 if single else -.003
        if inverted:
            collars(u,p,n,[(first,seal,l*1.08,'23282c','satin'),(.075,.32,l*1.09,WHITE,'coating'),(seal-.021,seal,l*1.12,INK,'rubber')],24)
            collars(lower,p,n,[(seal-.21,ln-.034,.0233,chrome,'bright'),(ln-.129,ln-.014,l,INK,'satin')],24)
            mark(u,p+n*.216+X*sg*l*1.11,-n*.184*sg,unit(np.cross(n,X))*.039,kind)
        else:
            collars(u,p,n,[(first,seal+.16,l*.74,chrome,'bright'),(first,first+.049,l*.82,GUN,'satin')],24)
            color=['1c2427','d1e2e2','161a1b','222728','18151c','1e2225'][kind]
            collars(lower,p,n,[(seal,ln-.019,l,color,'satin'),(seal-.015,seal,l*1.12,INK,'rubber'),(seal-.018,seal-.015,l*1.09,GUN,'bright'),(seal+.011,seal+.04,l+.0012,WHITE,'coating'),(ln-.1,ln-.05,l+.001,WHITE,'coating')],24)
            mark(lower,p+n*(seal+.16)+X*sg*(l+.0006),-n*.19*sg,unit(np.cross(n,X))*.044,kind,2 if kind==1 else 0)
        if kind in (4,5):
            a=p+n*(ln-.28)-Z*.036;b=p+n*(ln-.019)-Z*.034
            lower.beam('coating',a,b,.017,.063,WHITE,X);lower.beam('rubber',a-Y*.026-Z*.009,b+Y*.09-Z*.009,.014,.044,INK,X)
        pp=F_AX+sg*X*wide
        lower.tube('satin',[p+n*(ln-.085),p+n*(ln-.028),pp],[l*.91,l,.018],DARK,14)
        lower.rod('satin',pp-X*.019,pp+X*.019,.021,SHADOW,18);bolt(lower,pp+X*.019*sg,X*sg,.011)
        c='1186ce'if sg==-1 else 'e24921'
        q=p+axis*first
        collars(u,q,-n,[(-.011,.009,.023,'15181b','satin'),(.009,.013,.020,STEEL,'bright'),(.013,.023,.0188,c,'bright'),(.022,.025,.0132,DARK,'bright'),(.024,.03,.009,c,'bright')],20)
        bolt(u,q-n*.03,-n,.0052)
        for k in range(12):
            st=q+rotate(n,k*TAU/12)@X*.017-n*.018;u.rod('bright',st,st-n*.005,.0025,c,5)
        for j in range(4):
            i=ln-.135+.012*j;collars(lower,p,n,[(i,i+.005,l+.0006,WHITE,'coating')])
    for h in ([.17] if single else [.027,.17]):
        p=STEM+axis*h
        u.box('satin',p,(wide*2+.012,.032,.042),DARK,rotate(X,.41))
        for sg in [-1,1]:
            d=p+sg*X*wide;u.rod('satin',d-axis*.016,d+axis*.016,leg*1.11,DARK,16);bolt(u,d+Z*.026,Z,.004)
    p=F_AX+Y*(F_AX[1]+.032)+Z*.106
    if not inverted:
        lower.tube('satin',[p-X*wide-Y*.061+Z*.03,p-X*wide,p-X*.031+Y*.017,p+X*.031+Y*.017,p+X*wide,p+X*wide-Y*.061+Z*.03],[.013]*6,DARK,10)
    lower.box('satin',F_AX-X*.066+Y*.067+Z*.072,(.055,.07,.081),GUN,rotate(X,.59))
    if kind in (1,5):fender(lower,kind,F_AX,F_AX[1],-.94 if kind==1 else -.62,.88 if kind==1 else .34)
    return u,lower,axis

def flightdeck(o,kind):
    b=BAR; up=UP; top=TOP; R=rotate(X,m.atan2(TOP[2],TOP[1]))
    if kind==0:
        for sg in (-1,1):
            o.beam('coating',b+X*sg*.029+Y*.015,b+X*sg*.021+Y*.008+Z*.054,.01,.012,WHITE,X)
        decal(o,b+top*.023,X*.028,up*.023,1,2)
    if kind==1:
        # A liquid-filled trail compass, read from above: independent floating needle.
        p=b-X*.096+Y*.033-Z*.025
        o.rod('satin',p-Y*.036+Z*.024,p,.015,GUN,12)
        collars(o,p,top,[(-.006,.006,.039,INK,'rubber'),(.006,.01,.037,AL,'bright'),(.01,.013,.034,'111e23','satin')],40)
        for i in range(32):
            a=rotate(top,i*TAU/32)@up;w=.006 if i%4==0 else .003
            o.beam('satin',p+a*.031+top*.0135,p+a*(.031-w)+top*.0135,.0014,.0012,IVORY)
        needle=Model()
        for sg in (-1,1):needle.add('satin',[X*-.006,X*.006,up*.028*sg],[[0,1,2]],top,None,RED if sg==1 else IVORY)
        bolt(needle,N,top,.004)
        lib.add('needle',needle);data['compass']=(p+top*.015).tolist()
    if kind==2:
        # integrated flat aero deck; instrument is an emissive live speed readout
        h=b+top*.023+up*.024
        o.box('satin',h,(.126,.022,.065),INK,R);o.box('coating',h+top*.01,(.12,.005,.058),WHITE,R)
        o.box('rubber',h+top*.013,(.116,.003,.054),INK,R);o.panel('gauge',h+top*.015,X*.068,up*.043)
        for sg in (-1,1):
            for i in range(5):
                a=h+X*sg*.047+top*.015+up*(i-2)*.008;o.box('coating',a,(.012,.002,.003),WHITE,R)
    if kind==3:
        h=b+Y*.07+Z*.013
        o.rod('bright',h-X*.197,h+X*.197,.008,AL,18)
        o.rod('rubber',h-X*.127,h+X*.127,.025,INK,22)
        o.rod('coating',h-X*.113,h+X*.113,.027,WHITE,26)
        mark(o,h+top*.0272,X*.164,up*.039,kind,2)
        for sg in (-1,1):
            for i in range(2):
                st=h+sg*X*(.093+.009*i);o.rod('satin',st,st+sg*X*.004,.0276,INK,18)
    if kind==4:
        # concentric power gauge and outboard remote switches
        p=b+top*.027+up*.018
        collars(o,p,top,[(-.026,.005,.061,INK,'rubber'),(.005,.013,.059,WHITE,'coating'),(.013,.017,.057,'383345','satin'),(.017,.02,.054,'0c0d14','satin')],64)
        o.panel('meter',p+top*.0207,X*.105,up*.105)
        for i in [-1,1]:
            s=b+X*.154*i+Y*.035;o.box('satin',s,(.043,.035,.05),GUN,R)
            for j in [-1,1]:
                a=s+top*.018+up*.013*j;o.box('rubber',a,(.036,.007,.022),INK,R)
                o.beam('coating',a+top*.005-X*.008,a+top*.005+X*.008,.0025,.0025,WHITE,up)
                if j>0:o.beam('coating',a+top*.005-up*.008,a+top*.005+up*.008,.0025,.0025,WHITE,X)
    if kind==5:
        # Double-sided race plate riveted to an external brace.
        p=b+Y*.021-Z*.046;normal=unit(Y*.85+Z);up=unit(Y-Z*.85)
        def pt(x,h,d=0.):return p+x*X+h*up+d*normal
        for sg in (-1,1):
            o.rod('satin',b+X*sg*.034,pt(.127*sg,.076),.009,AL,10)
            o.rod('satin',b+X*sg*.202+Y*.053,pt(.122*sg,.075),.009,DARK,10)
            a,b1,c,d,e,f=pt(0,-.047),pt(.089*sg,-.047),pt(.124*sg,.057),pt(.106*sg,.083),pt(0,.083),pt(0,.057)
            o.quad('satin',a,b1,c,f,INK,norm=normal);o.quad('satin',f,c,d,e,INK,norm=normal)
            def stripe(x,z,k,t,col):
                o.quad('coating',pt(sg*x,z,.001),pt(sg*(x+k),z,.001),pt(sg*(x+k+t*.26),z+t,.001),pt(sg*(x+t*.26),z+t,.001),col,norm=normal)
            for j in range(3):stripe(.051+.013*j,-.043,.007,.116,WHITE)
            for y in [-.033,.066]:bolt(o,pt(.086*sg,y,.003),normal,.0056)
        mark(o,pt(0,.024,.002),X*.12,up*.097,kind,1)
        mark(o,pt(0,.024,-.002),-X*.12,up*.102,kind,1)
        o.beam('coating',pt(-.101,.082),pt(.101,.082),.006,.008,WHITE,normal)

def controls(o,j,sg,p,n,a):
    # Two independent levers, both with a real pivot and a following index finger.
    c=p-a*.039
    collars(o,c,a,[(-.012,.012,.0173,'24292d','satin'),(-.014,-.011,.0174,'9ba09c','bright'),(.011,.014,.017,'1f2428','satin')]);bolt(o,c+Y*.015+Z*.008,Y,.004)
    center=c+Y*.003-Z*.026
    o.box('satin',center,(.067,.027,.035),DARK,yaw(sg*-.24));o.box('satin',center+Y*.013,(.059,.004,.032),'303334',yaw(-sg*.24))
    for k in [-1,1]:bolt(o,center+n*.023*k+Y*.016+Z*.006*k,Y,.0038)
    decal(o,center+Y*.0162,X*.03,-Z*.008,2,0)
    o.rod('bright',c-n*.028-Z*.016,c-n*.056-Z*.044,.0072,GUN,10)
    piv=c-Z*.056+n*.027-Y*.009;o.rod('bright',piv,piv+Y*.018,.0113,'53595d',12);bolt(o,piv+Y*.018,Y,.006)
    if j!=3:
        o.rod('rubber',c-Y*.009,c+n*.021-Y*.038,.012,SHADOW,11);o.box('rubber',c+n*.024-Y*.041,(.032,.01,.022),DARK)
    if j==1:
        # Snowmobile-style rain deflectors with a threaded alloy spine, raised lip and branded insert.
        base=c-Z*.064+Y*.016
        pts=[base-n*.041,base-n*.004-Z*.045,base+n*.08-Z*.062,base+n*.185-Z*.051,base+n*.209-Z*.014,base+n*.206+Z*.051]
        o.tube('satin',[c-n*.02]+pts+[p+a*.145],.0077,GUN,11)
        for k in range(4):
            q,h=pts[k:k+2]
            aa=q+Y*.015+Z*.003;bb=h+Y*.015+Z*.003
            o.quad('coating',q-Y*.058,h-Y*.058,bb,aa,WHITE,norm=Z)
            o.quad('coating',aa,bb,bb+Y*.022+Z*.031,aa+Y*.022+Z*.031,WHITE,norm=TOP)
            o.beam('satin',aa+Y*.023+Z*.032,bb+Y*.023+Z*.032,.008,.009,DARK,Y)
        # Contrasting inner liner and a stitched rim on the inside of the shell.
        for k in (1,2):
            aa=pts[k]+Y*.011+Z*.008;bb=pts[k+1]+Y*.011+Z*.008
            o.quad('satin',aa-Y*.056,bb-Y*.056,bb,aa,INK,norm=Z)
        decal(o,pts[2]-Y*.016+Z*.017,X*.046,Y*.035,1,0)
        bolt(o,pts[1]+Y*.035+Z*.026,Y,.0054)
    return piv,center-n*.034-Z*.009

def bars(kind):
    o=Model();cables=Model();s=STEM;b=BAR
    collars(o,s,Y,[(-.042,.008,.024,SHADOW,'satin'),(.008,.017,.025,WHITE,'coating'),(.017,.054,.027,'171e20','satin'),(.054,.058,.0254,WHITE,'coating'),(.058,.064,.024,'14191c','satin')],32)
    bolt(o,s+Y*.064,Y,.0078)
    o.beam('satin',s+.026*Y,b,.064,.038,GUN,X);o.rod('satin',b-X*.032,b+X*.032,.0225,DARK,24)
    grip=[(.258,.029,.018),(.269,.045,.046),(.235,-.007,-.003),(.223,.09,.022),(.251,.034,.025),(.278,.066,.043)][kind]
    data['grip']=list(grip);width,rise,sweep=grip
    for sg in [-1,1]:
        n=X*sg
        for k in [-1,1]:
            pos=b+n*.025+Z*k*.017+Y*.008
            o.box('satin',pos,(.015,.014,.01),DARK);bolt(o,pos+Y*.007,Y,.0056)
        p=b+n*width+Y*rise+Z*sweep
        if kind==3:u=pcurve([b,b+n*.079,b+n*.108,b+n*.143+Y*.114,p-n*.047,p],22)
        else:u=pcurve([b,b+n*.084,b+n*.136+Y*rise*.81+Z*sweep*.64,p],16)
        rad=mix(.0176,.0114,np.linspace(.0,1,len(u)))
        finish=['composite','coating','composite','bright','satin','composite'][kind]
        shade=['1b2023',WHITE,'12191e','8e999a','282236','252627'][kind]
        o.tube(finish,u,[(r,r*1.67 if kind==2 else r)for r in rad],shade,30,False,(3,9),Z)
        a=unit(n+Y*.063+Z*.115);end=p+a*.143
        o.rod('rubber',p,end,.0169,SHADOW,24)
        for k in range(31):
            w=.009+k*.004;o.rod('rubber',p+a*w,p+a*(w+.0011),.01755,'252928',16,caps=False)
        collars(o,p,a,[(0,.009,.0187,WHITE,'coating'),(.009,.011,.0188,GUN,'bright'),(.135,.144,.0186,GUN,'bright'),(.143,.147,.016,WHITE,'coating')])
        bolt(o,end+.004*a,a,.006)
        for k in range(3):
            point=u[3+k];o.rod('satin' if kind==1 else 'coating',point,point-n*(.005 if k==0 else .0026),rad[3+k]+.00067,INK if kind==1 else WHITE,20)
        if kind in (0,1,2,5):
            i=9;axis=unit(u[i+1]-u[i-1])*sg;mark(o,u[i]+TOP*(rad[i]+(.012 if kind==2 else .0046)),axis*.086,UP*.017,kind,2 if kind==1 else (0 if sg==-1 else 3))
        piv,origin=controls(o,kind,sg,p,n,a)
        if sg==1:data['lever']=(piv-b).tolist()
        # Physically different cockpit routing, from internal lines to raised braided loops.
        for j in range([1 if sg<0 else 2,1,1,1,1,2][kind]):
            dz=[.24,.16,.082,.207,.13,.27][kind];high=[.061,.024,-.028,-.067,.018,.028][kind]
            through=b-Z*dz+Y*(high+.036*j)
            if kind in (2,4):
                pts=pcurve([origin,origin-Z*.045-n*.03-Y*.01,b+n*.084-Z*.07,b+n*.046-Y*.043,b-Y*.061],26)
            else:
                pts=pcurve([origin+n*j*.014,origin-Z*(dz*.68)+Y*(high+.013*j)-n*.09,through,through-n*.174-Y*.14,s-n*.015-Z*.126-Y*.269],38)
            mat='hose' if (j==0 and kind in (4,5)) or kind==3 else 'blackline'
            cables.tube(mat,pts,.00385 if kind==5 else .00285,WHITE,9,False)
            o.tube('bright',pts[:3],.0045,AL,9);cables.tube('blackline',pts[5:7],.0045,WHITE,9,False)
    flightdeck(o,kind)
    return o,cables

def mitts():
    for sg in [-1,1]:
        o=Model();finger=Model();lever=Model()
        n=sg*X
        def P(x,y,z): return n*(x-.258)+Y*(y-.029)+Z*(z-.018)
        # tapered textile sleeve joins the gauntlet at a shape-retaining neoprene cuff
        arm=v([P(.328,.037,.088),P(.337,.034,.12),P(.34,.024,.14),P(.354,.011,.185),P(.4,-.014,.267),P(.49,-.069,.39),P(.63,-.18,.56)])
        o.tube('cloth',arm,[(.039,.035),(.042,.036),(.041,.038),(.052,.043),(.064,.054),(.069,.068),(.081,.073)],'273439',26,False,(5,9),Y)
        o.tube('cloth',arm[2:5],[(.043,.04),(.053,.044),(.065,.055)],'182428',24,False,(4,6),Y)
        # Thumb, palm and fingers wrap the grips. The index rests on the lever.
        p=P(.33,.062,.04)
        def palm(x,y,z):return p+n*x+Y*y+Z*z
        o.tube('cloth',[palm(0,-.019,-.039),palm(0,-.009,-.028),palm(0,-.004,-.013),palm(.001,-.005,.019),palm(.003,-.011,.049),palm(.006,-.025,.079)],[(.043,.018),(.052,.022),(.056,.024),(.054,.024),(.046,.023),(.042,.023)],'202528',24,True,(3,4),Y)
        for k in range(4):
            x=-.041+k*.0266;f=-.007 if k==3 else 0;cl='191e1e' if k<2 else '2a3231'
            if k==0:pts=pcurve([palm(x,-.005,.002),palm(x-.016,.005,-.038),palm(x-.034,-.018,-.078),palm(x-.041,-.055,-.089),palm(x-.045,-.071,-.058)],21)
            else:pts=pcurve([palm(x,-.006,.013),palm(x,.024+f,-.027),palm(x,-.022,-.059),palm(x,-.075,-.043),palm(x,-.065,.002)],20)
            glove=o; o=finger if k==0 else glove
            r=.0141-.0011*(k>2);o.tube('cloth',pts,r,cl,12,True,(4,5));o.tube('rubber',pts[3:7],r+.0014,'333a38',14,False);o.tube('coating' if k<2 else 'rubber',pts[7:9],r+.00053,WHITE if k in (0,1) else DARK,14,False)
            for j in (10,12):o.tube('rubber',pts[j:j+2],r+.0007,'151c1c',10,False)
            o=glove
            o.bulb('rubber',palm(x,.008,-.014),(.012,.012,.017),'373d3d',s=12,h=6)
        th=pcurve([palm(-.038,-.021,.032),palm(-.061,-.04,.026),palm(-.058,-.066,.004),palm(-.057,-.047,-.02)],16);o.tube('cloth',th,.017,'1a2222',14);o.tube('rubber',th[3:8],.0176,'343b3a',12,False)
        for j in [-1,1]:
            a=palm(.043*j,.007,-.016);d=palm(.033*j,.004,.046);o.tube('coating',pcurve([a,palm(.049*j,.01,.015),d],10),.00145,WHITE,6,False)
        o.bulb('rubber',palm(0,.013,.013),(.035,.009,.03),'121818',s=17,h=7)
        decal(o,palm(0,.0227,.015),X*.043,unit(-Z+.12*Y)*.034,1,0)
        cuff=P(.336,.037,.116);angle=unit(Z+n*.24-Y*.136)
        collars(o,cuff,angle,[(-.018,.009,.044,'111818','cloth'),(.009,.024,.045,WHITE,'coating'),(.024,.029,.044,'132022','rubber')],28)
        o.box('rubber',cuff+Y*.037,(.061,.011,.03),'191e1c',yaw(-sg*.21));decal(o,cuff+Y*.0433,X*.049,-Z*.011,0,0)
        curve=pcurve([N,n*.022-Y*.008-Z*.026,n*.053+Z*.008-Y*.013,n*.112+Z*.023-Y*.009,n*.114-Y*.009],17)
        lever.tube('bright',curve,np.linspace(.0086,.0049,17),'8d9393',12,True);lever.bulb('coating',curve[-1],(.006,.007,.0075),WHITE,s=9,h=6)
        for part,obj in [('hand',o),('finger',finger),('lever',lever)]:lib.add(part+str(sg),obj)

def drivetrain(kind):
    o=Model();a=BB+X*.057;b=R_AX+X*.051
    for j in range(0 if kind==3 else 9):
        r=.097-j*.007;h=b+X*(j*.003-.009);o.rod('bright',h,h+X*.0023,r,GUN if j<4 else STEEL,26)
        if j%2==1:
            for k in range(8):
                pt=h+rotate(X,k*TAU/8)@Y*(r-.005);o.rod('rubber',pt+X*.0024,pt+X*.00253,.0026,DARK,6)
    if kind==3:
        o.rod('bright',b-X*.006,b+X*.006,.032,AL,20)
        lines=[(a+Y*.074,b+Y*.032),(a-Y*.074,b-Y*.032)]
    else:
        derailleur=b+Z*.039-Y*.137+X*.026
        for q in [derailleur,derailleur+Y*.075-Z*.023]:o.rod('satin',q,q+X*.015,.025,'151b1c',14);bolt(o,q+.015*X,X,.005)
        o.beam('satin',derailleur,b+X*.034,.028,.027,'212629',X)
        lines=[(a+Y*.074,b+Y*.079),(a-Y*.074,derailleur-Y*.02)]
    for q0,q1 in lines:
        o.beam('bright',q0,q1,.005,.005,'a89d86',X)
        for i in range(0,36):
            p=mix(q0,q1,i/36.);o.rod('bright',p-X*.005,p+X*.004,.0049,AL,5)
    o.rod('satin',BB-X*.083,BB+X*.083,.026,GUN,18)
    return o

def cranks():
    # BB-local. +X is the drive side, in the 12 o'clock position at phase zero.
    # The two platform bearings are separate, so the soles need not rotate with the arms.
    o=Model();a=X*.057
    o.rod('satin',a-X*.006,a+X*.003,.074,'202526',36);o.ring('bright',a,X,.07,.0035,AL,38,6)
    for j in range(4):
        p=a+X*.003+rotate(X,j*TAU/4+.52)@Y*.049
        bolt(o,p,X,.005)
    for sg in [-1,1]:
        p=X*.082*sg;n=Y*sg;r=p+n*.17
        o.tube('satin',[p,p+n*.03,r],[.023,.018,.012],DARK,12)
        bolt(o,p+X*sg*.023,sg*X,.009)
        o.rod('bright',r,r+X*.08*sg,.009,AL,8)
        o.beam('bright',p+X*sg*.017+n*.04,p+X*sg*.013+n*.127,.0025,.006,STEEL,X)
    lib.add('crank',o)
    o=Model()
    o.box('satin',N,(.105,.017,.098),'191d20')
    for j in [-1,0,1]:o.box('bright',X*(.037*j)+Y*.009,(.006,.003,.09),GUN)
    for k in [-1,1]:o.box('bright',Z*(.049*k),(.096,.008,.002),GOLD)
    lib.add('pedal',o)

def coil(o,start,end,kind):
    n=unit(end-start);l=np.linalg.norm(end-start);B=basis(n);o.rod('bright',start,end,.016,AL,18)
    for p,d in [(start,n),(end,-n)]:
        o.rod('satin',p-X*.04,p+X*.04,.021,DARK,12);bolt(o,p+X*.04,X,.007);o.rod('bright',p,p+d*.052,.021,GUN,12)
    if kind in (0,2,5):
        a=np.linspace(0,TAU*7.64,134);t=a/a[-1];pts=(start+(.034+t[:,None]*(l-.068))*n)+.028*(np.cos(a)[:,None]*B[:,0]+np.sin(a)[:,None]*B[:,1]);o.tube('bright',pts,.0057,GOLD if kind==0 else (RED if kind==2 else IVORY),7,False)
    else:
        o.rod('bright',start+n*.055,end-.066*n,.026,'1d2323',18);o.rod('bright',end-n*.075,end-n*.052,.023,GOLD,18)
    o.rod('satin',end-n*.03+Z*.039,end-n*.142+Z*.039,.019,GUN,12)


def frame(j):
    o=Model();s=SPECS[j];h=HEAD;front=mix(STEM,HEAD,.28);ax=R_AX
    def pt(z,y):return Z*z+Y*y
    def coloured(points,rs,mat='coating',c=WHITE,wide=.85):
        o.tube(mat,points,[(r*wide,r)for r in rs],c,16,True,(2,3),Y)
    def pivot(p,r=.025):
        n=X*np.sign(p[0]);o.rod('satin',p-n*r*.4,p+n*.016,r,INK,16);bolt(o,p+n*.016,n,r*.42)
    def sponsor(a,b,r,w,c):
        n=unit(a-b);u=unit(np.cross(X,n));p=mix(a,b,.49)
        for sg in [-1,1]:mark(o,p+X*r*sg,n*w*sg,u*w*.205,j,c)
    o.rod('coating',h,STEM,.039,WHITE,24);o.rod('satin',h-Y*.015,h,.041,INK,24)
    decal(o,h-Y*.008-Z*.044,X*.026,Y*.024,1,0)
    if j==0:
        seat=pt(.302,.738);mid=pt(-.018,.528);knee=pt(.112,.561);link=pt(.25,.634);piv=pt(.158,.487)
        coloured([h,mix(h,mid,.19),mid,BB],[.051,.054,.045,.041]);sponsor(h,mid,.046,.307,2)
        coloured([front,pt(-.064,.808),pt(.135,.754),seat],[.037,.03,.021,.029]);coloured([BB,knee,seat],[.035,.029,.026]);o.rod('coating',knee,pt(.115,.75),.025)
        coil(o,link,mix(h,mid,.53),j)
    elif j==1:
        # High rising top tube with twin dropped stays, floating air can and touring fenders.
        seat=pt(.302,.847);mid=pt(-.024,.522);piv=pt(.166,.461);link=pt(.228,.68);bridge=pt(.078,.901)
        coloured([h,mid,BB],[.043,.035,.043],'satin',GUN);sponsor(h,mid,.035,.31,0)
        coloured([front,pt(-.135,.95),bridge,seat],[.036,.039,.032,.029]);o.rod('coating',BB,seat,.024,WHITE,16)
        o.rod('satin',h,pt(-.084,.942),.023,IVORY,14)
        coil(o,link,pt(-.088,.948),j);coloured([seat,link,pt(.105,.45)],[.024,.023,.032],'satin',DARK)
        fender(o,j,ax,ax[1],-.78,1.57)
    elif j==2:
        # No conventional diamond: dropped aero backbone, high swingarm pivot, floating seat mast.
        seat=pt(.249,.657);mid=pt(-.034,.476);piv=pt(.109,.535);link=pt(.216,.593);nose=pt(.044,.64)
        coloured([h,mix(h,mid,.33),mid,BB],[.055,.069,.054,.05]);sponsor(h,mid,.0595,.342,2)
        coloured([front,pt(-.191,.754),nose,seat],[.035,.026,.032,.037],'composite',DARK)
        coloured([mid,nose,seat],[.061,.035,.035]);coloured([BB,piv,link,seat],[.048,.048,.033,.024],'satin',GUN)
        coil(o,pt(.109,.633),mix(h,mid,.38),j)
        o.rod('bright',piv+X*.046,piv+X*.065,.045,GUN,24);o.ring('bright',piv+X*.068,X,.043,.004,'b59b6b',32,5)
    elif j==3:
        seat=pt(.258,.653);h=h+Y*.015
        o.rod('coating',h,BB,.029,WHITE,17);o.rod('coating',front,seat,.023,WHITE,16);o.rod('coating',BB,seat,.021,WHITE,16)
        sponsor(h,BB,.0295,.283,2)
        o.rod('coating',mix(front,seat,.136),mix(h,BB,.181),.016,WHITE,14)
        for sg in [-1,1]:
            t=sg*X;a=ax+t*.069
            for pos,end in [(seat-Y*.026,a),(BB,a)]:
                coloured([pos+t*.018,mix(pos,end,.36)+t*.026,end],[.014,.013,.011]);o.rod('satin',a-X*.006,a+X*.006,.023,DARK,13)
            pivot(a,.018)
    elif j==4:
        seat=pt(.286,.813);mid=pt(.067,.474);piv=pt(.209,.489);link=pt(.294,.63)
        # Motor shell, removable battery, power latch and integrated controller wiring.
        coloured([h,mix(h,mid,.14),mix(h,mid,.86),mid,BB],[.05,.084,.082,.081,.072],'composite','2d293a',.68)
        n=unit(h-mid);u=unit(np.cross(X,n))
        coloured([h+u*.033,mid+u*.057,BB],[.029,.033,.03]);sponsor(h,mid,.058,.361,0)
        for sg in (-1,1):
            for k in range(4):
                p=mix(h,mid,.69+.037*k)+X*.059*sg;o.beam('coating',p+u*.026+n*.011,p-u*.035,.006,.009,WHITE,X)
        o.rod('satin',BB-X*.056,BB+X*.056,.116,GUN,32);o.ring('coating',BB+X*.056,X,.102,.006,WHITE,40,6)
        for k in range(9):bolt(o,BB+X*.059+rotate(X,k*TAU/9)@Y*.092,X,.007)
        bend=pt(.076,.787);coloured([front,bend,seat],[.039,.033,.024]);coloured([BB,pt(.19,.631),seat],[.041,.027,.024]);o.rod('coating',bend,piv,.027)
        coil(o,link,pt(.026,.792),j)
    else:
        seat=pt(.319,.779);mid=pt(-.052,.424);piv=pt(.135,.448);link=pt(.216,.733);bridge=pt(.124,.85)
        # Twin spar truss, large vertical coil, armoured keel and gusseted axle plates.
        coloured([h,mid,BB],[.068,.058,.049],'satin',DARK);sponsor(h,mid,.057,.337,0)
        for sg in [-1,1]:
            t=X*sg;top=front+t*.041;root=bridge+t*.044;shoe=mid+t*.044
            coloured([top,pt(-.126,.924)+t*.054,root,seat+t*.03],[.033,.038,.028,.026]);coloured([top,shoe,BB+t*.042],[.024,.019,.031]);coloured([root,shoe,mix(root,top,.5),mix(h,mid,.46)+t*.04,top],[.018,.013,.013,.014,.024]);o.rod('satin',BB+t*.056,seat+t*.025,.022,GUN)
        coil(o,BB-Z*.032,bridge,j);coloured([h-Y*.056,mid-Y*.06,BB-Y*.074],[.029,.024,.031],'satin',AL,1.9)
        fender(o,j,ax,ax[1],-.81,.58)
    if j!=3:
        for sg in [-1,1]:
            t=X*sg;d=ax+t*(.095 if j==5 else .078);a=piv+t*.058;b=link+t*.053;root=seat-Y*.057+t*.041
            if j==2:
                coloured([a,mix(a,d,.44)+Y*.02+t*.014,d],[.049,.052,.024]);pivot(a+X*sg*.037,.031);o.rod('satin',b,a,.028,GUN,12);o.rod('satin',b,root,.022,GUN,12)
            elif j==5:
                for p,k in [(a,-.062),(b,.018)]:
                    coloured([p,mix(p,d,.64)+t*.029+Y*k,d],[.034,.03,.027],'satin',GUN)
                o.rod('coating',a,b,.03);o.rod('coating',a,mix(b,d,.64)+t*.029+Y*.018,.018);o.rod('satin',root,b,.027,DARK,12)
            else:
                coloured([a,mix(a,d,.43)+t*.02,d],[.03,.025,.019],'satin',DARK)
                bend=mix(d,b,.76)+t*.022+Y*[.0,.06,0,0,-.034,0][j]
                coloured([d,bend,b],[.014,.019,.024]);coloured([root,b,a],[.021,.031,.019],'satin',GUN)
            for p in [a,b,d,root]:pivot(p)
    # Divergent saddle shapes, rails and standover heights.
    sp=seat+v([0,[.141,.111,.128,.071,.142,.094][j],.028]);n=unit(sp-seat)
    o.rod('satin',seat,sp,.015,DARK,16);o.rod('bright',seat,seat+n*.04,.021,AL,16);o.rod('satin',seat+n*.031,seat+n*.046,.023,INK,12)
    ss=sp+Y*.027
    for sg in [-1,1]:o.tube('bright',[ss+sg*X*.022+Z*.088,sp+sg*X*.024,ss+sg*X*.021-Z*.084],.004,AL,8)
    sz=[1.,1.15,.8,.75,1.,1.15][j]
    o.tube('rubber',[ss+Z*.11*sz,ss+Z*.089*sz+Y*.008,ss+Z*.036,ss-Z*.02,ss-Z*.114*sz,ss-Z*.144*sz],[(.049,.014),(.075,.021),(.071,.021),(.038,.016),(.023,.015),(.017,.012)],'171d1f',18,True,(2,3),Y)
    return o
def rider():
    o=Model();pel=v([0,1.014,.274]);neck=v([0,1.371,-.103]);o.tube('satin',[pel,pel+Y*.135-Z*.054,neck+Z*.06,neck],[.124,.116,.167,.107],WHITEC,12);o.bulb('satin',neck+Y*.125-Z*.034,[.142,.171,.181],WHITEC);o.box('satin',neck+Y*.148-Z*.185,[.205,.072,.142],WHITEC)
    for sg in (-1,1):
        n=sg*X;o.tube('satin',[neck+Z*.035+n*.14,neck+n*.334-Y*.16,BAR+n*.335],[.079,.062,.047],WHITEC,9);o.tube('satin',[pel+n*.088,BB+n*.151+Y*.362-Z*(.18-.1*sg),BB+n*.154+(.11*Y+.139*Z)*sg],[.108,.076,.043],WHITEC,9)
    return o
WHITEC=WHITE
def ghost():
    o=rider();
    for w in [F_AX,R_AX]:o.ring('satin',w,X,.339,.029,WHITE,30,5);o.rod('satin',BB,w,.026)
    o.rod('satin',BAR,F_AX,.039);o.rod('satin',BAR,BB,.044);o.rod('satin',BAR-X*.401,BAR+X*.401,.019);o.rod('satin',BB,Y*.961+Z*.336,.023);o.rod('satin',Y*.785+Z*.312,R_AX,.023)
    return o


def casting():
    # Lean, tuck and pedal animation are performed on these low-poly shadow proxies,
    # not on the high-detail double of the bike used in the showroom.
    o=Model();o.ring('satin',N,X,.927,.076,WHITE,34,6)
    for i in range(3):
        d=rotate(X,i*TAU/6)@Y*.9;o.rod('satin',d,-d,.013,WHITE,4)
    lib.add('rim',o)
    o=Model();o.tube('satin',[N,Y*.13,Y*.58,Y*.93,Y],[.8,1.,.97,.8,.68],WHITE,8);lib.add('link',o)
    o=Model();o.bulb('satin',N,(.144,.17,.162),WHITE,s=12,h=7);o.box('satin',Y*.072-Z*.154,(.236,.03,.151));lib.add('lid',o)
    o=Model();o.tube('satin',[N,Y*.11,Y*.57,Y*.86,Y],[(.127,.11),(.132,.121),(.143,.128),(.184,.133),(.079,.079)],WHITE,10,True,(1,1),Z);lib.add('back',o)
    o=Model();o.box('satin',N,(.103,.062,.276));lib.add('shoe',o)

if __name__=='__main__':
    casting();decals();stickers();mitts();cranks();lib.add('shadow',ghost());lib.extras={'rigs':[]}
    for j,s in enumerate(SPECS):
        R_AX=v([0,s['rear']*.001,[.642,.616,.668,.548,.629,.694][j]])
        F_AX=v([0,s['radius']*.001,R_AX[2]-s['base']*.001])
        STEM=v([0,[1.089,1.107,.998,.947,1.035,1.136][j],F_AX[2]+[.328,.304,.36,.266,.308,.384][j]])
        BAR=STEM+v([0,.046,[-.056,-.055,-.078,-.037,-.046,-.044][j]])
        BB=v([0,[.39,.393,.366,.352,.39,.41][j],R_AX[2]-[.457,.454,.466,.384,.459,.478][j]])
        HEAD=STEM+unit(F_AX-STEM+Z*.017)*.169
        data={'bb':BB.tolist(),'stem':STEM.tolist(),'front':F_AX.tolist(),'rear':R_AX.tolist(),'bar':BAR.tolist()}
        upper,lower,axis=fork(j);data['axis']=axis.tolist();bar,hoses=bars(j)
        o=frame(j);o.merge(drivetrain(j))
        for label,part in [('frame',o),('wheel',wheel(j)),('crown',upper),('fork',lower),('bar',bar),('cable',hoses)]:lib.add(label+str(j),part)
        lib.extras['rigs'].append(data)
    lib.save('bike')
