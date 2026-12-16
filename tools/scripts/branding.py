from textures import *
from scipy.ndimage import gaussian_filter, distance_transform_edt
from scipy.interpolate import CubicSpline

def logo():
    # Custom slanted Chinese wordmark with cut-through timing stripes.
    k=2
    bold=ImageFont.truetype('/System/Library/Fonts/Hiragino Sans GB.ttc',395*k,index=2);im=Image.new('L',(1180*k,686*k));d=ImageDraw.Draw(im)
    for j,char in enumerate('坠速'):d.text(((172+376*j)*k,0),char,font=bold,fill='white',stroke_width=7*k,stroke_fill='white')
    mask=im.crop(im.getbbox()).resize((1620,624),Image.Resampling.LANCZOS)
    mask=mask.transform((1920,624),Image.Transform.AFFINE,(1,.223,-201,0,1,0),Image.Resampling.BICUBIC)
    # Split the central diagonals across both glyphs and introduce racing strakes.
    d=ImageDraw.Draw(mask)
    for y,width in [(146,8),(481,13)]:
        d.polygon([(0,y+52),(1920,y-32),(1920,y+width-31),(0,y+width+52)],fill=0)
    for x0,x1,y,h in [(35,380,530,13),(20,290,569,8),(114,370,485,8),(35,239,606,5),(172,578,72,11),(25,260,168,6),(1657,1883,492,7),(1597,1815,538,8),(1287,1898,602,11)]:
        d.polygon([(x0,y+h-3),(x1,y-7),(x1-9,y+h+1),(x0-4,y+h)],fill=255)
    a=arr(mask);u=frac(1024,7,7,.71);n=arr(pic((u+1.5)*62).resize(mask.size,Image.Resampling.BICUBIC))
    holes=gaussian_filter(rng.standard_normal(a.shape),(1,4))
    a*=np.where((holes<-.40)&(n<121),.05,1.);a*=np.where(holes>.37,.3,1.);a*=.95+.05*n/255
    mask=pic(a);im=Image.new('RGBA',mask.size,PAPER);im.putalpha(mask)
    ar=np.asarray(im).copy();xx=np.indices(a.shape)[1];yy=np.indices(a.shape)[0];ar[:,:,:3][xx+.223*yy>998]=[221,252,57]
    im=Image.fromarray(ar);im.resize((1120,364),Image.Resampling.LANCZOS).save(ui/'title.png');
    im=Image.new('RGBA',(1300,198));d=ImageDraw.Draw(im);symbol(d,20,18,197,LIME);text(d,(249,82),'FALLTRACE',211,PAPER,'lm');im.crop(im.getbbox()).save(ui/'title_en.png')

def backdrop():
    # Tiny dither in the scrims keeps the dark gradients from banding on wide-gamut displays.
    size=(1024,576);y,x=np.mgrid[0:size[1],0:size[0]];u=x/size[0];v=y/size[1];inv=lambda a,b:np.clip((u-a)/(b-a),0,1);smooth=lambda f:f*f*(3-2*f)
    def scrim(name,a,rgb):
        im=Image.new('RGBA',size,rgb);dither=rng.standard_normal(a.shape)*1.16;im.putalpha(pic(a*255.+dither));im.save(ui/(name+'.png'))
    scrim('shade',np.maximum(.955*(1-smooth(inv(.055-.07*v,.68-.14*v))),np.maximum(.83*smooth(np.clip((v-.635)/.365,0,1)),.43*(1-smooth(np.clip(v/.28,0,1))))),'#081415')
    scrim('edges',np.maximum(.66*smooth(np.clip((v-.757)/.243,0,1))*(.14+.86*smooth(np.clip(abs(u-.5)*4,0,1))),.645*(1.-smooth(np.clip(v/.243,0,1)))),'#080f10')
    scrim('page',.76+.23*(1.-smooth(inv(.05,.85))),'#091516')
    im=Image.new('RGBA',(1820,2000));d=ImageDraw.Draw(im)
    # Distorted field contours, generated as iso-lines over a smooth height map.
    y,x=np.mgrid[0:2000,0:1820];h=(np.sin(x*.006+y*.001)+np.sin(y*.004-x*.0018)*.8+np.sin(x*.016+y*.012)*.084+.02*np.sin(y*.055-x*.003)+.26*np.cos(y*.008+x*.002)+.23*np.sin(x*.007+y*.007)+y*.0036)
    arr1=np.maximum(0,1-(np.abs((h*8)%1-.5)*22));arr1*=np.minimum(1,np.hypot(*np.gradient(h))*130);arr1*=.8*(1-smooth(np.clip(x/1600.,0,1)))*(.22+.78*(np.cos(y*.0037)+1)*.5)
    arr1*=1.2-.66*smooth(np.clip((x-200)/580,0,1))
    tex=Image.new('RGBA',im.size,'#739794');tex.putalpha(pic(np.maximum(0,arr1)*66.));tex.resize((910,1000),Image.Resampling.LANCZOS).save(ui/'topo.png');
    a=Image.new('RGBA',(512,512),'#020a0b');y,x=np.mgrid[0:512,0:512];k=((x-255.)/255.)**2+((y-255.)/243.)**2;a.putalpha(pic(255*np.clip(1-k,0.,1.)**3.1));a.save(ui/'shadow.png')
    # Corner-cut graphic for a circular tire projection blob in the bike inspection screen
    im=Image.new('RGBA',(92,108));d=ImageDraw.Draw(im);d.polygon([(0,12),(49,12),(89,54),(49,96),(0,96),(41,54)],fill=LIME);im.save(ui/'bracket.png')

def preview():
    im=Image.new('RGBA',(915,440),BLACK);title=Image.open(ui/'title.png');title.thumbnail((830,300));im.alpha_composite(title,(33,38));en=Image.open(ui/'title_en.png');en.thumbnail((439,119));im.alpha_composite(en,(223,351));im.convert('RGB').save(test/'title.jpg',quality=94)
logo();backdrop();preview()
