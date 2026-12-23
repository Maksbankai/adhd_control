# Renders the Steady 3 app icon (pearl on honey with a dashed orbit). Run from the repo root: python3 Scripts/make-app-icon.py
import math
from PIL import Image, ImageDraw, ImageFilter
import numpy as np
S=2048
y,x=np.mgrid[0:S,0:S].astype(np.float32)
def hexc(h): return np.array([int(h[i:i+2],16) for i in (0,2,4)],np.float32)
# background diagonal honey gradient
t=np.clip((x*0.35+y*0.65)/S,0,1)[...,None]
bg=hexc('FFF1C9')*(1-t)+hexc('FFC46B')*t
img=Image.fromarray(bg.astype(np.uint8))
# glow under pearl
cx,cy,R=S/2,S/2+20,520
glow=Image.new('L',(S,S),0); ImageDraw.Draw(glow).ellipse([cx-R*1.05,cy-R*1.05+90,cx+R*1.05,cy+R*1.05+90],fill=150)
glow=glow.filter(ImageFilter.GaussianBlur(90))
img=Image.composite(Image.new('RGB',(S,S),(214,140,30)),img,glow.point(lambda v:v*0.55))
# dashed orbit
d=ImageDraw.Draw(img,'RGBA'); OR=820
for k in range(60):
    a0=k*6; d.arc([cx-OR,cy-OR,cx+OR,cy+OR],a0,a0+3.2,fill=(43,36,22,46),width=10)
# satellite dot
sa=math.radians(-40); sx,sy=cx+OR*math.cos(sa),cy+OR*math.sin(sa)
d.ellipse([sx-62,sy-62,sx+62,sy+62],fill=(255,253,246,255))
# pearl
dx=(x-cx)/R; dy=(y-cy)/R; r=np.sqrt(dx*dx+dy*dy)
hx=(x-(cx-0.34*R))/R; hy=(y-(cy-0.42*R))/R; hr=np.sqrt(hx*hx+hy*hy)
u=np.clip(hr/1.45,0,1)[...,None]
p1,p2,p3=hexc('FFFDF6'),hexc('F6E7C8'),hexc('D9B97F')
col=np.where(u<0.5,p1*(1-u/0.5)+p2*(u/0.5),p2*(1-(u-0.5)/0.5)+p3*((u-0.5)/0.5))
spec=np.clip(1-hr/0.42,0,1)[...,None]**1.6
col=col*(1-spec)+255*spec
rim=np.clip((r-0.8)/0.2,0,1)[...,None]
col=col*(1-0.12*rim)
pearl=Image.fromarray(np.clip(col,0,255).astype(np.uint8))
mask=Image.fromarray((np.clip((1-r)*R/2,0,1)*255).astype(np.uint8))
img.paste(pearl,(0,0),mask)
img.resize((1024,1024),Image.LANCZOS).save('Steady/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png')
