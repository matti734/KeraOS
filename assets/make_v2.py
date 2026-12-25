# 1.0 RC art: app icons, the dynamic "Phoenix Sky" wallpapers and boot screen images.
import cv2, numpy as np, math
R='rootfs/usr/share/keraos/'; T='rootfs/usr/share/plymouth/themes/keraos/'
W,H=2560,1600
# ---------- dynamic wallpaper: one landscape, four times of day ----------
def bgr(h): return np.array([int(h[i:i+2],16) for i in (4,2,0)],np.float32)
PH={ # sky top, sky middle, horizon, sun colour, sun x, sun y, ridge colours back to front, stars
 'dawn':  ('2b2350','9a5a7a','ffbd8a','ffd9a8',.24,.66,('8a5570','5a3452','2a1830'),.25),
 'day':   ('1f5fae','4f97d6','cfe8f6','fff3d0',.55,.22,('7fa4bd','4d7186','243f4e'),0),
 'sunset':('2a1640','c2452d','ffb04a','ffe0a0',.70,.62,('a8452f','63261f','26100f'),.1),
 'night': ('05060f','111433','34305a','e8ecff',.76,.20,('1e1c3a','131128','08070f'),1)}
rng=np.random.default_rng(2007)
stars=[(int(rng.uniform(0,W)),int(rng.uniform(0,H*.6)),float(rng.uniform(.25,1)),int(rng.integers(1,3))) for _ in range(700)]
yy,xx=np.mgrid[0:H,0:W].astype(np.float32); x=np.arange(0,W+8,8)
def ridge(base,amp,seed):
    r=np.random.default_rng(seed); y=np.full(x.shape,base*H,np.float64)
    for f,a in ((1.6,1),(3.7,.45),(8.9,.18),(21,.07),(53,.025)): y+=amp*H*a*np.sin(x/W*f*math.tau+r.uniform(0,math.tau))
    m=np.zeros((H,W),np.uint8); cv2.fillPoly(m,[np.array(list(zip(x,y))+[(W,H),(0,H)],np.int32)],255,cv2.LINE_AA); return m
