"""Bake stable local contact shadows and verge occlusion in centre-line UV space.
High density geometry uses a staggered atlas of 80-metre ribbons; 3 m of pad protects the edge.
"""
from PIL import Image
from ridge import *
from scipy.spatial import cKDTree
import json

def write_mask():
    cols=8;rows=4;w=256;h=1024;length=80;overhang=6;scale=11.
    W,H=cols*w,rows*h
    shadow=np.zeros((H,W),dtype=np.float32)
    def spot(s,x,rx,ry,density):
        if abs(x)>11.5 or s<-3 or s>2448:return
        for block in [int(s//length)-1,int(s//length),int(s//length)+1]:
            if block<0 or block>=32:continue
            bx=(block%cols)*w;by=(block//cols)*h;u=bx+w*.5+x*scale;v=by+(s-block*length+overhang)*scale
            if v<by-ry*scale or v>by+h+ry*scale:continue
            x0=max(bx,int(u-rx*scale));x1=min(bx+w,int(u+rx*scale)+1);y0=max(by,int(v-ry*scale));y1=min(by+h,int(v+ry*scale)+1)
            if x0>=x1 or y0>=y1:continue
            dq=(np.arange(x0,x1)-u)**2/(rx*scale)**2;dr=(np.arange(y0,y1)-v)**2/(ry*scale)**2
            tmp=density*np.maximum(0.,1.-dr[:,None]-dq[None,:])**1.6;shadow[y0:y1,x0:x1]+=tmp
    F=open(art/'trees.ride','rb');assert F.read(4)==b'FTR2';d=json.loads(F.read(struct.unpack('<I',F.read(4))[0]));
    def field():return F.read(struct.unpack('<I',F.read(4))[0]);
    for ch in d['meshes'].values():
        for tag,dual in ch:
            for i in range(5+int(dual)):field()
    tree=cKDTree(np.column_stack([XX,ZZ]));
    for tag,k,layer,shadows,n in d['mm']:
        ar=np.frombuffer(field(),dtype='<f4').reshape(-1,16)
        if tag in ('far0','far1','grass1','grass0','grass2','stone0'):continue
        pos=ar[:,[3,7,11]];idx=tree.query(pos[:,[0,2]])[1]
        xs=(pos[:,0]-XX[idx])*np.cos(HD[idx])+(pos[:,2]-ZZ[idx])*np.sin(HD[idx]);sz=np.linalg.norm(ar[:,[0,4,8]],axis=1)
        for t,x,a in zip(S[idx],xs,sz):
            if timber(t) or abs(x)>10.5:continue
            rad=0.7;strength=.65
            if tag.startswith('fir'):rad=1.56 if int(tag[-1])<4 else .67;strength=.75
            if tag.startswith('stone'):rad=1.79;strength=.85
            if tag=='fern':rad=.73;strength=.42
            if tag=='timber':rad=.57;strength=.52
            spot(t,x,rad*a,rad*a,strength)
            if tag.startswith('fir') or tag.startswith('stone'):spot(t,x,rad*a*.54,rad*a*.54,.77)
    for t,x,r in LOGS:spot(t,x,r*2,.84,.69);spot(t,x,r*1.36,.44,1.)
    for t,x,r in ROCKS:spot(t,x,r*2.04,r*1.83,.92);spot(t,x,r*.94,r*.98,1.14)
    for t,x in GATES:
        if not timber(t):
            for sg in [-1.,1.]:spot(t,x+sg*.95,.36,.26,.48)
    for s,l in RAMPS:
        for j in range(2,12):
            t=s-5.6+j*.45;spot(t,0.,3.2,1.05,.25)
    # one channel for AO; others deliberately omitted.
    mask=Image.fromarray(np.uint8(np.exp(-.78*shadow)*255));mask.save(base.parent/'game'/'art'/'contact.png')
if __name__=='__main__':write_mask()
