"""Bake cylindrical alpine relief over licensed photographic skies. No run-time inference.
The ridges are several thousand separately shaded terrain samples per azimuth.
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
    t=r.random();tilt=np.sin(az*pi*12.0+4.)*30.
    phase=pi*(az*2-1);ang=phase-1.46
    y=np.zeros((rows,W),f);peak=np.zeros((1,W),f)
    for j in range(28):
        a=r.uniform(-.5,.5);s=r.uniform(.042,.124);offset=(az-a)%1.-.5
        value=r.uniform(.18,1.25); q=value*np.maximum(0.,1.-abs(offset)/s)**1.22
        if mesa:q=value/(1+abs(offset/s)**9)
        peak=np.maximum(peak,q)
    if snow:
        for a,b,c in [(.478,.129,1.15),(.595,.09,1.08),(.41,.099,.98)]:peak=np.maximum(peak,c*np.maximum(0.,1.-abs((az-a)/b))**1.09)
    ridge=field(r,rows,273,.87)*47.;motion=field(r,rows,96,.78)*18.
    ridged=0.;norm=1.
    for i,sc in enumerate([130,63,32,17,9,4,2,1.25]):
        vals=field(r,rows,sc,.56 if not mesa else .31);n=(.92-abs(vals))
        ridged+=n*float(sc)**.85*norm;norm=np.clip(.92+n*.45,.32,1.)
    if not mesa:
        hbase=peak*(314. if snow else 211.)+tilt+(22 if snow else -68.)
        bend=np.abs(d-.76-.057*np.sin(az*54*pi))*1.07
        y=hbase-bend*1030+ridge*1.21+motion+.94*ridged
        y=y*(1.-.127*layer)-layer*201. - (1.-d)**7*564.
    else:
        far=field(r,rows,154,.83);tower=(1+np.tanh(4.*(far+.28)))*.5
        y=peak*116.-np.abs(d-.71)*920.+tower*118.+ridge*.64+ridged*.32-91.-layer*105.
        y=np.minimum(y,peak*110.+59.+tilt*.34+ridged*.117-layer*102.)
    g,h=np.gradient(y);n=np.sqrt(1.+.41*g*g+.62*h*h)
    # Sun on one side of the col, blue bounce and deep cut gullies on the other.
    lit=np.clip((.61+.73*g*np.cos(ang)-.77*h*np.sin(ang))/n,.0,1.)
    slope=gaussian_filter(y,2.1);g0,h0=np.gradient(slope);shade=np.clip((.46+.58*g0*np.cos(ang)-.57*h0*np.sin(ang))/np.sqrt(1+.31*g0*g0+.44*h0*h0),.0,1.)
    light=lit*.73+shade*.27;ice=np.clip((y+layer*120.+18.+ridge*.31-(0 if snow else 240.))*.009+1.97/n-1.14,0.,1.)
    dark=np.array([49,70,87],f);slate=np.array([149,144,140],f)
    if mesa:dark=np.array([106,56,59],f);slate=np.array([210,118,71],f);ice=ice*0
    if layer==1 and zone==1:dark=np.array([34,68,76],f);slate=np.array([119,143,125],f)
    c=dark+(slate-dark)*light[:,:,None]
    white=np.array([121,156,192],f)+light[:,:,None]*np.array([148,117,87],f)
    c+=(white-c)*ice[:,:,None]
    haze=np.array([183,207,220] if not mesa else [255,165,111],f)
    fog=np.clip(.23-layer*.17+(.31 if snow else .2)*np.clip(.64-y/284.,0,1.)+.19*np.maximum(.0,np.cos(phase-.45))**12,.0,.85)
    c+=(haze-c)*fog[:,:,None]
    # Z-buffer each azimuth independently. Taking the first surface from the
    # observer hides the backfaces without smoothing the skyline.
    level=np.clip(np.rint(H*.525-y),1,H-1).astype(np.int32)
    return level,np.uint8(np.clip(c,.0,255.))

def bake(zone):
    r=np.random.default_rng(1457+zone);src_name=['','pizzo_pernice','pizzo_pernice','sunset_in_the_chalk_quarry'][zone]
    source=np.array(Image.open(src/(src_name+'.jpg')).convert('RGB').resize((W,W//2),Image.Resampling.LANCZOS))
    pix=np.arange(H);elev=(.525-pix/H)/.61
    if zone==3:
        x=np.rint((az+.044)*W).astype(int)%W;y=np.clip(np.rint((.45-elev*.71)*W/(2*pi)),0,1380).astype(int)+978
    else:
        x=np.rint((az+.035)*W).astype(int)%W;y=np.clip(np.rint((pi/2-elev*.93)*W/(2*pi)),0,1400 if zone==2 else 1469).astype(int)
    out=source[np.clip(y,0,source.shape[0]-1)[:,None],x].astype(f)
    haze=np.array([200,221,234],f)
    if zone==3:
        haze=np.array([255,171,111],f);out*=np.array([1.45,1.08,.83],f)
    else:out*=np.array([1.,1.08,1.12],f)
    fade=np.clip((.41-elev[:,None,None])/.42,0.,1.).astype(f) if zone!=3 else np.clip((.11-elev[:,None,None])/.23,0.,1.).astype(f)
    out+=(haze-out)*fade
    for k in [0,1]:
        levels,lit=peak(r,zone,k);idx=np.full((H,W),65535,dtype=np.uint16);xx=np.arange(W)
        for j in range(len(levels)-1,-1,-1):idx[levels[j],xx]=j
        # The first higher projected sample completely covers lower elevations.
        np.minimum.accumulate(idx,axis=0,out=idx);valid=idx!=65535
        idx[~valid]=0;out[valid]=lit[idx,xx][valid]
    # Jagged valley reflected in distant water well below the pass.
    q=np.arange(H)[:,None];w=az*math.tau
    # Atmospheric fallout in the ravines. A thin layer of orographic cloud sits below the road.
    mist=field(r,H,267,3.9)+field(r,H,82,4.9)*.43+field(r,H,34,3.1)*.25+field(r,H,11,2.6)*.103
    vapor=np.clip((q-986.)/622.+.19*mist,.0,1.)**1.54
    if zone!=3:
        cloud=np.clip((q-1110.-mist*140.)/240.,0.,1.)*.78
        tint=np.array([210,228,237] if zone==1 else [184,210,236],f)+np.clip(mist[:,:,None]*11.,-23.,15.)
        out+=(tint-out)*(.48*vapor+cloud*.47)[:,:,None]
    else:out+=(np.array([254,169,104],f)-out)*(.66*vapor)[:,:,None]
    low=H*.525+508+mist*67.-(63.*np.sin(w*7)+35.*np.cos(w*16))
    if zone==1:
        mask=np.clip((q-low)/138.,0.,1.)[:,:,None];lake=np.array([73,151,167],f)+19.*np.sin(3*w[:,:,None])+field(r,H,6,4.)[:,:,None]*2.1
        out+=(lake-out)*mask*.31
    img=Image.fromarray(np.uint8(np.clip(out,0.,255.)))
    img.save(art.parent/'art'/('horizon%d.jpg'%zone),quality=94,subsampling=0)
    img.crop((2010,365,4280,1650)).resize((1140,645)).save(test/('summits%d.jpg'%zone),quality=93)
if __name__=='__main__':
    for n in (1,2,3):bake(n)
