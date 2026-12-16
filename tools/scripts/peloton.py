"""Six race kits. Split the rider at hips, knees, ankles and helmet for
independent lean, pedal strokes and suspension. Include a lighter distance rig."""
from geometry import *
with open(art/'bike.ride','rb') as f:
 f.read(4); rigs=json.loads(f.read(struct.unpack('<I',f.read(4))[0]))['data']['rigs']
lib=Library();cl='suit';veil='carbon';pa='gloss';ac='team';wt='f7f5e8';bk='0b1115';blk='0f1619';navy='1a252b';gun='333d44';sil='b0b6b2';pad='15191b';ice='cedfda';lime='dbfe2c'
def decal(o,p,axis,up,kind=0,c=0):
    box=[(0,c*176,1106,175+c*176),(1154,c*176,1369,175+c*176),(1371,c*176,1985,175+c*176),(0,542+151*c,649,677+151*c),(676,546+151*c,1360,675+151*c),(0,852,1344,977),(1419+205*(c%3),540+188*(c//3),1621+205*(c%3),719+188*(c//3))][kind]
    o.panel('transfer',p,axis,up,WHITE,tuple(v(box)/v([2048,1024,2048,1024])))

def fullface(model):
    h=Model()
    # Moulded shell, rear diffuser, paired skid rails, peak, lens and vented chin bar.
    h.bulb(pa,N+Z*.012,(.137,.147,.156),navy,s=48,h=30)
    h.bulb(veil,N-Y*.032+Z*.035,(.137,.116,.144),bk,s=43,h=19)
    h.bulb(ac,N+Y*.043+Z*.013,(.138,.108,.155),WHITE,s=46,h=26)
    h.bulb(pa,N+Y*.051+Z*.013,(.131,.100,.158),gun,s=46,h=26)
    h.bulb(veil,N+Y*.056+Z*.011,(.105,.100,.158),bk,s=44,h=24)
    h.tube(pa,[Y*.037-Z*.058,Y*.07-Z*.135,Y*.095-Z*.196,Y*.108-Z*.225],[(.146,.008),(.159,.011),(.143,.007),(.126,.003)],navy,30,up=Y)
    h.tube(ac,[Y*.046-Z*.064,Y*.079-Z*.136,Y*.102-Z*.196,Y*.112-Z*.225],[(.093,.005),(.088,.006),(.08,.005),(.058,.002)],WHITE,24,up=Y)
    h.bulb(veil,N-Z*.105-Y*.012,(.145,.072,.082),bk,s=44,h=26)
    h.bulb('visor',N-Z*.108-Y*.009,(.142,.057,.083),'fd9b36' if model==2 else '87eaff',s=41,h=25)
    h.bulb(veil,N-Z*.111-Y*.084,(.119,.061,.070),bk,s=36,h=20)
    h.bulb(pa,N-Z*.161-Y*.114,(.07,.042,.047),gun,s=32,h=20)
    h.bulb(pa,N-Z*.164-Y*.108,(.072,.032,.046),navy,s=32,h=20)
    for side in [-1,1]:
        x=X*side
        h.tube(veil,[x*.124+Z*.048,x*.119-Z*.026-Y*.073,x*.089-Z*.118-Y*.107,x*.036-Z*.186-Y*.122],[(.015,.055),(.026,.047),(.019,.032),(.018,.027)],blk,16,up=Y)
        h.tube(ac,[x*.13+Z*.03-Y*.028,x*.131-Z*.026-Y*.073,x*.102-Z*.118-Y*.106,x*.051-Z*.185-Y*.122],[(.008,.039),(.015,.036),(.014,.018),(.007,.016)],WHITE,16,up=Y)
        h.rod(pa,x*.121+Z*.04,x*.143+Z*.04,.04,gun,24);h.rod(veil,x*.143+Z*.04,x*.146+Z*.04,.031,blk,24)
        h.rod(pa,x*.146+Z*.04,x*.148+Z*.04,.013,sil,18)
        h.tube(pa,[x*.052+Z*.104+Y*.123,x*.058+Z*.048+Y*.151,x*.05-Z*.048+Y*.14,x*.063-Z*.115+Y*.091],.011,bk,10)
        decal(h,x*.142-Z*.045+Y*.037,-Z*side*.055,Y*.043,1)
        for t in [0,.018,.036]:h.rod(veil,x*(.012+t)-Z*(.211-t*.26)-Y*.10,x*(.017+t)-Z*(.21-t*.26)-Y*.131,.004,bk,6)
    h.box(pa,Y*.063+Z*.133,(.181,.021,.078),bk,rotate(X,.42));h.box(ac,Y*.052+Z*.156,(.181,.007,.04),WHITE,rotate(X,.42))
    decal(h,Z*.182+Y*.005,X*.131,Y*.025,0,0)
    return h

def racer(which):
    o=Model();rig=rigs[which];bb=v(rig['bb']);bar=v(rig['bar']);go=v(rig['grip'])
    hip=Y*(.97 if which==2 else 1.043)+Z*.262
    shoulder=Y*(1.318 if which==2 else 1.405)-Z*.089
    a=unit(shoulder-hip);back=unit(np.cross(X,a));front=-back
    def J(t):return mix(hip,shoulder,t)
    o.bulb(cl,hip,(.176,.148,.165),navy,s=28,h=17)
    # Tapered long-sleeve jersey, pleats, rear number bib and contrasting side panels.
    z=[-.125,.02,.062,.09,.13,.16,.245,.29,.37,.42,.46,.6,.77,.91,1,1.047]
    p=[J(i) for i in z];rw=[.171,.167,.177,.175,.181,.177,.172,.175,.163,.17,.174,.186,.203,.216,.203,.138];rd=[.103,.118,.117,.13,.122,.12,.114,.121,.116,.127,.116,.13,.136,.133,.106,.085]
    o.tube(ac,p,list(zip(rw,rd)),WHITE,32,True,(8,9),back)
    o.tube(pa,[J(i) for i in [.16,.19,.223]],[(.18,.125),(.174,.129),(.176,.124)],blk,30,True,(5,2),back)
    for k in [.365,.426]:o.tube(cl,[J(k),J(k+.023)],[(.177,.129),(.177,.129)],wt,28,False,up=back)
    o.tube(ac,[J(i) for i in [.68,.83,1.,1.08]],[(.198,.144),(.219,.146),(.208,.12),(.11,.08)],WHITE,36,True,(8,6),back)
    o.tube(cl,[J(i) for i in [.88,.95,1.02,1.098]],[(.217,.145),(.225,.137),(.208,.111),(.133,.096)],blk,38,True,(8,4),back)
    # Armoured hydration pack.
    pack=J(.657)+back*.136; basis0=np.stack((X,a,back),axis=1)
    o.bulb(cl,pack,(.154,.23,.074),blk,basis0,32,18)
    o.bulb(veil,pack+back*.025,(.122,.218,.058),gun,basis0,32,16)
    o.box(cl,pack+back*.077,(.229,.272,.027),blk,basis0)
    decal(o,pack+back*.093+a*.032,X*.207,a*.16,6,which)
    decal(o,pack+back*.093-a*.072,X*.16,a*.029,0,2)
    for sg in (-1,1):
        x=X*sg
        start=hip+x*.104
        # Bind left/right at the same bone lengths. Runtime IK steers each knee
        # slightly outward and forward, never behind the hip on the return stroke.
        shoe=bb+x*.162+Y*(.17*sg+.083)+Z*.029
        upper,lower=(.404,.402) if which==2 else (.436,.428)
        axis=unit(shoe-start);d=np.linalg.norm(shoe-start)
        along=(upper**2-lower**2+d*d)/(2*d)
        outward=x*.21-Z
        knee=start+axis*along+unit(outward-axis*np.dot(outward,axis))*m.sqrt(upper**2-along**2)
        body=o;tag=str(which)+'_'+str(sg);o=Model()
        o.tube(cl,[start,start*.74+knee*.26,mix(start,knee,.58),mix(start,knee,.77),knee],[(.099,.107),(.115,.126),(.094,.098),(.091,.102),(.079,.085)],blk,28,True,(6,9),Y)
        thigh=o;o=Model()
        o.tube(cl,[knee,mix(knee,shoe,.205),mix(knee,shoe,.36),mix(knee,shoe,.56),mix(knee,shoe,.81),mix(knee,shoe,.88),shoe],[(.084,.085),(.074,.081),(.074,.09),(.061,.071),(.049,.052),(.054,.051),(.046,.044)],navy,28,True,(6,8),Z)
        o.bulb(cl,knee,(.09,.114,.087),gun,s=24,h=13);o.bulb(veil,knee-Z*.041,(.081,.103,.064),blk,s=24,h=13)
        thigh.tube(ac,[mix(start,knee,t)+x*(.116-.039*t) for t in [.16,.28,.56,.69]],[(.023,.045),(.021,.044),(.018,.039),(.015,.022)],WHITE,14,up=Y)
        ankle=mix(knee,shoe,.846);o.rod(ac,ankle,ankle+unit(knee-shoe)*.022,.057)
        shin=o;o=Model()
        o.bulb(cl,shoe,(.065,.077,.132),blk,s=26,h=15);o.bulb(veil,shoe-Y*.031-Z*.03,(.072,.039,.159),bk,s=28,h=14)
        o.bulb(cl,shoe-Y*.006-Z*.046,(.069,.043,.142),gun,s=26,h=14)
        for j in range(4):o.rod(cl,shoe+Y*.033-Z*(j*.02+.047)-X*.04,shoe+Y*.031-Z*(j*.02+.051)+X*.04,.004,bk,8)
        o.bulb(pa,shoe+Z*.11-Y*.009,(.05,.027,.025),ice,s=18,h=12)
        lib.add('thigh'+tag,thigh);lib.add('shin'+tag,shin);lib.add('shoe'+tag,o)
        # Low detail poses use the same pivots so a change of LOD cannot freeze a stroke.
        for name,p1,p2,r1,r2 in [('thigh',start,knee,.105,.084),('shin',knee,shoe,.086,.048)]:
            simple=Model();simple.rod(veil,p1,p2,r1,navy,6,r2)
            lib.add('far_'+name+tag,simple)
        simple=Model();simple.box(veil,shoe-Y*.025-Z*.024,(.124,.104,.26),bk)
        lib.add('far_shoe'+tag,simple)
        lib.extras['limbs'][tag]=[v(a).tolist() for a in (start,knee,shoe)]
        o=body
        # Bent arms flare out into the grips.
        joint=shoulder+x*.182;elbow=x*.39+Y*(1.084 if which==2 else 1.192)-Z*.089
        palm=bar+v([go[0]*sg,go[1],go[2]])+x*.071+Y*.029+Z*.02
        o.bulb(cl,joint,(.096,.097,.101),navy,s=27,h=12)
        o.tube(cl,[joint,mix(joint,elbow,.27),mix(joint,elbow,.62),mix(joint,elbow,.88),elbow],[(.088,.097),(.093,.093),(.078,.075),(.066,.074),(.061,.066)],gun,28,True,(5,6),Z)
        o.tube(ac,[mix(joint,elbow,t)for t in [.081,.21,.38,.55]],[(.092,.097),(.099,.095),(.093,.091),(.085,.085)],WHITE,22,up=Z)
        o.bulb(veil,elbow,(.065,.077,.071),blk,s=22,h=12)
        o.tube(cl,[elbow,mix(elbow,palm,.29),mix(elbow,palm,.51),mix(elbow,palm,.61),mix(elbow,palm,.78),palm],[(.061,.066),(.069,.072),(.051,.061),(.054,.058),(.043,.046),(.033,.034)],navy,25,True,(5,6),Y)
        o.rod(ac,mix(elbow,palm,.77),mix(elbow,palm,.822),.049)
        o.bulb(cl,palm-Y*.013-Z*.016,(.059,.046,.065),bk,s=21,h=13);o.bulb(veil,palm+Y*.009,(.055,.034,.044),gun,s=21,h=13)
        o.tube(veil,[joint-X*.05*sg+back*.087,J(.875)+x*.108+back*.152,pack+x*.104+back*.044,pack-a*.14+x*.108+back*.036,pack-a*.192+x*.073],.017,blk,12)
    centre=shoulder+Y*.164-Z*.127
    o.rod(cl,shoulder,centre,.101,bk,26)
    lib.add('helmet'+str(which),fullface(which))
    lib.extras['top'].append([centre.tolist(),hip.tolist()])
    lib.add('jumper'+str(which),o)
    # Simplified rider and bike for the distant field. Crease edges survive at 40 pixels.
    o=Model()
    for ax in [v(rig['front']),v(rig['rear'])]:
        o.rod(ac,ax,bb,.046,WHITE,6)
    o.rod(ac,v(rig['front']),bar,.044,WHITE,6)
    o.rod(ac,bar-Y*.18,bb,.072,WHITE,6);o.rod(ac,hip,bb,.043,WHITE,6)
    o.rod(veil,bar-X*.41,bar+X*.41,.027,blk,6)
    o.tube(ac,[hip,J(.42),shoulder],[.164,.168,.201],WHITE,8)
    o.bulb(veil,hip,(.186,.169,.17),blk,s=9,h=6)
    o.bulb(ac,centre,.159,WHITE,s=10,h=7);o.bulb(veil,centre-Z*.049,.141,blk,s=9,h=7)
    for d in [-1,1]:
        x=d*X
        o.tube(ac,[shoulder+x*.144,Y*1.142+x*.40,bar+x*.36],[.103,.067,.051],WHITE,6)
    o.bulb(veil,pack,(.15,.24,.09),gun,basis0,10,7);decal(o,pack+back*.099,X*.18,a*.16,6,which)
    lib.add('pack'+str(which),o)
lib.extras={'top':[],'limbs':{}}
wheel=Model();wheel.ring(veil,N,X,.907,.098,bk,20,4)
for j in range(6):wheel.rod(veil,N,rotate(X,j*TAU/6)@Y*.91,.024,blk,3,caps=False)
lib.add('far_rim',wheel)
for k in range(6):racer(k)
lib.save('team',compressed=True)
