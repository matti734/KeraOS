# Version artwork: a big 2 standing behind the 3D dunes. usage: make_version.py <compiled wallpapers3d>
import os, subprocess, sys, cairosvg, cv2, numpy as np
from pathlib import Path
O = Path(__file__).parent / '../rootfs/usr/share/keraos/art'
W, H, C = 2800, 1750, 1040
def draw(hour, mask=False):
    f = f'/tmp/ver-{hour}-{mask}.ppm'
    subprocess.run([sys.argv[1], 'desert', f, str(W), str(H), '2', '1', str(hour)], env=dict(os.environ, **({'MASK': '1'} if mask else {})), check=True)
    return cv2.imread(f)[:C].astype(np.float32)
two = 'M1250 330 C1250 130 1550 130 1550 330 C1550 470 1262 520 1240 690 L1590 690'
def layer(paint, width=128, extra=''):
    b = cairosvg.svg2png(bytestring=f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {W} {C}"><defs><linearGradient id="g" x1="0" y1="120" x2="0" y2="760" gradientUnits="userSpaceOnUse"><stop offset="0" stop-color="#ffb04a"/><stop offset="1" stop-color="#e2500c"/></linearGradient></defs><path d="{two}" fill="none" stroke="{paint}" stroke-width="{width}" stroke-linecap="round" stroke-linejoin="round" {extra}/></svg>'.encode(), output_width=W, output_height=C)
    return cv2.imdecode(np.frombuffer(b, np.uint8), -1).astype(np.float32)
land = draw(0, True)[..., :1] / 255
for name, hour in (('dark', 0), ('light', 6.6)):
    im = draw(hour); base = im.copy()
    sh = cv2.GaussianBlur(layer('#000')[..., 3], (0, 0), 26)[..., None] / 255
    im = im * (1 - sh * (.45 if name == 'dark' else .28))
    n = layer('url(#g)'); a = n[..., 3:] / 255; im = im * (1 - a) + n[..., :3] * a
    hi = layer('#fff'); inner = cv2.erode(hi[..., 3], np.ones((5, 5), np.uint8)); rim = cv2.GaussianBlur(np.clip(hi[..., 3] - inner, 0, 255), (0, 0), .8)[..., None] / 255
    im = im * (1 - rim * .45) + 255 * rim * .45
    im = im * (1 - land) + base * land
    cv2.imwrite(str(O / f'version-{name}.jpg'), cv2.resize(np.clip(im, 0, 255).astype(np.uint8), (1400, 520), interpolation=cv2.INTER_AREA), [1, 93])
