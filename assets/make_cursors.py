#!/usr/bin/env python3
"""Draws the black KeraOS pointer theme (XCursor files)."""
import math, os, struct
import cairocffi as cairo

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../rootfs/usr/share/icons/KeraCursor")
SIZES = (24, 32, 48, 64)
INK, EDGE = (0.04, 0.04, 0.05), (1, 1, 1)


def rounded_poly(c, pts, r):
    n = len(pts)
    for i in range(n):
        p0, p1, p2 = pts[i - 1], pts[i], pts[(i + 1) % n]
        def toward(a, b):
            d = math.hypot(b[0] - a[0], b[1] - a[1]) or 1
            t = min(r, d / 2.2) / d
            return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)
        a, b = toward(p1, p0), toward(p1, p2)
        (c.line_to if i else c.move_to)(*a)
        c.curve_to(a[0] + (p1[0] - a[0]) * 0.6, a[1] + (p1[1] - a[1]) * 0.6, b[0] + (p1[0] - b[0]) * 0.6, b[1] + (p1[1] - b[1]) * 0.6, *b)
    c.close_path()


def capsule(c, x, y, w, h):
    r = min(w, h) / 2
    c.new_sub_path()
    c.arc(x + w - r, y + r, r, -math.pi / 2, 0)
    c.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
    c.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
    c.arc(x + r, y + r, r, math.pi, 1.5 * math.pi)
    c.close_path()


def paint(c, path, edge=1.5):
    """Soft shadow, white rim, black body. Several sub-paths merge into one outline."""
    for off, a, w in ((1.8, 0.05, 5.5), (1.4, 0.08, 4.0), (1.0, 0.12, 2.8)):
        c.save(); c.translate(0, off); path(c)
        c.set_source_rgba(0, 0, 0, a); c.set_line_width(w); c.set_line_join(cairo.LINE_JOIN_ROUND); c.stroke_preserve(); c.fill(); c.restore()
    path(c); c.set_source_rgb(*EDGE); c.set_line_width(edge * 2); c.set_line_join(cairo.LINE_JOIN_ROUND); c.stroke()
    path(c); c.set_source_rgb(*INK); c.fill()


ARROW = [(5, 3), (5, 25.5), (11, 19.8), (21.8, 19.2)]


def arrow(c):
    paint(c, lambda c: rounded_poly(c, ARROW, 3.2))


def hand(c, curl=0.0):
    def p(c):
        if curl < 1:
            capsule(c, 11.4, 3.5 + curl * 7, 4.8, 17 - curl * 7)          # index finger
        for i, x in enumerate((15.8, 19.9, 23.6)):
            capsule(c, x, 10.5 + i * 1.3 + curl * 2, 4.4, 12 - i * 0.8 - curl * 2)
        capsule(c, 11.4, 14, 16.6, 14)
        c.save(); c.translate(11, 19.5); c.rotate(-0.72); capsule(c, -2.4, -4, 4.8, 11 - curl * 3); c.restore()
    paint(c, p)


def open_hand(c):
    def p(c):
        for x, y in ((8.2, 7), (12.7, 4.5), (17.2, 5), (21.7, 8)):
            capsule(c, x, y, 4.3, 15)
        capsule(c, 8.2, 14, 17.8, 14)
        c.save(); c.translate(8.5, 20); c.rotate(-0.85); capsule(c, -2.3, -6, 4.6, 11); c.restore()
    paint(c, p)


def ibeam(c, turn=0.0):
    c.translate(16, 16); c.rotate(turn)
    def p(c):
        capsule(c, -1.5, -11, 3, 22); capsule(c, -5.5, -12.2, 11, 2.8); capsule(c, -5.5, 9.4, 11, 2.8)
    paint(c, p, 1.2)


