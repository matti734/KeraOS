#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-only
"""Builds the two clock fonts from Google Sans Flex (SIL Open Font License).
usage: make_clock_font.py <google-sans-flex full .woff2> <out dir>

Kera Clock       digits with their real width axis, for the normal and wide clocks
Kera Clock Tall  narrow digits with a height axis (HGHT): only the straight parts grow, so strokes keep their thickness"""
import copy, os, sys, tempfile
from fontTools.designspaceLib import AxisDescriptor, DesignSpaceDocument, SourceDescriptor
from fontTools.subset import Options, Subsetter
from fontTools.ttLib import TTFont
from fontTools.varLib import build
from fontTools.varLib.instancer import instantiateVariableFont

src, out = sys.argv[1:3]
H = 1432  # height of a digit


def base():
    f = TTFont(src)
    o = Options(); o.layout_features = ["kern", "mark"]; o.name_IDs = ["*"]; o.notdef_outline = True; o.hinting = False
    s = Subsetter(o); s.populate(text="0123456789:"); s.subset(f)
    f.flavor = None
    return f


def rename(f, name):
    n = f["name"]
    n.names = [r for r in n.names if r.nameID in (0, 13, 14)]
    for i, t in ((1, name), (2, "Regular"), (3, name), (4, name), (5, "Version 1.0"), (6, name.replace(" ", "") + "-Regular"), (16, name), (17, "Regular")):
        n.setName(t, i, 3, 1, 0x409)
    if "STAT" in f: del f["STAT"]


def centre_colon(f):
    """The colon sits in the middle of the digits, not on the baseline."""
    g = f["glyf"]["colon"]; c = g.getCoordinates(f["glyf"])[0]
    ys = [p[1] for p in c]; d = round(H / 2 - (min(ys) + max(ys)) / 2)
    g.coordinates.translate((0, d)); g.recalcBounds(f["glyf"])


def save(f, path):
    f.save(path); print(path, os.path.getsize(path))


f = instantiateVariableFont(base(), {"opsz": 144, "slnt": 0})
centre_colon(f); rename(f, "Kera Clock"); save(f, out + "/KeraClock.ttf")

# How far each point of a digit travels when the digit grows: 0 stays at the bottom, 1 goes with the top. Bowls and bars
# move as one piece and only the straight parts between them get longer. Read once from one master, then used by index.
def level(n, x, y):
    if n == "zero": return float(y > H / 2)
    if n == "one": return float(y > 400)
    if n == "two":
        if y >= 1000 or (y > 939 and x < 300): return 1
        if x < 390 and y > 300: return {665: .53, 786: .7, 941: .92, 995: 1}.get(int(y), 1)
        return {632: .37, 712: .49, 929: .81}.get(int(y), 0)
    if n == "three": return 0 if y <= 471 and not (x > 740 and y > 425) else 1 if y > 1100 or (y > 960 and x < 500) or (y > 1000 and x < 500) else .5
    if n == "four": return float(y > 600)
    if n == "five": return 0 if y < 480 else 1 if y > 1000 else .5
    if n == "six":
        if y < 450: return 0
        if x < 135 and y > 900: return .59
        return 1 if y > 1000 else .5
    if n == "seven": return float(y > 500)
    if n == "eight": return 0 if y < 450 else 1 if y > 1090 or (y > 1000 and 340 < x < 460) else .5
    if n == "colon": return .36 if y < H / 2 else .64


LEVELS = {}


def stretch(f, k):
    for n, lv in LEVELS.items():
        g = f["glyf"][n]; c = g.coordinates
        for i, (x, y) in enumerate(c): c[i] = (x, y + lv[i] * H * (k - 1))
        c.toInt(); g.recalcBounds(f["glyf"])


ds = DesignSpaceDocument(); tmp = tempfile.mkdtemp()
for tag, name, lo, df, hi in (("wght", "Weight", 200, 700, 900), ("HGHT", "Height", 100, 100, 300), ("ROND", "Round", 0, 0, 100)):
    a = AxisDescriptor(); a.tag, a.name, a.minimum, a.default, a.maximum = tag, name, lo, df, hi; ds.addAxis(a)
ref = instantiateVariableFont(base(), {"opsz": 144, "slnt": 0, "wdth": 28, "wght": 900, "ROND": 0}); centre_colon(ref)
for n in ("zero", "one", "two", "three", "four", "five", "six", "seven", "eight", "colon"): LEVELS[n] = [level(n, x, y) for x, y in ref["glyf"][n].coordinates]
LEVELS["nine"] = [1 - v for v in LEVELS["six"]]  # the same outline, turned around
for w in (200, 400, 700, 900):
    for r in (0, 100):
        one = instantiateVariableFont(base(), {"opsz": 144, "slnt": 0, "wdth": 25 if w < 700 else 28, "wght": w, "ROND": r})
        centre_colon(one)
        for t in ("GPOS", "GSUB", "GDEF"):
            if t in one: del one[t]
        for h in (100, 300):
            m = copy.deepcopy(one); stretch(m, h / 100); rename(m, "Kera Clock Tall")
            p = f"{tmp}/{w}-{r}-{h}.ttf"; m.save(p)
            s = SourceDescriptor(); s.path = p; s.font = TTFont(p); s.location = {"Weight": w, "Round": r, "Height": h}
            s.familyName, s.styleName = "Kera Clock Tall", f"{w}-{r}-{h}"; ds.addSource(s)
vf, _, _ = build(ds, optimize=True)
rename(vf, "Kera Clock Tall"); save(vf, out + "/KeraClockTall.ttf")
