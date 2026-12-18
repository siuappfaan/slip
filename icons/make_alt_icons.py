# Builds the alternate launcher icons (bold, gold, goldbold) and the picker previews from www/logo.png.
# Usage: python3 icons/make_alt_icons.py
import os,colorsys,numpy as np
from PIL import Image,ImageDraw
L0=Image.open('www/logo.png').convert('RGBA')
BG=(0xF7,0xF6,0xF1)
def bold(im,r):
    out=Image.new('RGBA',im.size,(0,0,0,0));pts=[(0,0)]
    for k in range(16):
        a=k/16*6.2832;pts.append((round(r*np.cos(a)),round(r*np.sin(a))))
        pts.append((round(r*.5*np.cos(a+.2)),round(r*.5*np.sin(a+.2))))
    for dx,dy in pts:
        t=Image.new('RGBA',im.size,(0,0,0,0));t.paste(im,(dx,dy));out=Image.alpha_composite(out,t)
    return out
def gold(im):
    a=np.asarray(im).astype(float)/255;rgb=a[...,:3];out=np.empty_like(rgb)
    for y in range(a.shape[0]):
        for x in range(a.shape[1]):
            r,g,b=rgb[y,x];h,s,v=colorsys.rgb_to_hsv(r,g,b)
            h=0.115+(h-0.58)*0.30
            out[y,x]=colorsys.hsv_to_rgb(h%1,min(1,s*1.05),v*.97)
    return Image.fromarray((np.dstack([out,a[...,3]])*255).astype(np.uint8),'RGBA')
G=gold(L0.resize((512,512)))
V={'default':L0,'bold':bold(L0,5),'gold':G,'goldbold':bold(G,5)}
def fit(img,box):
    r=box/max(img.size);return img.resize((max(1,round(img.width*r)),max(1,round(img.height*r))),Image.LANCZOS)
def place(c,img,frac):
    s=c.width;g=fit(img,round(s*frac));c.alpha_composite(g,((s-g.width)//2,(s-g.height)//2))
def mask(size,kind,rad=.22):
    k=4;m=Image.new('L',(size*k,size*k),0);d=ImageDraw.Draw(m)
    if kind=='circle':d.ellipse([0,0,size*k-1,size*k-1],fill=255)
    else:d.rounded_rectangle([0,0,size*k-1,size*k-1],radius=int(size*k*rad),fill=255)
    return m.resize((size,size),Image.LANCZOS)
def tile(L,size,kind,frac):
    t=Image.new('RGBA',(size,size),BG+(255,));place(t,L,frac);t.putalpha(mask(size,kind));return t
R='icons/res';dens={'mdpi':(48,108),'hdpi':(72,162),'xhdpi':(96,216),'xxhdpi':(144,324),'xxxhdpi':(192,432)}
for name,L in V.items():
    if name=='default':continue
    mono=Image.new('RGBA',L.size,(0,0,0,0));mono.putalpha(L.getchannel('A').point(lambda v:min(255,int(v*1.5))))
    for d,(leg,ad) in dens.items():
        p=f'{R}/mipmap-{d}';os.makedirs(p,exist_ok=True)
        tile(L,leg,'square',.46).save(f'{p}/ic_launcher_{name}.png');tile(L,leg,'circle',.44).save(f'{p}/ic_launcher_{name}_round.png')
        f=Image.new('RGBA',(ad,ad),(0,0,0,0));place(f,L,.39);f.save(f'{p}/ic_launcher_{name}_foreground.png')
        m=Image.new('RGBA',(ad,ad),(0,0,0,0));place(m,mono,.39);m.save(f'{p}/ic_launcher_{name}_monochrome.png')
    xml=f'<?xml version="1.0" encoding="utf-8"?>\n<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n  <background android:drawable="@color/ic_launcher_background"/>\n  <foreground android:drawable="@mipmap/ic_launcher_{name}_foreground"/>\n  <monochrome android:drawable="@mipmap/ic_launcher_{name}_monochrome"/>\n</adaptive-icon>\n'
    for suf in('','_round'):open(f'{R}/mipmap-anydpi-v26/ic_launcher_{name}{suf}.xml','w').write(xml)
for name,L in V.items():
    pv=Image.new('RGBA',(192,192),BG+(255,));place(pv,L,.62);pv.putalpha(mask(192,'sq',.24));pv.save(f'www/ic-{name}.png')
print('ok')
