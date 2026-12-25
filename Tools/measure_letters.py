from PIL import Image, ImageDraw, ImageFont
import numpy as np
S=40; W=S; H=int(S*1.75)
f=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf',int(round(S/0.602)))
cap=f.getbbox('H'); 
out={}
for c in range(33,127):
    im=Image.new('L',(W*3,H*3)); d=ImageDraw.Draw(im)
    bb=f.getbbox('H'); mid=(bb[1]+bb[3])/2
    d.text((W+ (W-f.getlength(chr(c)))/2, H+H/2-mid),chr(c),font=f,fill=255)
    a=np.asarray(im)[H:2*H,W:2*W]/255
    out[c]=[a[int(r*H/3):int((r+1)*H/3), int(k*W/2):int((k+1)*W/2)].mean() for r in range(3) for k in range(2)]
v=np.array([out[c] for c in out]); m=v.max(); 
for c in sorted(out,key=lambda c:sum(out[c])): print(chr(c),round(sum(out[c])/6,3),end='  ')
print(); print(v.max(0))
print(','.join(str(int(round(x*255))) for c in out for x in out[c]))
