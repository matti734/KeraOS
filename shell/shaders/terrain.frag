#version 440
// SPDX-License-Identifier: GPL-3.0-only
// The 3D wallpapers. kera-scene draws the stills with it, and the shell the flight between the lock screen and the desktop.
// kind: 0 desert, 1 mountain, 2 volcano, 3 northern lights, 4 canyon, 5 islands, 6 hills, 7 the Moon
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix; float qt_Opacity; float kind; float fov; float aspect;
    vec3 sun; float snow; vec3 sunc; vec3 zen; vec3 hor; vec3 amb; vec3 fog;
    vec3 ro; vec3 ta; vec4 m; // m: haze, exposure, stars, glow
    vec4 sund; vec4 moonv; // where the sun and the moon really are; w: show the sun, lit part of the moon
};
layout(binding = 1) uniform sampler2D hmap; // r + g: height, b: blurred height, a: lava
const float EXT = 14.0;
float cl(float x) { return clamp(x, 0.0, 1.0); }
float ss(float a, float b, float x) { float t = cl((x - a) / (b - a)); return t * t * (3.0 - 2.0 * t); }
float hsh(int x, int y) { uint h = uint(x) * 374761393u + uint(y) * 668265263u; h = (h ^ (h >> 13)) * 1274126177u; h ^= h >> 16; return float(h & 0xffffffu) / 16777215.0; }
float ns(vec2 p) { vec2 f = floor(p), u = p - f; int i = int(f.x), j = int(f.y); u = u * u * u * (u * (u * 6.0 - 15.0) + 10.0); return mix(mix(hsh(i, j), hsh(i + 1, j), u.x), mix(hsh(i, j + 1), hsh(i + 1, j + 1), u.x), u.y); }
float fbm(vec2 p, int o) { float a = .5, s = 0.0; for (int i = 0; i < o; i++) { s += a * ns(p); p = vec2(1.6 * p.x + 1.2 * p.y + 3.1, -1.2 * p.x + 1.6 * p.y + 7.7); a *= .5; } return s; }
float ridg(vec2 p, int o) { float a = .5, s = 0.0, w = 1.0; for (int i = 0; i < o; i++) { float n = 1.0 - abs(2.0 * ns(p) - 1.0); n = n * n * w; w = cl(n * 1.6); s += a * n; p = vec2(1.6 * p.x + 1.2 * p.y + 9.1, -1.2 * p.x + 1.6 * p.y + 2.7); a *= .5; } return s; }
vec4 tx(vec2 p) { return textureLod(hmap, p / EXT * .5 + .5, 0.0); }
float hf(vec2 p) { vec4 t = tx(p); return t.r + t.g; }
vec3 lin(uint c) { return pow(vec3(float((c >> 16) & 255u), float((c >> 8) & 255u), float(c & 255u)) / 255.0, vec3(2.2)); }
vec3 ball(vec3 d, vec3 at, float rad, int what) { // the Moon, or the Earth seen from the Moon; a is how much it covers
    vec3 r = normalize(cross(vec3(0, 1, 0), at)), u = cross(at, r); vec2 q = vec2(dot(d, r), dot(d, u)) / rad; float k = dot(q, q);
    vec3 n = r * q.x + u * q.y - at * sqrt(max(0.0, 1.0 - k)); float li = ss(-.04, .22, dot(n, sund.xyz));
    vec2 p = q * (1.0 + .35 * k);
    if (what == 0) { float ma = ss(.42, .62, fbm(p * 1.7 + vec2(4.2, 1.7), 5)); return vec3(1.0, .97, .90) * mix(1.0, .52, ma) * (.85 + .3 * fbm(p * 7.0, 4)) * (li + .012); }
    float la = ss(.50, .54, fbm(p * 1.6 + vec2(2.3, 6.1), 6)), cd = ss(.48, .70, fbm(p * vec2(2.2, 3.4) + 1.6 * vec2(fbm(p * 2.0, 4)), 6)); vec3 c = mix(mix(vec3(.02, .09, .26), vec3(.03, .20, .42), fbm(p * 3.0, 3)), mix(vec3(.10, .20, .06), vec3(.42, .30, .15), fbm(p * 4.0 + 3.0, 4)), la);
    return mix(c, vec3(.9), cd * .85) * (li * 1.5 + .006) + vec3(.25, .5, 1.1) * (pow(k, 4.0) * li * .8);
}
vec3 sky(vec3 d, bool refl) {
    float y = max(d.y, 0.0), s = max(0.0, dot(d, sun)); vec3 c = mix(hor, zen, pow(cl(y * 1.55), .55));
    c += sunc * (m.w * (.10 * pow(s, 6.0) + .22 * pow(s, 40.0) + .5 * pow(s, 400.0)));
    float sd = dot(d, sund.xyz); if (sund.w > 0.0 && (m.z < .5 || kind > 6.5)) c += (kind > 6.5 ? vec3(3.0) : max(sunc, vec3(.5, .2, .1))) * (6.0 * ss(.99955, .9997, sd));
    if (kind > 6.5) { if (sund.y > -.05) c += vec3(1.0, .95, .88) * (.5 * pow(max(sd, 0.0), 900.0) + .05 * pow(max(sd, 0.0), 60.0)); }
    if (m.z > 0.0) {
        float u = atan(d.x, d.z) * 260.0, v = asin(d.y) * 260.0;
        for (int k = 0; k < 2; k++) { float q = k == 1 ? 2.3 : 1.0; int i = int(floor(u * q)), j = int(floor(v * q)); float r = hsh(i + 77 * k, j);
            if (r > .985) { vec2 f = vec2(u * q - float(i) - .5 + .5 * (hsh(i, j + 9) - .5), v * q - float(j) - .5 + .5 * (hsh(i + 5, j) - .5)); float b = (r - .985) / .015; c += vec3(.85, .92, 1.1) * (m.z * (.12 + 1.5 * b * b * b) * exp(-dot(f, f) * (k == 1 ? 14.0 : 22.0)) * ss(0.0, .25, d.y)); } }
        float mw = exp(-pow(abs(d.y - .55 - .5 * d.x) * 3.4, 2.0)); c += mix(vec3(.10, .12, .24), vec3(.30, .20, .2), ns(d.xy * 3.0)) * (m.z * .28 * mw * pow(fbm(vec2(d.x * 5.0 + 3.0, d.y * 5.0), 5), 1.6) * 1.7); }
    { bool earth = kind > 6.5; vec3 at = earth ? normalize(vec3(.38, .42, .86)) : moonv.xyz; float rad = earth ? .085 : .024, a = dot(d, at) > 0.0 && (earth || moonv.y > -.06) ? ss(rad, rad * .965, length(cross(d, at))) : 0.0, sh = earth ? 1.0 : mix(.35, 1.0, ss(0.0, .6, m.z));
        if (a > 0.0 && (earth || sund.w > 0.0)) { vec3 b = ball(d, at, rad, earth ? 1 : 0); c = mix(c, earth ? b : c * (1.0 - sh) * .0 + max(b * 1.15 * sh, c * (1.0 - .0)) , a); }
        if (!earth && sund.w > 0.0) c += vec3(.55, .62, .85) * (moonv.w * m.z * ss(-.05, .1, moonv.y) * (.16 * pow(max(0.0, dot(d, at)), 160.0) + .05 * pow(max(0.0, dot(d, at)), 14.0))); }
    if (kind > 2.5 && kind < 3.5 && d.y > .01) { vec2 p = d.xz / (d.y + .22); const int K = 40;
        for (int k = 0; k < K; k++) { float kk = float(k) / float(K), hh = 1.0 + kk * 1.166; vec2 X = p * hh; float cur = fbm(vec2(X.x * .55 + 2.0, X.y * .5 + 1.0), 3) * 2.4 + X.x * .35 - .1, b = abs(cur - floor(cur) - .5), i = exp(-b * b * 420.0) * (.35 + .9 * ns(vec2(X.x * 9.0, X.y * 2.0)));
            c += mix(vec3(.10, .95, .50), mix(vec3(.15, .6, .85), vec3(.7, .2, .75), ss(.4, 1.0, kk)), ss(.15, .8, kk)) * (i * .0235 * 110.0 / float(K) * (1.0 - kk) * ss(.02, .16, d.y) * (1.0 - ss(.5, .95, d.y))); } }
    if (((kind > .5 && kind < 2.5) || (kind > 4.5 && kind < 6.5)) && !refl && d.y > .02) { vec2 p = d.xz / (d.y + .12); float n = fbm(vec2(p.x * .42 + 14.3, p.y * 1.5 + 6.2), 6), a = ss(.52, .82, n) * .55 * ss(.02, .2, d.y); c = mix(c, hor * .6 + sunc * (.10 + .25 * pow(s, 4.0)), a * (m.z > .5 ? .25 : 1.0)); }
    return c;
}
bool march(vec3 o, vec3 d, inout float t, float tm, int n) {
    const float top = 6.8; if (o.y > top) { if (d.y >= 0.0) return false; t = max(t, (o.y - top) / -d.y); }
    float pt = t;
    for (int i = 0; i < n && t < tm; i++) { vec3 p = o + d * t; if (p.y > top && d.y > 0.0) return false; bool in1 = abs(p.x) < EXT && abs(p.z) < EXT; float e = p.y - (in1 ? hf(p.xz) : -5.0);
        if (e < .0008 * t) { float a = pt, b = t; for (int k = 0; k < 6; k++) { float c = (a + b) * .5; vec3 q = o + d * c; if (q.y < hf(q.xz)) b = c; else a = c; } t = b; return true; }
        pt = t; t += max(.42 * e, .0024 * t + .001); }
    return false;
}
vec3 fogit(vec3 c, vec3 o, vec3 d, float t) { const float b = .75; float dy = abs(d.y) < 1e-4 ? 1e-4 : d.y, f = m.x * exp(-o.y * b) * (1.0 - exp(-t * dy * b)) / (dy * b); f = 1.0 - exp(-max(0.0, f) - t * m.x * .10); return mix(c, fog + sunc * (.22 * m.w * pow(max(0.0, dot(d, sun)), 5.0)), cl(f)); }
vec3 shade(vec3 p, vec3 d, float t) {
    float e = max(.008, .0011 * t); vec3 n = normalize(vec3(hf(p.xz - vec2(e, 0)) - hf(p.xz + vec2(e, 0)), 2.0 * e, hf(p.xz - vec2(0, e)) - hf(p.xz + vec2(0, e))));
    float e2 = .035; vec3 mn = normalize(vec3(hf(p.xz - vec2(e2, 0)) - hf(p.xz + vec2(e2, 0)), 2.0 * e2, hf(p.xz - vec2(0, e2)) - hf(p.xz + vec2(0, e2))));
    float sh = 1.0, q = .03; for (int i = 0; i < 40 && q < 9.0; i++) { vec3 s = p + sun * q; if (s.y > 6.8) break; float g = s.y - hf(s.xz); sh = min(sh, 18.0 * g / q + .15); if (sh < .01) break; q += clamp(g * .6, .03, .6); } sh = ss(0.0, 1.0, sh);
    float ao = clamp(1.0 - 1.6 * (tx(p.xz).b - p.y), .28, 1.15), spec = 0.0; vec3 alb;
    if (kind < .5) { float rp = sin((p.x * 1.2 + .8 * fbm(p.xz * 2.0, 3)) * 70.0) * (1.0 - ss(2.0, 9.0, t)); n = normalize(n + vec3(rp * .05, 0, 0)); alb = mix(lin(0xE08A4Cu), lin(0xF6B27Au), fbm(p.xz * .7, 4)); }
    else if (kind > 3.5 && kind < 4.5) { // canyon: bands of rock, sand on the flat parts
        float w = p.y + .10 * fbm(p.xz * 1.1, 4), b = ns(vec2(w * 7.0, 3.0)) * .6 + ns(vec2(w * 19.0, 8.0)) * .4, gr = fbm(vec2(p.x * 8.0 + p.z * 5.0, p.y * 3.0), 5);
        alb = mix(lin(0x9A3B1Eu), lin(0xD9743Au), b); alb = mix(alb, lin(0xF0B98Au), ss(.62, .82, ns(vec2(w * 4.3 + 2.0, 1.0)))); alb *= .72 + .55 * gr;
        float fl = ss(.80, .95, mn.y); alb = mix(alb, mix(lin(0xC9713Eu), lin(0xE8A06Cu), fbm(p.xz * 2.0, 4)), fl); alb = mix(alb, lin(0x55602Fu), fl * ss(.60, .72, fbm(p.xz * 9.0, 3)) * (1.0 - ss(1.2, 2.2, p.y)) * .8); }
    else if (kind > 4.5 && kind < 5.5) { // islands: sand by the water, trees above it, rock where it is steep
        float gr = fbm(p.xz * 11.0, 4), sa = 1.0 - ss(1.17, 1.27, p.y + .06 * (gr - .5)); alb = mix(lin(0x17391Au), lin(0x4C7030u), fbm(p.xz * 5.0, 4) * .7 + gr * .4 - .05);
        alb = mix(mix(lin(0x5A5048u), lin(0x9A8C7Cu), fbm(vec2(p.x * 6.0 + p.z * 6.0, p.y * 12.0), 4)), alb, ss(.52, .70, mn.y)); alb = mix(alb, lin(0xF3DDB2u), sa); alb *= mix(1.0, .72, sa * (1.0 - ss(1.05, 1.09, p.y))); }
    else if (kind > 5.5 && kind < 6.5) { // hills: meadows, woods, and flowers close by
        float gr = fbm(p.xz * 13.0, 4), wd = tx(p.xz).a; alb = mix(lin(0x35591Eu), lin(0x7C8F34u), fbm(p.xz * .8, 4) * .8 + gr * .35 - .1); alb = mix(alb, lin(0xB89A4Au), ss(.54, .74, fbm(p.xz * .45 + 7.0, 4)) * .55);
        alb = mix(alb, mix(lin(0x12281Au), lin(0x2C4720u), gr), ss(.06, .30, wd)); float fw = hsh(int(floor(p.x * 70.0)), int(floor(p.z * 70.0))); if (t < 6.0 && wd < .05 && fw > .93) alb = mix(alb, fw > .965 ? vec3(.85, .32, .10) : vec3(.88, .78, .85), 1.0 - ss(2.0, 6.0, t)); }
    else if (kind > 6.5) { alb = mix(vec3(.13, .128, .125), vec3(.30, .295, .29), fbm(p.xz * 1.1, 5) * .6 + fbm(p.xz * 14.0, 4) * .45); n = normalize(n + .10 * vec3(fbm(p.xz * 26.0, 3) - .45, 0, fbm(p.xz * 26.0 + 9.0, 3) - .45)); }
    else { float gr = fbm(vec2(p.x * 9.0, p.z * 9.0 + p.y * 14.0), 5), st = fbm(vec2(p.x * 1.5, p.y * 9.0 + p.z * 1.5), 4); bool vo = kind > 1.5 && kind < 2.5;
        vec3 rock = vo ? mix(lin(0x2A2424u), lin(0x6B5148u), gr * .6 + st * .5 - .1) : mix(lin(0x3E3A3Cu), lin(0x8A7F7Au), gr * .7 + st * .45 - .1);
        float line = snow + 1.2 * (fbm(p.xz * 1.3, 4) - .5), sn = ss(line - .35, line + .35, p.y) * ss(.50, .62, mn.y * .75 + n.y * .25 + .10 * (gr - .5) + .07 * clamp(p.y - line, 0.0, 2.0)); if (vo) sn = 0.0;
        alb = mix(rock, vec3(.86, .89, .94), sn); spec = sn * .25;
        if (!vo) { float g = (1.0 - ss(.5, 1.5, p.y + .7 * (gr - .5))) * ss(.62, .82, n.y); alb = mix(alb, mix(lin(0x1E2A1Cu), lin(0x46502Cu), gr), g * (1.0 - sn)); } }
    float nl = max(0.0, dot(n, sun)), bnc = max(0.0, dot(n, normalize(vec3(-sun.x, .15, -sun.z))));
    vec3 c = alb * (sunc * (nl * sh * 1.25) + amb * ((.5 + .5 * n.y) * ao) + hor * (.16 * bnc * ao)) + sunc * (spec * pow(max(0.0, dot(n, normalize(sun - d))), 40.0) * sh);
    if (kind > 1.5 && kind < 2.5) { float r = length(p.xz), k = (1.0 - ss(.28, .60, r)) * (.35 + 1.2 * ridg(p.xz * 5.0, 4)), fl = tx(p.xz).a, ch = ss(.12, .85, fl) * (.45 + .8 * ridg(p.xz * 7.0, 4)), em = max(k, ch); c += vec3(1, .2, .03) * (.35 * ss(0.0, .25, fl)); c += mix(vec3(1.3, .16, .015), vec3(3.4, 1.25, .22), ss(.45, 1.1, em)) * (em * 2.0) + vec3(1, .22, .04) * (.5 * exp(-r * 1.5) * max(0.0, 1.0 - p.y / 5.0)); }
    return c;
}
vec3 miss(vec3 d) { vec3 c = sky(d, false); c = mix(c, mix(hor, fog, .3), 1.0 - ss(-.06, .01, d.y)); return mix(c, fog, cl(m.x * 1.7) * exp(-max(0.0, d.y) * 9.0) * .75); }
vec3 scene(vec3 o, vec3 d) {
    float t = .02, water = (kind > .5 && kind < 1.5) || (kind > 2.5 && kind < 3.5) || (kind > 4.5 && kind < 5.5) ? 1.05 : -100.0, tw = 1e9; if (d.y < 0.0 && o.y > water && water > 0.0) tw = (o.y - water) / -d.y;
    if (march(o, d, t, min(tw, 40.0), 230)) return fogit(shade(o + d * t, d, t), o, d, t);
    if (tw < 900.0) { vec3 p = o + d * tw; vec3 n = normalize(vec3(.024 * (fbm(vec2(p.x * 5.0, p.z * 22.0), 3) - .5), 1.0, .06 * (fbm(vec2(p.x * 3.0 + 9.0, p.z * 26.0), 4) - .47))), r = reflect(d, n); r.y = abs(r.y); float fr = .10 + .9 * pow(1.0 - max(0.0, -dot(d, n)), 5.0), t2 = .02; vec3 o2 = p + vec3(0, .002, 0);
        vec3 c = march(o2, r, t2, 40.0, 130) ? fogit(shade(o2 + r * t2, r, t2), o2, r, t2) : miss(r); c = c * (.35 + .6 * fr) + amb * .025;
        if (kind > 4.5) { float dp = abs(p.x) < EXT && abs(p.z) < EXT ? water - hf(p.xz) : 3.0; vec3 w = mix(vec3(.10, .52, .46), vec3(.012, .085, .19), ss(.02, .75, dp)); w = mix(vec3(.62, .60, .44), w, ss(-.01, .12, dp)); float li = max(.0, sun.y); // the sea shows its floor near the beach
            float fo = (1.0 - ss(.0, .035, dp + .02 * (fbm(p.xz * 12.0, 3) - .5))) * .7; c = c * (fr * 1.1 + .05) + w * (sunc * (.30 + .5 * li) * .55 + amb * .8) + vec3(fo) * (sunc * .25 + amb * .6) + sunc * (.8 * pow(max(0.0, dot(r, sun)), 700.0) + .10 * pow(max(0.0, dot(r, sun)), 60.0)); } return mix(fogit(c, o, d, min(tw, 40.0) * .35), fog * .55 + hor * .45, ss(18.0, 120.0, tw) * .85); }
    return miss(d);
}
vec3 aces(vec3 x) { x *= .8; return clamp((x * (2.51 * x + .03)) / (x * (2.43 * x + .59) + .14), 0.0, 1.0); }
void main() {
    vec2 uv = qt_TexCoord0;
    vec3 f = normalize(ta - ro), r = normalize(cross(vec3(0, 1, 0), f)), u = cross(f, r); float x = (uv.x * 2.0 - 1.0) * aspect, y = 1.0 - uv.y * 2.0; vec3 d = normalize(f * fov + r * x + u * y), k = scene(ro, d);
    if (kind > 1.5 && kind < 2.5) { vec3 q = ro + d * (-ro.z / d.z); float hh = q.y - 4.0; // smoke
        if (hh > -.3) { float cx = -.1 + .30 * hh + .25 * sin(hh * 1.3), X = (q.x - cx) / (.42 + .42 * max(0.0, hh)), n = fbm(vec2(q.x * 1.6 - hh * .3, q.y * 1.4), 7), a = exp(-X * X * 1.6) * ss(.30, .62, n + .18 * exp(-X * X)) * ss(-.3, .15, hh) * (1.0 - ss(.8, 3.6, hh)); vec3 sm = vec3(.05, .04, .06) + vec3(1.6, .38, .07) * (exp(-max(0.0, hh) * 1.7) * (.4 + .8 * n)) + (sunc * .22 + amb * .7) * ss(.3, .8, n); k = mix(k, sm, a * .9); }
        k += vec3(1.0, .24, .04) * (.42 * exp(-length(q.xy - vec2(-.1, 4.1)) * 1.25)); }
    fragColor = vec4(pow(aces(k * m.y), vec3(1.0 / 2.2)), 1.0) * qt_Opacity;
}
