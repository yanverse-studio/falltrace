"""Bake the distant skyline over CC0 photographic skies. The lower valley,
water and nearer mountain ranges are separate meshes in backcountry.py.
"""
from geometry import art,src,test
import numpy as np
from scipy.ndimage import map_coordinates,gaussian_filter
from PIL import Image
import math
Image.MAX_IMAGE_PIXELS=None
W,H=6144,2048
f=np.float32
pi=np.pi; az=np.arange(W,dtype=f)[None,:]/W

def field(r,h,scale,stretch=1.):
    n=round(W/scale);z=max(2,round(h/scale*stretch));a=r.normal(0,1,(z+4,n)).astype(f)
    xy=np.mgrid[:h,:W].astype(f);xy[0]*=stretch/scale;xy[0]+=1;xy[1]*=n/W
    return map_coordinates(a,xy,mode='grid-wrap',order=1)
def peak(r,zone,layer):
    rows=750;d=np.linspace(.0,1.,rows,dtype=f)[:,None];snow=zone==2;mesa=zone==3
    tilt=np.sin(az*pi*12.0+4.)*30.
    phase=pi*(az*2-1);ang=phase-1.46
    y=np.zeros((rows,W),f);peak=np.zeros((1,W),f)
    for j in range(14 if mesa else 20):
        a=r.uniform(-.5,.5);s=r.uniform(.049,.126);offset=(az-a)%1.-.5
        value=r.uniform(.30,1.06); q=value*np.maximum(0.,1.-abs(offset)/s)**1.12
        if mesa:q=value/(1+abs(offset/(.57*s))**14)
        peak=np.maximum(peak,q)
    main=[[(.447,.088,1.1),(.578,.102,1.19)],
          [(.385,.086,1.03),(.518,.054,.84),(.623,.084,1.10)],
          [(.455,.086,1.22),(.592,.114,1.12),(.363,.065,.89)],[]][zone]
    if layer==0:
        for a,b,c in main:peak=np.maximum(peak,c*np.maximum(0.,1.-abs((az-a)/b))**1.09)
    ridge=field(r,rows,267,.96)*38.;motion=field(r,rows,96,.87)*14.
    ridged=0.;norm=1.
    for i,sc in enumerate([130,63,32,17,9,4,2,1.25]):
        vals=field(r,rows,sc,.91 if not mesa else .44);n=(.84-abs(vals))
        ridged+=n*float(sc)**.85*norm;norm=np.clip(.92+n*.45,.32,1.)
    if not mesa:
        # A shifting crest with oblique spurs instead of vertically extruded
        # teeth. Carry detail down the slope along its drainage direction.
        warp=(1.-d)*119.*np.sin(phase*9.)+ridge*1.24+motion
        at=np.arange(W,dtype=f)[None,:]+warp
        peak=np.interp(at,np.arange(W),peak[0],period=W).astype(f)
        hbase=peak*[266.,234.,308.,0.][zone]+tilt+[-28.,-47.,9.,0.][zone]
        bend=np.abs(d-.76-.048*np.sin(az*32*pi))
        y=hbase-bend*784+ridge+motion+.57*ridged
        y=y*(1.-.26*layer)-layer*129. - (1.-d)**7*564.
        if zone==1:
            # Several open sea passages, not an enclosing ring of peaks.
            straits=np.power(.5+.5*np.cos(phase*4.-1.19),3.)
            y-=straits*359.
    else:
        far=field(r,rows,154,.83);tower=(1+np.tanh(4.*(far+.28)))*.5
        y=peak*158.-np.abs(d-.71)*785.+tower*125.+ridge*.72+ridged*.31-126.-layer*114.
        y=np.minimum(y,peak*142.+64.+tilt*.34+ridged*.095-layer*127.)
    g,h=np.gradient(y);n=np.sqrt(1.+.41*g*g+.62*h*h)
    # Sun on one side of the col, blue bounce and deep cut gullies on the other.
    lit=np.clip((.61+.73*g*np.cos(ang)-.77*h*np.sin(ang))/n,.0,1.)
    slope=gaussian_filter(y,2.1);g0,h0=np.gradient(slope);shade=np.clip((.46+.58*g0*np.cos(ang)-.57*h0*np.sin(ang))/np.sqrt(1+.31*g0*g0+.44*h0*h0),.0,1.)
    # Cast shadows from successively larger spurs towards the rising sun.
    occlude=np.zeros_like(y)
    for off in (6,19,53,116):
        near=np.roll(slope,-off,axis=1)
        occlude=np.maximum(occlude,np.clip((near-slope-off*.51)/(off*.51+9.),0.,1.))
    light=(lit*.39+shade*.61)*(1.-occlude*.72)
    ice=np.clip((y+layer*56.+ridge*.51-[203.,231.,97.,0.][zone])*.009+1.86/n-1.09,0.,1.)
    dark=np.array([35,53,79],f);slate=np.array([151,150,133],f)
    if mesa:dark=np.array([105,47,58],f);slate=np.array([217,104,53],f);ice=ice*0
    if layer==1 and zone in (0,1):dark=np.array([18,58,67],f);slate=np.array([95,132,104],f)
    c=dark+(slate-dark)*light[:,:,None]
    if mesa:
        band=y+np.sin(phase*9.)*13.+motion*.29+ridge*.37
        c*=(.91+.07*np.sin(band*.12)+.033*np.sin(band*.49)+.016*np.sin(band*1.4))[:,:,None]
        c+=(np.array([181,96,102],f)-c)*(.32 if layer==0 else .17)
    white=np.array([85,126,179],f)+light[:,:,None]*np.array([190,139,72],f)
    c+=(white-c)*ice[:,:,None]
    haze=np.array([183,207,220] if not mesa else [255,165,111],f)
    fog=np.clip(.22-layer*.13+.24*np.clip(.68-y/264.,0,1.)+.13*np.maximum(.0,np.cos(phase-.66))**12,.0,.85)
    c+=(haze-c)*fog[:,:,None]
    # Z-buffer each azimuth independently. Taking the first surface from the
    # observer hides the backfaces without smoothing the skyline.
    level=np.clip(np.rint(H*.525-y),1,H-1).astype(np.int32)
    return level,np.uint8(np.clip(c,.0,255.))

