# Dark app icons: every tile goes dark and the colour moves into the picture. Run after make_v2.py.
import re,os,shutil
I='rootfs/usr/share/keraos/icons/'; O=I+'dark/'; os.makedirs(O,exist_ok=True)
names='kera-files kera-settings kera-store kera-tasks org.kde.konsole kera-notes kera-calc kera-devices kera-install kera-trash kera-trash-full'.split()
T='#241b16'
# glyph gradient (top, bottom) and per-icon detail recolours for the "dark tile" direction
G={'kera-files':('#ffc977','#f47a1e',{'#b8430a':'#a83e0b','fill="#fff" opacity="0.75"':'fill="#ffe3c2" opacity="0.8"'}),
'kera-settings':('#d9cdc5','#9c8b80',{'stroke="#fff4ec"':'stroke="#bfb0a5"','#4a3d36':T}),
'kera-store':('#ff9b6e','#d63a63',{'#ffe3d0':'#ffb08c','#e8590c':T}),
'kera-tasks':('','',{}),'org.kde.konsole':('','',{}),
'kera-notes':('','',{'fill="#fff"':'fill="#4a3a28"','#f26b1d':'#ffb020','#d8c3b4':'#a98d6a','#3b302b':'#ffe2b0'}),
'kera-calc':('','',{'fill="#fff" opacity="0.92"':'fill="#5a4b43" opacity="1"'}),
'kera-devices':('#7fe0d6','#1f9a9c',{'#0b5563':T,'#9fd8d3':'#0e5a60'}),
'kera-install':('#ffb27a','#e25a12',{'#f26b1d':T,'#e0c5b3':'#8f3a0c','#ffffff" stroke-width="20"':'#ffb27a" stroke-width="20"'}),
'kera-trash':('#d2c7c0','#94867d',{'#a89a91':T,'stroke="#fff"':'stroke="#d2c7c0"'})}
for n in names:
    s=open(I+n+'.svg').read()
    m=re.search(r'(<linearGradient id="g".*?</linearGradient>)',s).group(1); cols=re.findall(r'stop-color="(#\w+)"',m)
    shine=lambda t,o:t.replace('opacity=".55"','opacity="%s"'%o)
    # A: dark tile, the colour moves into the glyph
    a=s.replace(m,m.replace(cols[0],'#3a2e27').replace(cols[1],'#15100d'))
    x,y,rep=G[n.replace('-full','')]
    w=re.search(r'<linearGradient id="w".*?</linearGradient>',a).group(0)
    for k,v in rep.items():
        a=a.replace(k,v)
    if x: a=a.replace(w,w.replace('#ffffff',x).replace('#ffe9da',y))
    open(O+n+'.svg','w').write(shine(a,'.22'))
for a in ('utilities-terminal',): shutil.copy(O+'org.kde.konsole.svg',O+a+'.svg')
