"""Small static scenery compiler. Units=meters, +Y up, -Z forward.
The archive is a JSON index and a series of Godot's packed arrays; meshes are not
regenerated at play time. The runtime never deserializes objects or external code.
"""
import numpy as np, math as m, random, json, struct, zlib
from pathlib import Path
from collections import defaultdict
base=Path(__file__).resolve().parents[1];art=base.parent/'game'/'meshes';src=base/'assets';test=base/'test';test.mkdir(parents=True,exist_ok=True)
X,Y,Z=np.eye(3);N=np.zeros(3);WHITE=(1,1,1,1);TAU=m.pi*2
v=np.array

def unit(x):
    x=np.array(x);return x/np.maximum(np.linalg.norm(x,axis=-1,keepdims=True),1.e-9)
def rotate(axis,r):
    x,y,z=unit(axis); c,s=m.cos(r),m.sin(r);a=1-c
    return np.array([[c+x*x*a,x*y*a-z*s,x*z*a+y*s],[y*x*a+z*s,c+y*y*a,y*z*a-x*s],[z*x*a-y*s,z*y*a+x*s,c+z*z*a]])
def yaw(a):
    c,s=m.cos(a),m.sin(a);return np.array([[c,0,s],[0,1,0],[-s,0,c]])
def basis(w,up=None):
    if up is None:up=Z if abs(w[2])<.9 else Y
    u=unit(np.cross(up,w));return np.array([u,np.cross(w,u),w]).T
def srgb(c):
    if isinstance(c,str):c=tuple(int(c[i:i+2],16)/255 for i in [0,2,4]);
    return (*[x/12.92 if x<.04045 else ((x+.055)/1.055)**2.4 for x in c[:3]],1 if len(c)==3 else c[3])
def gray(val,alpha=1):return (val,val,val,alpha)
def mix(a,b,t):return a*(1-t)+b*t
def grid_f(n,h=1):
    a=(np.arange(n-1)[None,:]+np.arange(h)[:,None]*n).flatten()[:,None]
    return (a+np.array([0,1,n,n,1,n+1])).reshape((-1,3))
def pcurve(pts,j=18):
    p=np.array(pts);t=np.linspace(0,1,j)[:,None]
    return sum(m.comb(len(p)-1,i)*t**i*(1-t)**(len(p)-1-i)*x[None,:] for i,x in enumerate(p))
def normcol(color,count):
    if isinstance(color,str):color=srgb(color)
    a=np.asarray(color)
    if a.ndim==1:a=np.broadcast_to(a,(count,len(a)))
    if a.shape[1]==3:a=np.c_[a,np.ones(count)]
    return a
