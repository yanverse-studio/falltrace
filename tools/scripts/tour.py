"""Fixed event pack: four regions, eight authored course profiles per region.
The two split bridges, sector clocks and finish gantry share stationing. All
other horizontal polylines, grades and obstacles are baked before play.
"""
import os,random,math
from pathlib import Path
from dataclasses import dataclass
from collections import namedtuple

Course = namedtuple('Course','name gradient amplitude sweep width pulse')
#      elevation • angle • distance between turns • shoulder width • rhythm
GROUPS=[
 ('迷雾森林','MISTWOOD','晨光坡 断谷栈道 蕨谷急弯 双峰悬桥 林场冲线','泥地与湿木桥交替，贴内弯穿过松林。',[
 Course('雾脊林道',.178,32,44,0,0),Course('溪畔长坡',.156,23,58,.22,1),Course('杉木折返',.181,32,42,.10,2),Course('山雀小径',.169,27,36,-.12,3),Course('环湖飞线',.206,32,55,.08,4),Course('苔石回环',.188,35,45,-.15,2),Course('密林追风',.218,29,35,-.18,3),Course('林海终降',.24,39,47,-.22,5)]),
 ('云海绝壁','SKYSHORE','悬崖腰线 云端栈道 海蚀壁 天堑 飞石岬','橙色路桩外是深谷，入弯前收住车速。',[
 Course('断云天路',.221,31,56,-.30,1),Course('蓝湾飞瀑',.176,24,53,-.08,4),Course('白浪山脊',.205,28,44,-.10,3),Course('孤鹰栈道',.209,35,52,-.28,2),Course('云间回头',.229,38,49,-.23,5),Course('逐浪弯道',.19,27,38,-.49,2),Course('猎风尖峰',.25,33,47,-.44,1),Course('刀锋边界',.262,38,51,-.54,5)]),
 ('极昼雪岭','FROSTLINE','雪松台 冰川栈道 蓝冰坡 风雪隘口 冻湖冲线','雪面抓地弱，提前制动。宽胎的霜线更稳。',[
 Course('冰川隘口',.188,25,50,.13,2),Course('雪原晨光',.149,21,59,.25,1),Course('冻湖弧线',.179,29,49,.22,5),Course('冰蓝裂谷',.202,30,44,.04,2),Course('北坡雪廊',.214,34,51,.02,4),Course('银松飞跃',.225,27,39,-.07,3),Course('雪雾急弯',.193,31,42,-.17,5),Course('冰脊之巅',.243,36,47,-.22,2)]),
 ('赤砂峡谷','RED MESA','日落台 拱门桥 干河床 砂岩甬道 烽火台','穿过天然石拱，提防碎砂和悬空外弯。',[
 Course('落日石门',.203,28,52,.02,3),Course('赤土长滩',.164,25,62,.18,4),Course('火岩径流',.198,28,39,-.04,1),Course('余晖裂隙',.188,33,44,.05,5),Course('巨人阶梯',.248,38,58,-.12,4),Course('黄沙回旋',.217,37,48,-.20,2),Course('暮色追影',.236,28,37,-.12,5),Course('日蚀绝巅',.269,40,49,-.32,3)])]
COURSE=int(os.getenv('FALLTRACE_ROUTE','0'))
assert 0<=COURSE<32
ZONE,ROUND=divmod(COURSE,8)
AREA,CODE,SECTIONS,HINT,TRAILS=GROUPS[ZONE];ROUTE=TRAILS[ROUND];SUFFIX='_%02d'%(COURSE+1) if COURSE else ''
# Open ledges are part of the physical track description, not an invisible wall.
LEDGES=[[],[(49,508,1),(618,668,1),(855,1149,1),(1212,1573,-1),(1774,2001,-1),(2079,2321,1)],[(438,502,1),(875,952,1),(1465,1573,-1),(1830,1998,-1)],[(163,324,1),(888,1125,1),(1277,1451,-1),(1816,1987,-1),(2168,2296,1)]][ZONE]