def double(c, angle, gap=False):
    c.translate(16, 16); c.rotate(angle)
    head = lambda s: [(13 * s, 0), (6.5 * s, -6), (6.5 * s, 6)]
    def p(c):
        for s in (1, -1):
            rounded_poly(c, head(s), 2)
        if gap:
            capsule(c, -4.2, -8, 2.8, 16); capsule(c, 1.4, -8, 2.8, 16); capsule(c, 3, -1.6, 5, 3.2); capsule(c, -8, -1.6, 5, 3.2)
        else:
            capsule(c, -8, -1.7, 16, 3.4)
    paint(c, p, 1.3)


def move(c):
    c.translate(16, 16)
    def p(c):
        for k in range(4):
            c.save(); c.rotate(k * math.pi / 2)
            rounded_poly(c, [(13.5, 0), (7.5, -5), (7.5, 5)], 1.8); capsule(c, 0, -1.6, 9, 3.2); c.restore()
    paint(c, p, 1.2)


def cross(c):
    c.translate(16, 16)
    def p(c):
        capsule(c, -12, -1.3, 8.5, 2.6); capsule(c, 3.5, -1.3, 8.5, 2.6); capsule(c, -1.3, -12, 2.6, 8.5); capsule(c, -1.3, 3.5, 2.6, 8.5)
        c.new_sub_path(); c.arc(0, 0, 1.6, 0, 2 * math.pi)
    paint(c, p, 1.1)


def ring(c, x, y, r, t, width):
    c.new_path(); c.arc(x, y, r, 0, 2 * math.pi); c.set_line_width(width + 3); c.set_source_rgb(*EDGE); c.stroke()
    c.arc(x, y, r, 0, 2 * math.pi); c.set_line_width(width); c.set_source_rgb(*INK); c.stroke()
    c.arc(x, y, r, t, t + 1.9); c.set_line_width(width * 0.7); c.set_line_cap(cairo.LINE_CAP_ROUND); c.set_source_rgb(1, 0.54, 0.24); c.stroke()


def badge(c, sign):
    arrow(c)
    c.new_path(); c.arc(22.5, 23, 7.6, 0, 2 * math.pi); c.set_source_rgb(*EDGE); c.fill()
    c.arc(22.5, 23, 6.3, 0, 2 * math.pi); c.set_source_rgb(*((0.95, 0.42, 0.11) if sign == "+" else INK)); c.fill()
    c.set_source_rgb(1, 1, 1); c.set_line_width(2); c.set_line_cap(cairo.LINE_CAP_ROUND)
    if sign == "+":
        c.move_to(19, 23); c.line_to(26, 23); c.move_to(22.5, 19.5); c.line_to(22.5, 26.5); c.stroke()
    elif sign == "?":
        c.arc(22.5, 21.3, 2.1, math.pi, 2.4 * math.pi); c.line_to(22.5, 24.2); c.stroke()
        c.arc(22.5, 26.6, 1.1, 0, 2 * math.pi); c.fill()
    else:
        c.arc(22.5, 23, 3.4, 0, 2 * math.pi); c.move_to(20.1, 20.6); c.line_to(24.9, 25.4); c.stroke()


def forbidden(c):
    for w, col in ((7, EDGE), (4, INK)):
        c.new_path(); c.arc(16, 16, 9, 0, 2 * math.pi); c.move_to(9.6, 9.6); c.line_to(22.4, 22.4)
        c.set_line_width(w); c.set_source_rgb(*col); c.set_line_cap(cairo.LINE_CAP_ROUND); c.stroke()


def frames(name, draw, hot, sizes=SIZES, count=1, delay=0, aliases=()):
    images = []
    for s in sizes:
        for f in range(count):
            surf = cairo.ImageSurface(cairo.FORMAT_ARGB32, s, s)
            c = cairo.Context(surf); c.scale(s / 32, s / 32)
            if count > 1:
                draw(c, f / count * 2 * math.pi)
            else:
                draw(c)
            surf.flush()
            images.append((s, round(hot[0] * s / 32), round(hot[1] * s / 32), delay, bytes(surf.get_data()[:s * s * 4])))
    head = struct.pack("<4sIII", b"Xcur", 16, 0x10000, len(images))
    pos, toc, body = 16 + 12 * len(images), b"", b""
    for s, x, y, d, px in images:
        toc += struct.pack("<III", 0xfffd0002, s, pos + len(body))
        body += struct.pack("<IIIIIIIII", 36, 0xfffd0002, s, 1, s, s, x, y, d) + px
    d = os.path.join(OUT, "cursors")
    os.makedirs(d, exist_ok=True)
    with open(os.path.join(d, name), "wb") as fh:
        fh.write(head + toc + body)
    for a in aliases:
        p = os.path.join(d, a)
        if os.path.lexists(p):
            os.remove(p)
        os.symlink(name, p)