def forest_plate(out, source):
    # The first sharp change to a darker blue below the sky in Alps Field
    # traces the actual tree line. Keep the real bands of rock and woodland
    # under the new peaks, leaving out the photographed meadow and houses.
    x=np.rint((az+.092)*W).astype(int)%W
    line=1017+np.argmax(source[1017:1580,:,2]<183,axis=0)
    line=gaussian_filter(line.astype(f),1.3,mode='wrap')
    q=np.arange(900,1510,dtype=f)
    y=1196+(q-H*.525)*.978
    forest=source[np.rint(y).astype(int)[:,None],x].astype(f)
    forest*=np.array([.76,.82,.71],f)
    forest+=np.array([4,12,8],f)
    forest+=(np.array([129,176,184],f)-forest)*.20
    blend=np.clip((y[:,None]-line[x])/7.,0.,1.)*np.clip((1510.-y[:,None])/112.,0.,1.)
    out[900:1510]+=(forest-out[900:1510])*blend[:,:,None]

def bake(zone):
    r=np.random.default_rng(1457+zone);src_name=['alps_field','pizzo_pernice','pizzo_pernice','sunset_in_the_chalk_quarry'][zone]
    source=np.array(Image.open(src/(src_name+'.jpg')).convert('RGB').resize((W,W//2),Image.Resampling.LANCZOS))
    pix=np.arange(H);elev=(.525-pix/H)/.61
    if zone==0:
        # Only use the sky, not the photographed foreground pasture.
        x=np.rint((az+.27)*W).astype(int)%W
        y=np.clip(np.rint(1050.-elev*806.),0,1060).astype(int)
    elif zone==3:
        x=np.rint((az+.044)*W).astype(int)%W;y=np.clip(np.rint((.45-elev*.71)*W/(2*pi)),0,1380).astype(int)+978
    else:
        # A gently remapped azimuth keeps the flagpole behind the summit out
        # of the panorama without changing the wrap at +/- pi.
        x=np.rint((.54+.35*np.sin((az-.5)*math.tau))*W).astype(int)%W
        y=np.clip(np.rint(1406.-elev*974.),0,1420).astype(int)
    out=source[np.clip(y,0,source.shape[0]-1)[:,None],x].astype(f)
    haze=np.array([200,221,234],f)
    if zone==3:
        haze=np.array([255,171,111],f);out*=np.array([1.34,.98,.77],f)
    else:out*=np.array([.84,1.03,1.09],f)
    fade=np.clip((.38-elev[:,None,None])/.46,0.,1.).astype(f) if zone!=3 else np.clip((.11-elev[:,None,None])/.23,0.,1.).astype(f)
    out+=(haze-out)*fade
    for k in ([0] if zone==0 else [0,1]):
        levels,lit=peak(r,zone,k);idx=np.full((H,W),65535,dtype=np.uint16);xx=np.arange(W)
        for j in range(len(levels)-1,-1,-1):idx[levels[j],xx]=j
        # The first higher projected sample completely covers lower elevations.
        np.minimum.accumulate(idx,axis=0,out=idx);valid=idx!=65535
        idx[~valid]=0
        if zone==1 and k==1:
            water=np.clip((np.arange(H)[:,None]-1114.)/9.,0.,1.)
            depth=np.clip((np.arange(H)[:,None]-1116.)/190.,0.,1.)
            sea=np.array([115,177,201],f)+depth[:,:,None]*np.array([-71.,-56.,-46.],f)
            out+=(sea-out)*water[:,:,None]
            distance=np.clip((1130.-levels.min(axis=0))/53.,0.,1.)
            out+=(lit[idx,xx]-out)*(valid*distance)[:,:,None]
        else:out[valid]=lit[idx,xx][valid]
    if zone==0:
        forest_plate(out,source)
    q=np.arange(H,dtype=f)[:,None];w=az*math.tau
    # Atmospheric fallout in the ravines. A thin layer of orographic cloud sits below the road.
    mist=field(r,H,267,3.9)+field(r,H,82,4.9)*.43+field(r,H,34,3.1)*.25+field(r,H,11,2.6)*.103
    vapor=np.clip((q-986.)/622.+.19*mist,.0,1.)**1.54
    if zone!=3:
        cloud=np.clip((q-1120.-mist*112.)/233.,0.,1.)*.74
        tint=np.array([[165,202,204],[198,226,237],[178,207,236]][zone],f)+np.clip(mist[:,:,None]*11.,-23.,15.)
        out+=(tint-out)*(.48*vapor+cloud*.47)[:,:,None]
        # Broken horizontal cloud bands separate the distant ridge lines.
        ribbon=np.exp(-((q-1142.+mist*68.-24.*np.sin(w*9.))/53.)**2)*(.25 if zone==1 else .14)
        out+=(tint+17.-out)*ribbon[:,:,None]
    else:out+=(np.array([254,169,104],f)-out)*(.66*vapor)[:,:,None]
    low=H*.525+508+mist*67.-(63.*np.sin(w*7)+35.*np.cos(w*16))
    if zone==1:
        mask=np.clip((q-low)/138.,0.,1.)[:,:,None];lake=np.array([73,151,167],f)+19.*np.sin(3*w[:,:,None])+field(r,H,6,4.)[:,:,None]*2.1
        out+=(lake-out)*mask*.31
    img=Image.fromarray(np.uint8(np.clip(out,0.,255.)))
    img.save(art.parent/'art'/('horizon%d.jpg'%zone if zone else 'summit.jpg'),quality=94,subsampling=0)
    img.crop((2010,365,4280,1650)).resize((1140,645)).save(test/('summits%d.jpg'%zone),quality=93)
if __name__=='__main__':
    for n in (0,1,2,3):bake(n)