class Model:
    def __init__(self):self.ch=defaultdict(list)
    def add(self,mat,pos,idx,norm=None,uv=None,col=WHITE,uv2=None):
        p=np.array(pos).reshape((-1,3));i=np.array(idx,dtype=int).reshape((-1,3))
        if norm is None:
            n=np.zeros_like(p,dtype=float);fn=np.cross(p[i[:,1]]-p[i[:,0]],p[i[:,2]]-p[i[:,0]])
            for k in range(3):np.add.at(n,i[:,k],fn)
            norm=unit(n)
        if np.ndim(norm)==1:norm=np.broadcast_to(norm,(len(p),3))
        if uv is None:uv=np.zeros((len(p),2))
        if uv2 is None:uv2=np.zeros((len(p),2))
        self.ch[mat].append((p,i,np.asarray(norm).reshape(-1,3),np.asarray(uv).reshape(-1,2),normcol(col,len(p)),np.asarray(uv2).reshape(-1,2)))
    def merge(self,b,obj=N,rot=np.eye(3),tr=lambda x:x):
        for mat,parts in b.ch.items():
            for p,i,n,uv,c,uv2 in parts:self.add(tr(mat),p@rot.T+obj,i,n@rot.T,uv,c,uv2)
    def quad(self,mat,a,b,c,d,col=WHITE,uv=(0,0,1,1),norm=None):
        x,y,x1,y1=uv
        self.add(mat,[a,b,c,d],[(0,1,2),(2,3,0)],norm or None if not isinstance(norm,np.ndarray)else norm,[(x,y1),(x1,y1),(x1,y),(x,y)],col)
    def panel(self,mat,o,w,h,col=WHITE,uv=(0,0,1,1),norm=None):
        w,h=np.array(w)*.5,np.array(h)*.5;self.quad(mat,o-w-h,o+w-h,o+w+h,o-w+h,col,uv,norm)
    def box(self,mat,o,size,col=WHITE,rot=np.eye(3),tex=0):
        p=np.array(o);q=(rot*np.array(size)).T
        for j in range(3):
            a=q[j];b=q[(j+1)%3];c=q[(j+2)%3];norm=rot[:,j]
            uv=(0,0,np.linalg.norm(b)*tex,np.linalg.norm(c)*tex)if tex else(0,0,1,1)
            for s in [1,-1]:self.panel(mat,p+a*(s*.5),b*s,c,col,uv,norm*s)
    def beam(self,mat,a,b,w,h=None,col=WHITE,up=None,tex=0):
        a,b=np.array(a),np.array(b);delta=b-a
        self.box(mat,(a+b)*.5,(w,h if h else w,np.linalg.norm(delta)),col,basis(unit(delta),up),tex)
    def rod(self,mat,a,b,r,col=WHITE,s=12,r2=None,caps=True,tex=(1,1)):
        self.tube(mat,[a,b],[r,r if r2 is None else r2],col,s,caps,tex)
    def tube(self,mat,points,r,col=WHITE,s=12,caps=True,tex=(1,1),up=None):
        pts=np.asarray(points,dtype=float);l=len(pts);r=np.asarray(r)
        if r.ndim==0:r=np.repeat(r,l)
        ax=unit(np.gradient(pts,axis=0));theta=np.linspace(0,TAU,s+1);t=np.linspace(0,1,l);ct,st=np.cos(theta)[:,None],np.sin(theta)[:,None]
        u=basis(ax[0],up)[:,0];vs=[];ns=[];uv=[];colors=[];cum=np.cumsum(np.r_[0.,np.linalg.norm(np.diff(pts,axis=0),axis=1)])
        if isinstance(col,str):col=srgb(col)
        col=normcol(col,l)
        for j,vec in enumerate(ax):
            u=unit(u-vec*np.dot(vec,u));v1=np.cross(vec,u);rd=ct*u+st*v1
            if r.ndim==1:
                vs.append(pts[j]+rd*r[j]);ns.append(rd)
            else:
                vs.append(pts[j]+ct*u*r[j,0]+st*v1*r[j,1]);ns.append(unit(ct*u/r[j,0]+st*v1/r[j,1]))
            uv.append(np.c_[theta/TAU*tex[0],np.repeat((1.-cum[j]/max(.00001,cum[-1]))*tex[1],s+1)])
            colors.extend([col[j]]*(s+1))
        self.add(mat,vs,grid_f(s+1,l-1),ns,uv,colors)
        if caps:
            for j,sg in [(0,-1),(-1,1)]:
                i=np.stack([np.zeros(s-2,dtype=int),np.arange(1,s-1),np.arange(2,s)],axis=1)[:,::sg]
                self.add(mat,vs[j][:-1],i,ax[j]*sg,np.hstack((ct,st))[:-1]*.5+.5,col[j])
    def ring(self,mat,o,axis,r,thick,col=WHITE,k=56,s=8):
        p=basis(unit(axis));t=np.linspace(0,TAU,k+1);pts=np.array(o)+r*(np.cos(t)[:,None]*p[:,0]+np.sin(t)[:,None]*p[:,1]);self.tube(mat,pts,thick,col,s,False,up=unit(pts[0]-o))
    def bulb(self,mat,o,r,col=WHITE,rot=np.eye(3),s=16,h=9):
        a,b=np.meshgrid(np.linspace(0,TAU,s+1),np.linspace(-1.57,1.57,h+1));v=np.dstack([np.cos(a)*np.cos(b),np.sin(b),-np.sin(a)*np.cos(b)]).reshape((-1,3));self.add(mat,(v*r)@rot.T+o,grid_f(s+1,h),unit(v/r)@rot.T,np.dstack([a/TAU,.5-b/np.pi]),col)
    def joined(self):
        for name,parts in self.ch.items():
            st=0;inds=[]
            for p,i,*_ in parts:inds.append(i[:,::-1]+st);st+=len(p)
            p,n,uv,col,uv2=[np.concatenate([part[i]for part in parts],axis=0).astype('<f4') for i in (0,2,3,4,5)]
            yield name,p,n,uv,col,uv2,np.concatenate(inds).reshape(-1).astype('<i4')

