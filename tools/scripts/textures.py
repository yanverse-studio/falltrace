"""Bake the art direction, tileable ground channels and the hand-lettered course identity."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageEnhance, ImageFilter, ImageOps
from scipy.ndimage import gaussian_filter,zoom,distance_transform_edt
import random, math, numpy as np, sys,json
base=Path(__file__).resolve().parents[1];art=base.parent/'game'/'art'; ui=base.parent/'game'/'ui';src=base/'assets'; test=base/'test';test.mkdir(parents=True,exist_ok=True)
LIME='#ddfc39'; PAPER='#f6f6ec'; BLACK='#0d191b'; ORANGE='#ff5224'; TEAL='#123139'
PI=math.pi
rng=np.random.default_rng(79)
def noise(n,m):
    return zoom(rng.standard_normal((m,m),dtype=np.float32),n/m,mode='grid-wrap',grid_mode=True)
def frac(n,start=2,octaves=7,decay=.62):
    a=sum(noise(n,start*2**i)*decay**i for i in range(octaves));return (a-a.mean())/a.std()
def arr(img):return np.asarray(img).astype('float32')
def pic(a):return Image.fromarray(np.clip(a,0,255).astype('uint8'))
def tile(name,scale):
    files=[]
    for chan in ('diff','nor_gl','arm'):
        f=sorted(src.glob(name+'_'+chan+'_*k.jpg'))[-1];im=Image.open(f).convert('RGB').resize((scale,scale),Image.Resampling.LANCZOS); files.append(arr(im))
    rgb,nrm,arm=files; rgb*=.57+.43*arm[:,:,:1]/255
    return rgb,np.dstack((nrm[:,:,:2],arm[:,:,1]))
def maps():
    for name,fn,n,tint in [('pine_bark','bark',1024,(.74,.79,.8)),('mossy_rock','stone',1024,(.85,.89,.91)),('weathered_brown_planks','wood',1024,(1.28,1.25,1.21)),('rocky_trail','grit',1024,(1,.97,.92)),('forest_ground_04','loam',1536,(1.04,1.05,.97)),('rocky_trail_02','road',2048,(1.08,1.08,1.09))]:
        c,tex=tile(name,n);c*=np.array(tint)
        if fn=='loam':
            d,s=tile('leaf_scattered_gravel',n);mix=np.clip(.32+frac(n,4)*.26,.0,.88)[:,:,None]; c=c*(1-mix)+d*mix;tex=tex*(1-mix)+s*mix
            moss=np.clip(frac(n,6)*.28+.22,0,1)[:,:,None]; c=c*(1-moss)+c.mean(axis=2)[:,:,None]*moss*np.array([.72,.87,.43]);
        if fn=='stone':
            d,s=tile('rock_face_03',n);mix=np.clip(.38+frac(n,3)*.25,.0,.9)[:,:,None]; c=c*(1-mix)+d.mean(axis=2)[:,:,None]*np.array([.82,.83,.78])*mix;tex=tex*(1-mix)+s*mix
        pic(c).save(art/f'{fn}.jpg',quality=94,subsampling=0); pic(tex).save(art/f'{fn}_data.jpg',quality=94,subsampling=0)
        print(fn,c.mean((0,1)),flush=True)
    # Signed low & high frequency soil variation, puddles and rubber tracks.
    n=1024
    m=np.stack([frac(n,4,8,.58),frac(n,9,7,.77),frac(n,5,7,.46)],axis=2)
    pic(m*43+128).save(art/'noise.png')
    im=Image.new('L',(512,1024),15);d=ImageDraw.Draw(im)
    for j in range(-1,9):
        y=j*128
        for sg in [-1,1]:
            x=256+sg*35
            def poly(seq):d.polygon([(x+sg*i,y+k)for i,k in seq],200)
            poly([(-26,8), (23,3), (18,30), (-22,46)]);poly([(-36,71),(4,60),(20,74),(9,100),(-27,112)])
            poly([(46,52),(35,36),(56,4),(77,8),(79,46)])
            poly([(39,94),(63,62),(81,66),(79,101),(49,119)])
    im=im.filter(ImageFilter.GaussianBlur(3));im.save(art/'treads.png')
    # Panorama trim and atmospheric perspective. Only the mountain-side horizon is used.
    im=Image.open(src/'alps_field.jpg').resize((6144,3072),Image.Resampling.LANCZOS)
    im=im.crop((0,192,6144,1728));im.save(art/'summit.jpg',quality=94)

def inkfont(size,bold=False):return ImageFont.truetype(str(src/('BarlowCondensed-Bold.ttf' if bold else 'BarlowCondensed-BlackItalic.ttf')),size)
def text(d,p,text,size,color,anchor='mm',bold=False):d.text(p,text,fill=color,font=inkfont(size,bold),anchor=anchor)
def symbol(draw,x,y,size,c):
    for shape in [[(0,.05),(.29,.05),(.6,.62),(.485,.835)],[(.38,.05),(1.07,.05),(.81,.53),(.556,.53),(.67,.313),(.52,.313)]]:
        draw.polygon([(x+size*i,y+size*j)for i,j in shape],fill=c)
def strip(d,x,y,w,h,c,angle=1):
    sh=int(.28*h)*angle; d.polygon([(x+sh,y),(x+w+sh,y),(x+w,y+h),(x,y+h)],c)
def icon():
    n=1024;im=Image.new('RGBA',(n,n));d=ImageDraw.Draw(im);d.rounded_rectangle((49,49,n-49,n-49),196,fill=BLACK,outline='#263c39',width=5)
    # Cliff contours on the app badge.
    for j in range(14):
        for p,q in [(-1,-1),(1,1)]:
            d.arc((512+545*p-126-19*j,512+545*q-126-19*j,512+545*p+126+19*j,512+545*q+126+19*j),start=(12 if p<0 else 192),end=78 if p<0 else 258,fill='#203031',width=4)
    a=np.asarray(im).copy();a[:,:,3]=np.minimum(a[:,:,3],np.asarray(Image.new('L',(n,n),255)))
    # clip contour lines to the rounded badge
    mask=Image.new('L',(n,n));ImageDraw.Draw(mask).rounded_rectangle((49,49,n-49,n-49),196,255);im.putalpha(mask);d=ImageDraw.Draw(im);symbol(d,153,263,670,LIME);im.save(ui/'icon.png')
    im=Image.new('RGBA',(940,210));d=ImageDraw.Draw(im);symbol(d,66,36,166,LIME);text(d,(265,98),'FALLTRACE',174,PAPER,'lm');im.thumbnail((620,200),Image.Resampling.LANCZOS);im.save(ui/'boot.png')
    im=Image.new('RGBA',(640,560));symbol(ImageDraw.Draw(im),0,-28,595,'white');im.thumbnail((384,384),Image.Resampling.LANCZOS);im.save(ui/'mark.png')

def signage():
    atlas=Image.new('RGB',(2048,2048),BLACK);zones={}
    def place(tag,im,x,y):
        atlas.paste(im,(x,y));w,h=im.size;zones[tag]=[x+3,y+3,x+w-3,y+h-3]
    for j in range(3):
        bg=[BLACK,LIME,BLACK][j];fg=[PAPER,BLACK,LIME][j];accent=[LIME,BLACK,LIME][j];im=Image.new('RGB',(1536,192),bg);d=ImageDraw.Draw(im)
        for i in range(9):
            x=1536-i*29-10;strip(d,x,0,12,192,accent)
        symbol(d,48,23,164,accent);text(d,(242,83),'FALLTRACE',166,fg,'lm');strip(d,958,36,3,120,accent);text(d,(1128,91),['START','FINISH','SPLIT'][j],105,accent)
        if j==2:
            d.rectangle((0,166,1535,191),LIME)
        else:
            for i in range(128):d.rectangle((i*12,169+11*(i%2),i*12+11,179+11*(i%2)),fg)
        place(['start','finish','split'][j],im,0,j*192)
    for j in range(6):
        fg=[BLACK,LIME,PAPER,BLACK,PAPER,BLACK][j];bg=[LIME,BLACK,ORANGE,ORANGE,BLACK,PAPER][j]
        im=Image.new('RGB',(1024,160),bg);d=ImageDraw.Draw(im);symbol(d,19,21,150,fg)
        text(d,(204,69),['FALLTRACE','FALLTRACE','DROP   LINE','FALLTRACE','NORTH  /  01','FALLTRACE'][j],148,fg,'lm');
        for i in range(3):strip(d,858+i*47,-15,15,198,fg)
        place('brand'+str(j),im,0,576+j*160)
    for j in range(6):
        bg=[LIME,BLACK,ORANGE,BLACK,LIME,ORANGE][j];fg=[BLACK,LIME,BLACK,PAPER,BLACK,PAPER][j]
        im=Image.new('RGB',(256,256),bg);d=ImageDraw.Draw(im)
        if j<3:d.polygon([(40,21),(133,21),(223,128),(133,235),(40,235),(129,128)],fg)
        elif j==3:symbol(d,18,42,208,fg)
        elif j==4:
            for t in [0,94]:d.polygon([(28,95+t),(128,20+t),(228,95+t),(228,145+t),(128,75+t),(28,145+t)],fg)
        else:
            d.polygon([(127,23),(232,212),(24,212)],fg);text(d,(125,130),'!',133,ORANGE,bold=True)
        place('arrow'+str(j),im,1536+(j%2)*256,(j//2)*256)
    for j in range(4):
        fg=[LIME,BLACK,PAPER,PAPER][j];bg=[BLACK,LIME,ORANGE,TEAL][j];im=Image.new('RGB',(1024,240),bg);d=ImageDraw.Draw(im)
        for i in range(8):strip(d,i*24-86,0,12,240,fg)
        symbol(d,196,32,203,fg);text(d,(425,102),['FALLTRACE','FALLTRACE','DROP  IN','MIST  /  01'][j],148,fg,'lm');text(d,(447,181),'M O U N T A I N     S E R I E S',32,fg,'lm',True)
        place('flag'+str(j),im.transpose(Image.Transpose.ROTATE_90),1060+j*244,800)
    for j in range(4):
        im=Image.new('RGB',(256,320),BLACK);d=ImageDraw.Draw(im);d.rectangle((0,0,255,49),LIME);text(d,(128,22),'SECTOR',40,BLACK,bold=True);text(d,(120,138),'0'+str(j+2),186,PAPER);symbol(d,96,251,62,LIME);place('cp'+str(j),im,j*256,1542)
    for k in range(2):
        im=Image.new('RGB',(512,160),[LIME,ORANGE][k]);d=ImageDraw.Draw(im)
        for i in range(-1,6):d.polygon([(i*100,0),(i*100+50,0),(i*100-30,160),(i*100-80,160)],BLACK)
        place('stripe'+str(k),im,k*512,1884)
    im=Image.new('RGB',(512,192),BLACK);d=ImageDraw.Draw(im);text(d,(246,68),'DROP  LINE',108,LIME);text(d,(252,157),'50+  KM/H',50,PAPER,bold=True);place('fast',im,1052,1845)
    im=Image.new('RGB',(480,192),PAPER);d=ImageDraw.Draw(im);text(d,(238,63),'FALLTRACE',100,BLACK);text(d,(229,155),'D H    /    S E R I E S',42,BLACK,bold=True);place('logo',im,1568,1845)
    atlas.save(art/'circuit.png');(src/'signs.json').write_text(json.dumps(zones))

def leaves():
    rnd=random.Random(224);un=rnd.uniform
    def loaded(name,k):
        im=Image.open(src/f'{name}_diff_{k}k.jpg').convert('RGBA');im.putalpha(Image.open(src/f'{name}_alpha_{k}k.jpg').convert('L'));return im
    def cut(im,box):return im.crop(tuple(int(x*im.width/512)for x in box))
    def put(im,tex,x,y,w,h,deg,gain=1):
        a=tex.resize((round(w),round(h)),Image.Resampling.LANCZOS);a=ImageEnhance.Brightness(a).enhance(gain);a=a.rotate(deg,Image.Resampling.BICUBIC,expand=True);im.alpha_composite(a,(round(x-a.width/2),round(y-a.height/2)))
    twig=loaded('fir_tree_01_twig',2);sprigs=[cut(twig,b) for b in [(92,22,221,163),(154,211,325,397),(332,15,486,192),(329,231,442,416)]]
    # Composite a full frond from 25 separate photographic sprigs. Lobed borders keep the canopy airy.
    def branch():
        p=Image.new('RGBA',(1024,1024));d=ImageDraw.Draw(p);d.polygon([(502,1024),(509,147),(524,1000)],fill=(84,62,37,255));
        for j in range(12):
            t=j/11
            for side in [-1,1]:
                x=511+un(-19,19);y=256+t*685+un(-16,16);angle=un(23,45)+15*t;length=(228+170*t)*un(.8,1.24);w=length*un(.62,.9);x+=side*math.sin(math.radians(angle))*length*.37;y-=math.cos(math.radians(angle))*length*.37
                put(p,rnd.choice(sprigs),x,y,w,length,-side*angle,un(.65,1.15)*(1.15-.32*t))
        put(p,sprigs[2],516,190,195,312,1,1.18)
        return p
    branches=[branch()for _ in range(3)];atlas=Image.new('RGBA',(2048,2048));atlas.alpha_composite(branches[0]);atlas.alpha_composite(branches[1],(1024,0))
    for b in range(2):
        t=Image.new('RGBA',(1024,2048));d=ImageDraw.Draw(t);d.polygon([(496,2048),(508,49),(519,470),(532,2048)],(67,51,39,255));
        for i in range(90):
            f=1-i/90;y=65+f*(1510 if b==0 else 1750);x=512+math.sin(f*26)*5;side=rnd.choice((-1,1));span=(f**.64*.95+.04)*un(96,465);a=un(68,119);z=math.radians(a)
            put(t,rnd.choice(branches),x+side*span*.44*math.sin(z),y-.45*span*math.cos(z),span*un(.67,.96),span*1.14,-side*a,un(.6,1.2))
        for i in range(5):put(t,rnd.choice(branches),512,65+i*55,104,117,un(-40,40),1.13)
        atlas.alpha_composite(t.resize((496,1008),Image.Resampling.LANCZOS),(8+b*512,1032))
    fern=loaded('fern_02',1);grass=loaded('grass_medium_01',1)
    for i,box in enumerate([(41,52,121,497),(153,10,236,395),(360,49,430,461)]):
        leaf=cut(fern,box).resize((161,837),Image.Resampling.LANCZOS);atlas.alpha_composite(leaf,(1027+170*i,1034))
    for i,box in enumerate([(99,383,253,456),(300,386,406,447)]):
        tile=cut(grass,box).resize((464,224),Image.Resampling.LANCZOS);atlas.alpha_composite(tile,(1566,1033+i*238))
    # Meadow blades, drying stalks, fireweed and summer seed heads.
    for j in range(2):
        im=Image.new('RGBA',(492,244));d=ImageDraw.Draw(im)
        for i in range(48 if j==0 else 84):
            x=un(102,395);dx=(x-248)*.34+un(-70,70);h=un(50,230)*(1-abs(dx)/620);c=rnd.choice(['#777f29','#8e993d','#a89960','#69702a','#9fb147']);pts=[(x+dx*(t**1.7),242-h*t)for t in np.linspace(0,1,7)];d.line(pts,c,width=rnd.randint(2,4))
            if (i%4)==0:
                u,v=pts[-1]
                for b in range(6):
                    x1=u+dx/30*b;y1=v-3*b;r=un(2,6);d.ellipse((x1-r,y1-r,x1+r,y1+r),fill=(rnd.choice(['#ead7a9','#f6dc95','#ceb477'])if j==0 else rnd.choice(['#ffa936','#fbde6a','#fd9935'])))
        atlas.alpha_composite(im,(1552,1512+j*256))
    # RGB dilation keeps the edge of alpha-tested cards free of black outlines at distance.
    original=arr(atlas).astype('uint8');ys,xs=distance_transform_edt(original[:,:,3]<40,return_distances=False,return_indices=True);original[:,:,:3]=original[ys,xs,:3];original[:,:,3]=np.clip(original[:,:,3].astype('float32')*1.45,0,255);atlas=Image.fromarray(original);atlas.save(art/'needles.png');
    im=Image.new('RGB',atlas.size,'#969fa2');im.paste(atlas,mask=atlas.getchannel('A'));im.resize((960,960)).save(test/'atlas.jpg',quality=92)
if __name__=='__main__':
    for func in [icon,signage,leaves,maps]:
        if len(sys.argv)<2 or func.__name__ in sys.argv[1:]:func()