ridges=[ridge(.66,.055,3),ridge(.77,.05,11),ridge(.90,.035,5)]
for name,(top,mid,hor,sun,sx,sy,cols,st) in PH.items():
    t=np.clip(yy/(H*.74),0,1)[...,None]
    sky=np.where(t<.55,bgr(top)+(bgr(mid)-bgr(top))*(t/.55),bgr(mid)+(bgr(hor)-bgr(mid))*((t-.55)/.45)).astype(np.float32)
    d=np.sqrt((xx-sx*W)**2+(yy-sy*H)**2)
    sky+=(np.exp(-d/(H*.20))*(.55 if name!='night' else .25))[...,None]*(bgr(sun)-sky)
    if st:
        for px,py,b,rad in stars: cv2.circle(sky,(px,py),rad,[float(v) for v in bgr('ffffff')*b*st+sky[py,px]*(1-b*st)],-1,cv2.LINE_AA)
    disc=np.clip((H*(.045 if name!='night' else .032))-d+1,0,1)[...,None]; sky=sky*(1-disc)+bgr(sun)*disc
    o=sky; front=None
    for i,(m,c) in enumerate(zip(ridges,cols)):
        a=(m.astype(np.float32)/255)[...,None]
        sh=(cv2.GaussianBlur(cv2.resize(m,(W//4,H//4)),(0,0),7).astype(np.float32)/255); sh=cv2.resize(sh,(W,H))[...,None]
        o=o*(1-sh*.22*(1-a))
        g=np.clip((yy/H-.55)/.45,0,1)[...,None]; col=bgr(c)*(1-.35*g)
        o=o*(1-a)+col*a
        if i==2: front=m
    o=np.clip(o+rng.normal(0,.9,o.shape),0,255).astype(np.uint8)
    cv2.imwrite(R+f'wallpapers/dynamic-{name}.jpg',o,[1,92])
    cv2.imwrite(R+f'wallpapers/dynamic-{name}-fg.png',np.dstack([o*(front[...,None]>0),front]).astype(np.uint8))
    if name=='sunset': cv2.imwrite(R+'wallpapers/dynamic.jpg',o,[1,92])
# ---------- icons ----------
def squircle(cx=128,cy=128,r=128,n=5):
    p=[]
    for i in range(96):
        a=i/96*math.tau; c,s=math.cos(a),math.sin(a)
        p.append(f'{cx+r*math.copysign(abs(c)**(2/n),c):.1f} {cy+r*math.copysign(abs(s)**(2/n),s):.1f}')
    return 'M'+' L'.join(p)+'Z'
def lg(i,a,b,x2=0,y2=1,oa=1,ob=1): return f'<linearGradient id="{i}" x1="0" y1="0" x2="{x2}" y2="{y2}"><stop offset="0" stop-color="{a}" stop-opacity="{oa}"/><stop offset="1" stop-color="{b}" stop-opacity="{ob}"/></linearGradient>'
def icon(n,a,b,body,defs=''):
    s=(f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 256 256"><defs>{lg("g",a,b,.35,1)}{lg("sh","#ffffff","#ffffff",0,1,.34,0)}{lg("w","#ffffff","#ffe9da")}{defs}</defs>'
       f'<path d="{squircle()}" fill="url(#g)"/><path d="{squircle(128,126,124)}" fill="url(#sh)" opacity=".55"/>{body}</svg>')
    open(R+f'icons/{n}.svg','w').write(s)
def depth(shape):  # soft shadow under a glyph without SVG filters
    return ''.join(f'<g transform="translate(0 {d})" opacity=".07" fill="#000" stroke="#000">{shape}</g>' for d in (12,9,6,3))
def P(d,c,w,o=1): return f'<path d="{d}" fill="none" stroke="{c}" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round" opacity="{o}"/>'
def S(d,w): return f'<path d="{d}" fill="none" stroke-width="{w}" stroke-linecap="round" stroke-linejoin="round"/>'
def rc(x,y,w,h,r,f='url(#w)',o=1): return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{f}" opacity="{o}"/>'
def c(x,y,r,f,o=1): return f'<circle cx="{x}" cy="{y}" r="{r}" fill="{f}" opacity="{o}"/>'
# files
body='M44 92a18 18 0 0 1 18-18h132a18 18 0 0 1 18 18v88a20 20 0 0 1-20 20H64a20 20 0 0 1-20-20z'
icon('kera-files','#ffc15e','#ef5f12',depth('<path d="M44 82a18 18 0 0 1 18-18h40l20 20h72a18 18 0 0 1 18 18v80a20 20 0 0 1-20 20H64a20 20 0 0 1-20-20z"/>')
    +'<path d="M44 82a18 18 0 0 1 18-18h40l20 20h72a18 18 0 0 1 18 18v40H44z" fill="#b8430a"/>'+rc(62,92,132,80,12,'#fff',.75)
    +'<path d="M44 118a18 18 0 0 1 18-18h132a18 18 0 0 1 18 18v62a20 20 0 0 1-20 20H64a20 20 0 0 1-20-20z" fill="url(#w)"/>')
# settings
def gear(cx,cy,ro,ri,n):
    p=[]
    for i in range(n*4):
        r=ro if i%4 in (1,2) else ri; t=i/(n*4)*math.tau
        p.append(f'{cx+r*math.cos(t):.1f} {cy+r*math.sin(t):.1f}')
    return 'M'+' L'.join(p)+'Z'
g1=f'<path d="{gear(128,128,82,66,10)}" stroke-width="14" stroke-linejoin="round"'
icon('kera-settings','#8f8079','#3b302b',depth(g1+'/>')+g1+' fill="url(#w)" stroke="#fff4ec"/>'+c(128,128,44,'#4a3d36')+c(128,128,26,'#ff9d57'))
# tasks
line='M38 140H78L102 76L142 186L170 110L188 140H218'
icon('kera-tasks','#3d2c24','#120c0a',''.join(P(f'M36 {y}H220','#ffffff',3,.08) for y in (76,108,140,172))+P(line,'#ff7a1a',34,.22)+P(line,'#ff9d3d',17)+c(218,140,13,'#fff4e8'))
# terminal
icon('org.kde.konsole','#453e3a','#0f0d0c',rc(36,52,184,152,26,'#000',.35)+c(62,76,8,'#ff5f57')+c(88,76,8,'#febc2e')+c(114,76,8,'#28c840')+P('M66 112L100 140L66 168','#ffa02e',18)+P('M122 172H178','#fff4e8',18))
# notes
pg=rc(56,42,144,176,22,'#fff')
icon('kera-notes','#ffd66b','#f59e0b',depth('<rect x="56" y="42" width="144" height="176" rx="22"/>')+pg+'<path d="M56 64a22 22 0 0 1 22-22h100a22 22 0 0 1 22 22v18H56z" fill="#f26b1d"/>'+''.join(P(f'M80 {y}H{e}','#d8c3b4',11) for y,e in ((112,176),(140,176),(168,132)))+P('M150 190L188 152','#3b302b',18)+P('M143 197l1-1','#f26b1d',12))
# calculator
keys=''.join(rc(54+i*52,112+j*46,44,38,14,'#ff9d3d' if i==2 else '#fff',1 if i==2 else .92) for i in range(3) for j in range(2))
icon('kera-calc','#4a3f3a','#1b1412',rc(54,48,148,48,16,'#000',.4)+P('M150 72H184','#ffb066',12)+keys)
# store
bag='M62 90H194L204 196a18 18 0 0 1-18 20H70a18 18 0 0 1-18-20z'
icon('kera-store','#ff8a5c','#c2255c',depth(f'<path d="{bag}"/>')+f'<path d="{bag}" fill="url(#w)"/>'+P('M94 108V74a34 34 0 0 1 68 0v34','#ffe3d0',14)+P('M128 126v48M104 150l24 24 24-24','#e8590c',17))
# devices
icon('kera-devices','#5cc8c0','#0b6e78',depth('<rect x="52" y="60" width="152" height="104" rx="16"/>')+rc(52,60,152,104,16)+rc(66,74,124,76,8,'#0b5563')+rc(34,172,188,20,10)+rc(104,172,48,8,4,'#9fd8d3')+c(128,112,20,'#ff9d57'))
# install
icon('kera-install','#ff9d57','#b83b00',depth('<rect x="44" y="150" width="168" height="58" rx="18"/>')+rc(44,150,168,58,18)+c(180,179,10,'#f26b1d')+P('M70 179H122','#e0c5b3',10)+P('M128 46V116M98 92l30 30 30-30','#ffffff',20))
# trash
def trash(n,full):
    can='M70 88H186L174 204a18 18 0 0 1-18 16H100a18 18 0 0 1-18-16z'
    paper=(rc(84,44,52,58,8,'#fff',.95)+'<path d="M130 50l48 14-14 46-44-12z" fill="#ffd8b8"/>') if full else ''
    icon(n,'#b9b0aa','#6f645e',depth(f'<path d="{can}"/>')+paper+f'<path d="{can}" fill="url(#w)"/>'+rc(56,72 if not full else 82,144,20,10)+(P('M104 72v-8a12 12 0 0 1 12-12h24a12 12 0 0 1 12 12v8','#fff',13) if not full else '')+''.join(P(f'M{x} 116V190','#a89a91',11) for x in (104,128,152)))
trash('kera-trash',False); trash('kera-trash-full',True)
for a in ('utilities-terminal',): open(R+f'icons/{a}.svg','w').write(open(R+'icons/org.kde.konsole.svg').read())
# ---------- boot screen ----------
def rgba(name,w,h,color,alpha):
    im=np.zeros((h,w,4),np.uint8); im[...,:3]=bgr(color).astype(np.uint8); im[...,3]=np.clip(alpha*255,0,255).astype(np.uint8); cv2.imwrite(T+name,im)
gy,gx=np.mgrid[0:520,0:520].astype(np.float32); d=np.sqrt((gx-260)**2+(gy-260)**2)/260
rgba('glow.png',520,520,'f26b1d',np.clip(1-d,0,1)**2*.55)
ey,ex=np.mgrid[0:12,0:12].astype(np.float32); rgba('ember.png',12,12,'ffb066',np.clip(1-np.sqrt((ex-5.5)**2+(ey-5.5)**2)/6,0,1)**1.3)
def pill(name,color,a):
    m=np.zeros((24,960),np.uint8); cv2.line(m,(12,12),(947,12),255,24,cv2.LINE_AA); m=cv2.resize(m,(240,6),interpolation=cv2.INTER_AREA); rgba(name,240,6,color,m/255*a)
pill('track.png','ffffff',.16); pill('fill.png','ff9d57',1)