def design(bearings,grades,ramps,rocks,logs,gates):
    if not COURSE:return bearings,grades,ramps,rocks,logs,gates
    rng=random.Random(7001+COURSE*983)
    profile=ROUTE;u=rng.uniform
    # Each large span has its own constant chord direction and gradient; the
    # forest/flying line split can therefore close exactly on the far side.
    anchors=[(14,0),(678,rng.randint(-18,14)),(848,0),(1588,rng.randint(-15,18)),(1766,0),(2375,0)]
    anchors[2]=(848,anchors[1][1]);anchors[4]=(1766,anchors[3][1])
    path=[(-48,0)]
    for seg in range(0,6,2):
        a,hd=anchors[seg];b,tail=anchors[seg+1]
        n=round((b-a)/profile.sweep);length=(b-a)/n
        sign=rng.choice([-1,1]);phase=u(0,math.tau);path.append((a,hd))
        for k in range(1,n):
            s=round(a+length*(k+u(-.118,.118)))
            if (k+seg+profile.pulse)%7!=4:sign*=-1
            yaw=round(8*math.sin(k*1.83+phase)+sign*profile.amplitude*u(.54,1.03))
            # Separate entry, coast and late apex. Bound peak lateral acceleration.
            yaw=max(path[-1][1]-(s-path[-1][0])*1.51,min(yaw,path[-1][1]+(s-path[-1][0])*1.51))
            yaw=max(tail-(b-s)*1.47,min(yaw,tail+(b-s)*1.47));path.append((s,round(yaw,1)))
        path.append((b,tail))
    path.append((2496,0))
    # Signature opening sections; allow the distant landscape to appear around the curve.
    if COURSE==8:
        path=[(-48,0),(13,0),(54,24),(104,-27),(156,8),(201,31),(255,-29),(312,26),(352,-7),(418,-38),(465,16),(523,-23),(568,14),(610,-25),(654,-11),(678,anchors[1][1])]+[p for p in path if p[0]>678]
    elif COURSE==16:
        path=[(-48,0),(15,0),(64,-18),(111,14),(171,30),(224,-19),(266,22),(322,-25),(363,6),(408,25),(446,-9),(486,14),(532,-29),(609,17),(658,5)]+[p for p in path if p[0]>=678]
    elif COURSE==24:
        path=[(-48,0),(14,0),(49,13),(110,-16),(170,25),(234,-24),(299,9),(341,29),(407,-24),(454,28),(497,-21),(568,22),(621,-24),(655,-12)]+[p for p in path if p[0]>=678]
    g=profile.gradient
    grade=[(-48,0),(7,.025)]
    for a,b in [(22,680),(846,1588),(1764,2341)]:
        t=a
        while t<b-25:
            if t!=846 and t!=1764:
                v=g+u(-.093,.086)+.026*math.sin(t*.023+profile.pulse)
                if COURSE==8 and t<142:v+=.065
                grade.append((t,round(min(.393,max(.073,v)),4)))
            t+=rng.randint(29,72)
        grade.append((b,round(g*.91,4)))
        if b<2300:grade.append((846 if b==680 else 1764,round(g*.91,4)))
    grade.extend([(2375,.079),(2400,.041),(2450,0),(2496,0)])
    # Do not overlap a jump with a bridge, ford, finish arch or rockfall.
    ranges=[(142,179),(372,393),(639,654),(879,916),(1121,1140),(1306,1330),(1509,1533),(1814,1838),(2086,2113),(2243,2269),(2342,2350)]
    ramps=[(rng.randint(a,b),round(u(.89,1.59)+.15*int(k in [0,3,9]),2)) for k,(a,b) in enumerate(ranges)]
    if ROUND==0:ramps[0]=(157,1.55)
    def layout(items,reach,markers=False):
        out=[]
        for j,(s,x,*rad) in enumerate(items):
            side=1 if (rng.random()<.48) else -1
            if markers and out and j%3!=0:side=-1 if out[-1][1]>0 else 1
            t=s+rng.randint(-reach,reach)
            if 654<s<689:side=-1
            if markers and 545<s<607:t=s
            out.append((t,round(abs(x)*side*u(.93,1.048),2),*rad))
        return out
    rocks=layout(rocks,6);logs=layout(logs,6);gates=layout(gates,10,True)
    # Give each rock a driveable passage. Place markers ahead of, not inside, solid obstacles.
    gates=[(t,-math.copysign(abs(x),near[1]) if abs(near[0]-t)<11 else x) for t,x in gates for near in [min(rocks+logs,key=lambda q:abs(t-q[0]))]]
    return path,grade,ramps,rocks,logs,gates