class Library:
    def __init__(self):self.meshes={}; self.extras={};self.multis=defaultdict(list);self.direct=[];self.extra_arrays={}
    def add(self,name,mesh,at=None,layer=0,shadow=True):
        assert name not in self.meshes,name
        self.meshes[name]=mesh
        if at is not None:self.direct.append([name,at,layer,shadow])
    def place(self,name,chunk,org,rot=np.eye(3),scale=1,col=WHITE,layer=0,shadow=True):
        buf=(*np.column_stack((rot*scale,org)).flatten(),*col)
        assert len(buf)==16
        self.multis[(name,int(chunk),int(layer),bool(shadow))].append(buf)
    def save(self,file,compressed=False):
        blocks=bytearray();meta={'meshes':{},'direct':self.direct,'mm':[],'data':self.extras,'arrays':{}}
        def packed(buf,dt):
            blk=buf.tobytes()
            if dt:
                blocks.extend(struct.pack('<III',len(blk)+8,dt,len(buf)))
            else:blocks.extend(struct.pack('<I',len(blk)))
            blocks.extend(blk)
        total_faces=0
        for k,mesh in self.meshes.items():
            meta['meshes'][k]=[]
            for tag,p,n,uv,c,uv2,i in mesh.joined():
                assert len(n)==len(p)==len(uv)==len(c)==len(uv2), (k,tag,len(n),len(p),len(c),len(uv),len(uv2));assert np.isfinite(n).all() and np.isfinite(p).all() and i.max()<len(p)
                use2=bool(np.any(uv2));meta['meshes'][k].append([tag,use2]);total_faces+=len(i)//3
                if compressed:
                    # Lossless indices, rider alignment and UVs. Quantise scenery below a pixel.
                    p=np.rint(p*2048.)/2048.;n=np.rint(n*512.)/512.;c=np.rint(c*255.)/255.
                packed(p,36);packed(n,36);packed(uv,35);packed(c,37)
                if use2:packed(uv2,35)
                packed(i,0)
        for key,scatter in self.multis.items():
            assert key[0] in self.meshes,key
            meta['mm'].append([*key,len(scatter)]);ar=np.array(scatter,dtype='<f4')
            if compressed:
                precision=np.array([512,512,512,256]*3+[127]*4,dtype='<f4');ar=np.rint(ar*precision)/precision
            packed(ar,0)
        for key,ar in self.extra_arrays.items():
            meta['arrays'][key]=list(np.shape(ar));packed(np.array(ar,dtype='<f4'),0)
        header=json.dumps(meta,ensure_ascii=False,separators=(',',':')).encode();
        with open(art/(file+'.ride'),'wb')as f:
            data=b'FTR2'+struct.pack('<I',len(header))+header+blocks
            if compressed:
                import zstandard as zst
                data=b'FTZ3'+struct.pack('<I',len(data))+zst.ZstdCompressor(level=10).compress(data)
            f.write(data)
        print(file,'MB',round(len(blocks)/1e6,1),'meshes',len(self.meshes),'faces',total_faces,'batches',len(self.multis),'instances',sum(map(len,self.multis.values())),flush=True)
