# Generates KeraOS wallpapers, version art, logos and icons into rootfs/.
import cv2, numpy as np, cairosvg, os
R='rootfs/usr/share/keraos/'; W,H=2560,1600
def over(base,col,mask,op=1.0):
    a=(mask.astype(np.float32)/255*op)[...,None]; return (base*(1-a)+np.asarray(col,np.float32)*a).astype(np.uint8)
def dither(im): return np.clip(im+np.random.default_rng(1).normal(0,0.8,im.shape),0,255).astype(np.uint8)
def grad(w,h,a,b): g=np.linspace(0,1,h)[:,None,None]; return np.broadcast_to(np.array(a[::-1])*(1-g)+np.array(b[::-1])*g,(h,w,3)).astype(np.float32)
SCH={'light':dict(sky=((255,241,226),(255,210,170)),d=((255,185,120),(252,150,70),(240,116,40)),sh=(120,60,20),n=((255,150,45),(217,72,15))),
     'dark':dict(sky=((34,24,20),(66,42,30)),d=((110,62,30),(84,44,20),(60,30,14)),sh=(0,0,0),n=((255,150,45),(217,72,15)))}
def dunes(w,h,s,one=None,y0=(0.70,0.79,0.88)):
    S=SCH[s] if one or s=='dark' else dict(SCH[s],d=((252,164,92),(255,190,130),(255,217,178))); o=dither(grad(w,h,*S['sky'])); fg=np.zeros((h,w,4),np.float32)
    if one:
        cx,t,b,k=one; m=np.zeros((h,w),np.uint8); L=b-t
        cv2.polylines(m,[np.array([(int(cx-L*.215),int(t+L*.205)),(int(cx+L*.035),t),(int(cx+L*.035),b)],np.int32)],False,255,k,cv2.LINE_AA)
        o=over(o,(0,0,0),cv2.GaussianBlur(m,(0,0),k*.13),.28); ys=np.linspace(0,1,h)[:,None,None]; g=np.clip((ys-t/h)/((b-t)/h),0,1)
        o=over(o,np.array(S['n'][0][::-1])*(1-g)+np.array(S['n'][1][::-1])*g,m); o=over(o,(255,255,255),cv2.subtract(m,cv2.erode(m,np.ones((5,5),np.uint8))),.4)
    x=np.arange(0,w+9,8); a=np.zeros((h,w),np.uint8)
    for yb,am,ph,c in zip(y0,(.055,.05,.04),(.6,3.4,1.8),S['d']):
        m=np.zeros((h,w),np.uint8); y=yb*h+am*h*np.sin(x/w*5.2+ph); cv2.fillPoly(m,[np.array(list(zip(x,y))+[(w,h),(0,h)],np.int32)],255,cv2.LINE_AA)
        o=over(over(o,S['sh'][::-1],cv2.GaussianBlur(m,(0,0),h*.01),.15),c[::-1],m); a=np.maximum(a,m)
    return o,a
for s in ('light','dark'):
    o,a=dunes(W,H,s); cv2.imwrite(R+f'wallpapers/dunes-{s}.jpg',o,[1,93]); cv2.imwrite(R+f'wallpapers/dunes-{s}-fg.png',np.dstack([o,a]))
# logo
P=lambda d,c,w=52:f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
def K(stem): return P('M62 54V202',stem)+P('M140 154L190 202','#F26B1D')+P('M128 129C167 127 192 101 194 56','#FFA02E')
svg=lambda b,v=256:f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {v} {v}">{b}</svg>'
open(R+'art/k-light.svg','w').write(svg(K('#D9480F'))); open(R+'art/k-dark.svg','w').write(svg(K('#FFF4E8')))
# app icons: full-bleed rounded squares
def icon(n,a,b,body): open(R+f'icons/{n}.svg','w').write(svg(f'<defs><linearGradient id="g" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="{a}"/><stop offset="1" stop-color="{b}"/></linearGradient></defs><rect width="256" height="256" rx="66" fill="url(#g)"/>{body}'))
import math
gear='';N=8
pts=[]
for i in range(N*4):
    r=84 if (i%4) in(1,2) else 64; t=(i+.0)/(N*4)*2*math.pi; pts.append(f'{128+r*math.cos(t):.1f} {128+r*math.sin(t):.1f}')
gear=f'<path d="M{" L".join(pts)}Z" fill="#fff" stroke="#fff" stroke-width="16" stroke-linejoin="round"/><circle cx="128" cy="128" r="32" fill="#7b6a60"/>'
icon('kera-settings','#94837a','#6a5a50',gear)
icon('kera-files','#FFB04A','#F26B1D','<path d="M46 84a18 18 0 0 1 18-18h40a18 18 0 0 1 13 6l12 12h63a18 18 0 0 1 18 18v20H46z" fill="#fff" opacity=".62"/><rect x="46" y="100" width="164" height="96" rx="20" fill="#fff"/>')
icon('kera-tasks','#3a2a22','#1f1510',P('M44 136H84L106 78L146 184L170 122L180 136H212','#FF9A3D',18))
icon('org.kde.konsole','#33302e','#171513',P('M70 88L112 128L70 168','#FFA02E',22)+P('M130 172H186','#FFF4E8',22))
icon('org.kde.kwrite','#FFF8F2','#FFE3CD',P('M72 84H184','#e5bfa4',16)+P('M72 120H184','#e5bfa4',16)+P('M72 156H132','#e5bfa4',16)+P('M148 188L196 140','#F26B1D',28))
for a,b in(('utilities-terminal','org.kde.konsole'),('kwrite','org.kde.kwrite'),('accessories-text-editor','org.kde.kwrite')): open(R+f'icons/{a}.svg','w').write(open(R+f'icons/{b}.svg').read())