def main():
    frames("default", arrow, (5, 3), aliases=("left_ptr", "arrow", "top_left_arrow", "right_ptr", "context-menu"))
    frames("pointer", hand, (13.8, 4), aliases=("hand2", "hand1", "hand", "pointing_hand", "e29285e634086352946a0e7090d73106", "9d800788f1b08800ae810202380a0822"))
    frames("grab", open_hand, (16, 14), aliases=("openhand", "5aca4d189052212118709018842178c0"))
    frames("grabbing", lambda c: hand(c, 1.0), (18, 18), aliases=("closedhand", "dnd-move", "dnd-none", "208530c400c041818281048008011002"))
    frames("text", ibeam, (16, 16), aliases=("xterm", "ibeam"))
    frames("vertical-text", lambda c: ibeam(c, math.pi / 2), (16, 16))
    frames("ns-resize", lambda c: double(c, math.pi / 2), (16, 16), aliases=("size_ver", "n-resize", "s-resize", "sb_v_double_arrow", "v_double_arrow", "top_side", "bottom_side", "00008160000006810000408080010102"))
    frames("ew-resize", lambda c: double(c, 0), (16, 16), aliases=("size_hor", "e-resize", "w-resize", "sb_h_double_arrow", "h_double_arrow", "left_side", "right_side", "028006030e0e7ebffc7f7070c0600140"))
    frames("nwse-resize", lambda c: double(c, math.pi / 4), (16, 16), aliases=("size_fdiag", "nw-resize", "se-resize", "top_left_corner", "bottom_right_corner"))
    frames("nesw-resize", lambda c: double(c, -math.pi / 4), (16, 16), aliases=("size_bdiag", "ne-resize", "sw-resize", "top_right_corner", "bottom_left_corner"))
    frames("col-resize", lambda c: double(c, 0, True), (16, 16), aliases=("split_h",))
    frames("row-resize", lambda c: double(c, math.pi / 2, True), (16, 16), aliases=("split_v",))
    frames("move", move, (16, 16), aliases=("fleur", "size_all", "all-scroll", "all-resize"))
    frames("crosshair", cross, (16, 16), aliases=("cross", "tcross"))
    frames("not-allowed", forbidden, (16, 16), aliases=("forbidden", "crossed_circle", "circle", "no-drop", "dnd-no-drop", "03b6e0fcb3499374a867c041f52298f0"))
    frames("copy", lambda c: badge(c, "+"), (5, 3), aliases=("dnd-copy", "1081e37283d90000800003c07f3ef6bf", "6407b0e94181790501fd1e167b474872"))
    frames("help", lambda c: badge(c, "?"), (5, 3), aliases=("question_arrow", "whats_this", "left_ptr_help"))
    frames("wait", lambda c, t: ring(c, 16, 16, 9, t, 3.6), (16, 16), count=24, delay=33, aliases=("watch",))
    def busy(c, t):
        arrow(c); ring(c, 23.5, 23.5, 4.8, t, 2.6)
    frames("progress", busy, (5, 3), count=24, delay=33, aliases=("left_ptr_watch", "half-busy", "08e8e1c95fe2fc01f976f1e063a24ccd", "3ecb610c1bf2410f44200f48c40d3599"))
    with open(os.path.join(OUT, "index.theme"), "w") as fh:
        fh.write("[Icon Theme]\nName=KeraOS\nComment=Black KeraOS pointer\nInherits=breeze_cursors\n")


if __name__ == "__main__":
    main()
