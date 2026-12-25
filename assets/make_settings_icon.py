# The Settings icon: a gear with eight even, soft teeth. Run after make_v2.py and make_dark.py.
import math,re
I='rootfs/usr/share/keraos/icons/'
def gear(n=8,R=88,r=65,cx=128,cy=128,top=.34,foot=.60,q=11):
    # corner points of each tooth, then every corner rounded with a curve
    P=[]
    for i in range(n):
        a=i/n*math.tau-math.pi/2; s=math.pi/n
        P+=[(r,a-s*foot),(R,a-s*top),(R,a+s*top),(r,a+s*foot)]
    P=[(cx+d*math.cos(t),cy+d*math.sin(t)) for d,t in P]; o=''
    for k,(x,y) in enumerate(P):
        a=P[k-1]; b=P[(k+1)%len(P)]
        def to(p):
            l=math.hypot(p[0]-x,p[1]-y); f=min(q,l*.48)/l; return x+(p[0]-x)*f,y+(p[1]-y)*f
        s,e=to(a),to(b); o+=f'{"L" if o else "M"}{s[0]:.1f} {s[1]:.1f}Q{x:.1f} {y:.1f} {e[0]:.1f} {e[1]:.1f}'
    return o+'Z'
g=gear()
def body(ring,hub,hole,soft):
    sh=''.join(f'<path d="{g}" transform="translate(0 {d})" opacity=".07" fill="#000"/>' for d in (12,9,6,3))
    return (f'{sh}<path d="{g}" fill="url(#w)"/><circle cx="128" cy="128" r="50" fill="{soft}" opacity=".55"/><circle cx="128" cy="128" r="40" fill="{hole}"/><circle cx="128" cy="128" r="22" fill="url(#h)"/>')
hub='<linearGradient id="h" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#ffb066"/><stop offset="1" stop-color="#f26b1d"/></linearGradient>'
for f,hole,soft,w,tile in ((I+'kera-settings.svg','#4a3d36','#e6d5ca',('#ffffff','#ffe9da'),('#9a8a82','#40342e')),(I+'dark/kera-settings.svg','#1c1511','#8f7f75',('#efe5de','#a8978c'),None)):
    base=open(I+('dark/' if 'dark/' in f else '')+'kera-files.svg').read() if False else open(f).read()
    head,rest=base[:base.index('</defs>')],base[base.index('</defs>'):]
    head=re.sub(r'<linearGradient id="h".*?</linearGradient>','',head)
    head=re.sub(r'(<linearGradient id="w".*?stop-color=")[^"]+(".*?stop-color=")[^"]+',lambda m:m[1]+w[0]+m[2]+w[1],head)
    if tile: head=re.sub(r'(<linearGradient id="g".*?stop-color=")[^"]+(".*?stop-color=")[^"]+',lambda m:m[1]+tile[0]+m[2]+tile[1],head)
    tiles=re.findall(r'<path d="M25\d[^>]*/>',rest)[:2]; assert len(tiles)==2,len(tiles)
    open(f,'w').write(head+hub+'</defs>'+''.join(tiles)+body(None,None,hole,soft)+'</svg>')
