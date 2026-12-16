"""Fauna, streamer rig, wind-driven debris and trail warnings for Mistwood."""
from geometry import *
lib=Library();DARK='141f21';ORANGE='ff5524';BRASS='c38e40';PAL='f6f3de';BLACK='0e1419';ALLOY='767c78';BLUE='71d7e3'

def windsock():
    p=Model();p.rod('metal',-Y*.34,Y*3.78,.034,DARK,11)
    for i in range(8):p.rod('paint',Y*(1.21+i*.24),Y*(1.35+i*.24),.039,PAL if i%2==0 else ORANGE,10)
    p.rod('metal',Y*3.49,Y*3.63,.081,ALLOY,12);p.rod('paint',Y*3.7,Y*3.89,.058,ORANGE,14)
    p.box('paint',Y*.42,(.25,1.09,.25),DARK)
    lib.add('post',p)
    o=Model();base=X*.47
    for i in range(6):
        a=i*TAU/6;o.rod('metal',N,base+rotate(X,a)@Y*.29,.009,ALLOY,6)
    o.ring('metal',base,X,.283,.019,ALLOY,24,8)
    for i in range(6):
        u=np.linspace(i,i+1,5)
        pts=[base+X*t*.39 for t in u]
        o.tube('fabric',pts,.287-.0303*u,ORANGE if i%2==0 else PAL,22,False,(2,3))
    for k in [0,1,2]:
        q=base+X*2.341+rotate(X,TAU*k/3)@Y*.093
        o.quad('fabric',q-Y*.024,q+Y*.024,q+X*.467+Y*.013,q+X*.467-Y*.013,ORANGE)
    lib.add('sleeve',o)

def warning(water=False):
    o=Model();p=Y*1.65;c=BLUE if water else ORANGE
    o.rod('metal',-Y*.46,p+Y*.36,.027,DARK,7);o.box('paint',p,(.908,.898,.049),DARK,rotate(Z,m.pi*.25))
    o.box('paint',p+Z*.029,(.837,.837,.017),c,rotate(Z,m.pi*.25))
    o.box('paint',p+Z*.041,(.792,.792,.012),DARK,rotate(Z,m.pi*.25))
    o.box('paint',p-Y*.769,(.69,.163,.055),c)
    for k in range(4):
        a=p-Y*.835+X*(k*.158-.261)+Z*.033;o.beam('paint',a,a+X*.071+Y*.133,.066,.017,DARK,Z)
    p+=Z*.055
    if water:
        for k in [-1,0,1]:
            x=np.linspace(-.282,.282,36);pts=[p+Y*(k*.106+.038*m.sin(24*t))+X*t for t in x]
            o.tube('paint',pts,.023,PAL,7)
    else:
        o.add('paint',[p+X*.113+Y*.298,p+X*.272+Y*.119,p+X*.267-Y*.159,p-X*.082-Y*.165,p+Y*.054],[[0,1,4],[1,2,4],[4,2,3]],Z,None,PAL)
        for x,h,r in [(-.04,.192,.062),(-.16,.071,.05),(-.252,-.116,.073),(-.12,-.113,.034)]:
            a=p+x*X+h*Y;o.rod('paint',a,a+Z*.01,r,c,6)
    lib.add('ford' if water else 'slide',o)

def fauna():
    # A small forest corvid. Outboard primary feathers flex about the wrist.
    o=Model();o.tube('paint',[Z*.178,Z*.085,N,-Z*.11,-Z*.164],[.029,.062,.082,.071,.038],'182327',14)
    o.bulb('paint',Y*.052-Z*.141,(.058,.059,.067),'131b23',s=12,h=8)
    o.rod('paint',Y*.061-Z*.186,Y*.041-Z*.278,.033,BLACK,9,.003)
    for sg in [-1,1]:
        o.bulb('paint',Y*.067-Z*.164+X*.047*sg,(.008,.009,.008),'404738',s=6,h=4)
        o.rod('paint',-Y*.051+Z*.032+X*.016*sg,-Y*.152+X*sg*.043+Z*.008,.008,BLACK,5)
        for i in range(4):
            w=i*.02*sg;endp=Z*(.368-i*.018)+X*w*1.46
            o.quad('paint',X*(-.024+w*.48)+Z*.1,X*(.024+w*.48)+Z*.1,endp+X*.024,endp-X*.024,'192228')
    lib.add('bird',o)
    for sg in [-1,1]:
        o=Model();d=X*sg
        o.tube('paint',[N,d*.12+Z*.026,d*.273-Z*.047],[(.106,.024),(.132,.021),(.092,.016)],'222b32',10,True,(1,2),Y)
        for i in range(8):
            q=d*(i*.033)+Z*.016;a=q+Z*(.185-.008*i)+d*.064
            o.quad('paint',q-d*.023,q+d*.024,a+d*.023,a-d*.023,'192734' if i%2==1 else '111d27')
        lib.add('arm%d'%sg,o)
        o=Model();o.tube('paint',[N,d*.113,d*.213+Z*.043],[(.087,.013),(.071,.011),(.034,.007)],'1c232a',9,True,(1,2),Y)
        for i in range(7):
            a=Z*(.062-.019*i)+d*.04;b=d*(.127+.044*i)+Z*(.221-.032*i)
            q=unit(np.cross(b-a,Y));o.quad('paint',a-q*.039,a+q*.039,b+q*.012,b-q*.012,'101920' if i%2==1 else '17202c')
        lib.add('tip%d'%sg,o)

def debris():
    o=Model()
    for sg in [-1,1]:
        p=[]
        for j in range(8):
            t=j/7.;q=Z*(t-.48)+Y*(t**2)*.16
            p+=[q,q+X*m.sin(t*3.14)*sg*.258-Y*.091]
        o.add('leaflet',p,grid_f(2,7)[:,::sg],None,None,gray(.85 if sg<0 else 1.))
    lib.add('windleaf',o)
    o=Model();o.bulb('paint',N,(.75,.68,1.),WHITE,s=5,h=3);lib.add('grains',o)
    o=Model();o.bulb('droplet',N,(.63,.68,1.),WHITE,s=5,h=4);lib.add('beads',o)
    o=Model();o.panel('mist',N,X,Y,WHITE);lib.add('vapour',o)

if __name__=='__main__':
    windsock();warning();warning(True);fauna();debris();lib.save('events')
