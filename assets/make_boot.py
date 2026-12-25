# Boot and shutdown artwork: the K drawing itself frame by frame, each letter of the name, and the labels.
import cairosvg, os, glob
from PIL import Image, ImageDraw, ImageFont
T='rootfs/usr/share/plymouth/themes/keraos/'; F='rootfs/usr/share/fonts/truetype/keraos/GoogleSansFlex.ttf'
for f in glob.glob(T+'*.png'): os.remove(f)
KW,KH,N=164,170,32
S=[('M62 202V54','#FFF4E8',0,.46,148),('M140 154L190 202','#F26B1D',.66,1,69.4),('M128 129C167 127 192 101 194 56','#FFA02E',.36,.76,110.0)] # path, colour, start, end, length; drawn in the logo's own order
ease=lambda t:t*t*(3-2*t)
for i in range(N):
    t=(i+1)/N; p=''
    for d,c,a,b,ln in S:
        u=ease(min(1,max(0,(t-a)/(b-a))))
        if u>0: p+=f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{52*min(1,.45+u*1.6):.1f}" stroke-linecap="round" stroke-dasharray="{max(.1,u*ln):.1f} 900"/>'
    cairosvg.svg2png(bytestring=f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="20 20 212 220">{p}</svg>'.encode(),write_to=f'{T}k{i}.png',output_width=KW,output_height=KH)
def font(size,w):
    f=ImageFont.truetype(F,size); f.set_variation_by_axes([w if a['name'] in (b'Weight','Weight') else a['default'] for a in f.get_variation_axes()]); return f
f=font(116,700); H=150; x=0; pos=[]
for i,c in enumerate('KeraOS'):
    w=int(f.getlength(c))+8; im=Image.new('RGBA',(w,H),(255,244,232,0)); ImageDraw.Draw(im).text((4,10),c,font=f,fill=(255,244,232,255)); im.save(f'{T}l{i}.png'); pos.append(round(x)-4)
    x+=f.getlength('KeraOS'[i:i+2])-f.getlength('KeraOS'[i+1:i+2])-3.5 if i<5 else f.getlength(c)
print('letters',pos,'width',round(x))
g=font(27,500)
def label(n,t,col=(255,176,102)):
    im=Image.new('RGBA',(int(g.getlength(t))+8,40),col+(0,)); ImageDraw.Draw(im).text((4,3),t,font=g,fill=col+(255,)); im.save(T+n+'.png')
for n,t in (('label-alpha','Alpha'),('label-beta','Beta'),('label-rc','Release Candidate'),('off','Shutting down'),('restart','Restarting')): label(n,t)
def pill(n,col,a):
    im=Image.new('RGBA',(1040,24),col+(0,)); ImageDraw.Draw(im).rounded_rectangle((0,0,1039,23),12,fill=col+(round(a*255),)); im.resize((260,6),Image.LANCZOS).save(T+n+'.png')
pill('track',(255,255,255),.16); pill('fill',(255,157,87),1)
s=open('assets/keraos.script.in').read().replace('@POS@',''.join(f'lx[{i}] = {p}; ' for i,p in enumerate(pos))).replace('@WIDTH@',str(round(x)))
open(T+'keraos.script','w').write(s)
