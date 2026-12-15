# Regenerates all Slip icons from the logo image. Usage: python3 icons/make_icons.py <logo.jpg>
import sys,os,numpy as np
from PIL import Image,ImageDraw
src=sys.argv[1]
im=Image.open(src).convert('RGB');a=np.asarray(im).astype(float)
blue=(a[...,2]-a[...,0])>40
ys,xs=np.where(blue);y0,y1,x0,x1=ys.min()-30,ys.max()+30,xs.min()-30,xs.max()+30
c=a[y0:y1,x0:x1]
bg=np.median(np.concatenate([c[:12,:12].reshape(-1,3),c[-12:,-12:].reshape(-1,3),c[:12,-12:].reshape(-1,3),c[-12:,:12].reshape(-1,3)]),axis=0)
al=np.clip(((bg-c)/bg).max(axis=2),0,1)
al=np.clip((al-0.07)/0.93,0,1)
col=np.where(al[...,None]>0.02,(c-bg*(1-al[...,None]))/np.maximum(al[...,None],0.02),0)
col=np.clip(col,0,255)
rgba=np.dstack([col,al*255]).astype(np.uint8);L=Image.fromarray(rgba,'RGBA')
L=L.crop(L.getchannel('A').point(lambda v:255 if v>12 else 0).getbbox())
BG=tuple(int(round(v)) for v in bg);HEX='#%02X%02X%02X'%BG
print('logo',L.size,'bg',HEX)
def fit(img,box):
    r=box/max(img.size);return img.resize((max(1,round(img.width*r)),max(1,round(img.height*r))),Image.LANCZOS)
def place(canvas,img,frac):
    s=canvas.width;g=fit(img,round(s*frac));canvas.alpha_composite(g,((s-g.width)//2,(s-g.height)//2))
def aa_mask(size,kind,rad=.22):
    k=4;m=Image.new('L',(size*k,size*k),0);d=ImageDraw.Draw(m)
    if kind=='circle':d.ellipse([0,0,size*k-1,size*k-1],fill=255)
    else:d.rounded_rectangle([0,0,size*k-1,size*k-1],radius=int(size*k*rad),fill=255)
    return m.resize((size,size),Image.LANCZOS)
def tile(size,kind,frac):
    t=Image.new('RGBA',(size,size),BG+(255,));place(t,L,frac)
    t.putalpha(aa_mask(size,kind));return t
R='icons/res';dens={'mdpi':(48,108),'hdpi':(72,162),'xhdpi':(96,216),'xxhdpi':(144,324),'xxxhdpi':(192,432)}
mono=Image.new('RGBA',L.size,(0,0,0,0));mono.putalpha(L.getchannel('A').point(lambda v:min(255,int(v*1.5))))
for d,(leg,ad) in dens.items():
    p=f'{R}/mipmap-{d}';os.makedirs(p,exist_ok=True)
    tile(leg,'square',.62).save(p+'/ic_launcher.png');tile(leg,'circle',.56).save(p+'/ic_launcher_round.png')
    f=Image.new('RGBA',(ad,ad),(0,0,0,0));place(f,L,.54);f.save(p+'/ic_launcher_foreground.png')
    m=Image.new('RGBA',(ad,ad),(0,0,0,0));place(m,mono,.54);m.save(p+'/ic_launcher_monochrome.png')
os.makedirs(R+'/mipmap-anydpi-v26',exist_ok=True);os.makedirs(R+'/values',exist_ok=True)
xml='<?xml version="1.0" encoding="utf-8"?>\n<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n  <background android:drawable="@color/ic_launcher_background"/>\n  <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n  <monochrome android:drawable="@mipmap/ic_launcher_monochrome"/>\n</adaptive-icon>\n'
for n in('ic_launcher','ic_launcher_round'):open(f'{R}/mipmap-anydpi-v26/{n}.xml','w').write(xml)
open(R+'/values/ic_launcher_background.xml','w').write(f'<?xml version="1.0" encoding="utf-8"?>\n<resources>\n  <color name="ic_launcher_background">{HEX}</color>\n</resources>\n')
big=Image.new('RGBA',(1024,1024),BG+(255,));place(big,L,.62);big.convert('RGB').save('icons/Slip-icon-1024.png')
os.makedirs('www',exist_ok=True);fit(L,512).save('www/logo.png')
Image.new('RGB',(64,64),(16,18,20)).save('icons/splash.png')
# preview sheet: full square, circle, squircle, themed mono
pv=Image.new('RGB',(1500,420),(40,40,44))
fg=Image.new('RGBA',(432,432),(0,0,0,0));place(fg,L,.54)
def adaptive(mask):
    t=Image.new('RGBA',(432,432),BG+(255,));t.alpha_composite(fg);t.putalpha(aa_mask(432,mask));return t
for i,t in enumerate([big.resize((380,380),Image.LANCZOS).convert('RGBA'),adaptive('circle').resize((380,380),Image.LANCZOS),adaptive('sq').resize((380,380),Image.LANCZOS)]):pv.paste(t,(20+i*390,20),t)
mm=Image.new('RGBA',(432,432),(60,80,120,255));mc=Image.new('RGBA',(432,432),(210,225,255,255));mf=Image.new('RGBA',(432,432),(0,0,0,0));place(mf,mono,.54);mc.putalpha(mf.getchannel('A'));mm.alpha_composite(mc);mm.putalpha(aa_mask(432,'circle'))
pv.paste(mm.resize((380,380),Image.LANCZOS),(1190,20),mm.resize((380,380),Image.LANCZOS))
pv.save('/tmp/preview.png')
