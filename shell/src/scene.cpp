// SPDX-License-Identifier: GPL-3.0-only
// kera-scene: draws a 3D wallpaper for this very moment. It works out where the sun and the moon really are, draws the
// lock screen and desktop views on the graphics chip at low priority, saves them and exits, so nothing stays in memory.
//   kera-scene <scene> <out dir> <width> <height> <latitude> <longitude> [unix time]
//   kera-scene --slot <scene> <hour 0..24> <view 0|1> <width> <height> <out file>    fixed light, for the stills
//   kera-scene --looks                                                              light and cameras as JavaScript
#include <EGL/egl.h>
#include <EGL/eglext.h>
#include <GLES3/gl31.h>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFloat16>
#include <QImage>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <cmath>
#include <cstdio>
#include <unistd.h>
#include <vector>
#include "terrain.h"
typedef float F;
struct V { F x, y, z; V(F a = 0) : x(a), y(a), z(a) {} V(F a, F b, F c) : x(a), y(b), z(c) {} };
static V operator+(V a, V b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; }
static V operator*(V a, V b) { return {a.x * b.x, a.y * b.y, a.z * b.z}; }
static V operator*(V a, F b) { return {a.x * b, a.y * b, a.z * b}; }
static F cl(F x, F a = 0, F b = 1) { return x < a ? a : x > b ? b : x; }
static F mix(F a, F b, F t) { return a + (b - a) * t; }
static V mix(V a, V b, F t) { return {mix(a.x, b.x, t), mix(a.y, b.y, t), mix(a.z, b.z, t)}; }
static F ss(F a, F b, F x) { F t = cl((x - a) / (b - a)); return t * t * (3 - 2 * t); }
static V hex(unsigned c) { auto g = [](F v) { return powf(v / 255, 2.2f); }; return {g((c >> 16) & 255), g((c >> 8) & 255), g(c & 255)}; }
static const double R = M_PI / 180;

// ---- the scenes. "heading" is the compass direction the camera looks in.
struct Scene { const char *id; int kind; F heading; V a, b, ta, tb; F fa, fb, up; };
static const Scene SCENES[] = {
    {"desert", 0, 245, {-4.35f, 1.62f, -5.9f}, {-3.f, 3.f, -11}, {-3.05f, 1.35f, -2.4f}, {.5f, .9f, 0}, 1.25f, 1.7f, .35f},
    {"mountain", 1, 115, {-1.7f, 5.35f, -3.3f}, {-.5f, 1.34f, -11.4f}, {-.75f, 4.95f, 0}, {-.1f, 2.15f, 0}, 1.15f, 1.55f, .54f},
    {"volcano", 2, 285, {1.9f, 5.5f, -3.1f}, {1.2f, 3.6f, -9.2f}, {-.05f, 3.95f, 0}, {-.1f, 2.75f, 0}, 1.05f, 1.6f, .3f},
    {"aurora", 3, 0, {-1.7f, 5.35f, -3.3f}, {-.5f, 1.34f, -11.4f}, {-.75f, 4.95f, 0}, {-.1f, 2.15f, 0}, 1.15f, 1.55f, .54f},
    {"canyon", 4, 235, {.4f, 3.2f, -7.2f}, {.2f, 4.9f, -11.8f}, {.0f, 2.5f, -2.f}, {.2f, 1.9f, 0}, 1.2f, 1.5f, .4f},
    {"islands", 5, 265, {2.3f, 1.62f, -8.9f}, {-.2f, 3.3f, -12.4f}, {.7f, 1.85f, 0}, {.4f, 1.0f, 0}, 1.25f, 1.6f, .4f},
    {"hills", 6, 125, {-1.6f, 2.5f, -7.5f}, {-.4f, 3.6f, -12.4f}, {-.2f, 1.9f, -2.f}, {.2f, 1.6f, 0}, 1.25f, 1.6f, .35f},
    {"moon", 7, 200, {-1.6f, 2.55f, -7.6f}, {-.6f, 2.5f, -12.2f}, {.6f, 2.7f, 0}, {.2f, 1.75f, 0}, 1.2f, 1.5f, .3f},
};
static const Scene *find(const QString &n) { for (auto &s : SCENES) if (n == s.id) return &s; return nullptr; }

// ---- where the sun and the moon are: azimuth from north and height, in degrees (good to a fraction of a degree)
struct Sky { double saz, sel, maz, mel, lit; int still = 0; }; // still: 1 before noon, 2 after, for the ready-made pictures
static double nrm(double x) { return x - 360 * floor(x / 360); }
static void horizon(double ra, double dec, double lst, double lat, double &az, double &el)
{
    const double h = (lst - ra) * R, d = dec * R, l = lat * R;
    el = asin(sin(l) * sin(d) + cos(l) * cos(d) * cos(h)) / R;
    az = nrm(atan2(-sin(h) * cos(d), sin(d) * cos(l) - cos(d) * cos(h) * sin(l)) / R);
}
static Sky skyAt(double t, double lat, double lon)
{
    const double d = t / 86400 + 2440587.5 - 2451545.0, ob = (23.439 - 4e-7 * d) * R, lst = nrm(280.46061837 + 360.98564736629 * d + lon);
    const double g = nrm(357.529 + 0.98560028 * d) * R, sl = (nrm(280.459 + 0.98564736 * d) + 1.915 * sin(g) + 0.020 * sin(2 * g)) * R;
    Sky s{};
    horizon(nrm(atan2(cos(ob) * sin(sl), cos(sl)) / R), asin(sin(ob) * sin(sl)) / R, lst, lat, s.saz, s.sel);
    const double L0 = 218.316 + 13.176396 * d, M = (134.963 + 13.064993 * d) * R, Fm = (93.272 + 13.229350 * d) * R, D = (297.850 + 12.190749 * d) * R;
    const double ml = (L0 + 6.289 * sin(M) + 1.274 * sin(2 * D - M) + 0.658 * sin(2 * D) - 0.186 * sin(g)) * R, mb = 5.128 * sin(Fm) * R;
    const double ra = atan2(sin(ml) * cos(ob) - tan(mb) * sin(ob), cos(ml)) / R, de = asin(sin(mb) * cos(ob) + cos(mb) * sin(ob) * sin(ml)) / R;
    horizon(nrm(ra), de, lst, lat, s.maz, s.mel);
    s.mel -= 0.95 * cos(s.mel * R); // the moon is close enough for our place on Earth to matter
    s.lit = (1 - cos(ml - sl) * cos(mb)) / 2;
    return s;
}
static V dir(double az, double el, F heading) { const double r = (az - heading) * R, e = el * R; return V(sin(r) * cos(e), sin(e), cos(r) * cos(e)); }

// ---- light
struct Look { V sun, sunc, zen, hor, amb, fog; F fogd, exp, stars, snow, glow; V sd, md; F lit, disc; };
struct Key { F el; unsigned zen, hor, fog; V sun, amb; F fogd; };
static Look look(const Scene &sc, const Sky &s)
{
    static const Key A[] = {{-13, 0x0B1330, 0x24365F, 0x1C2C50, V(0), V(.045f, .07f, .15f), .060f}, {-4, 0x22305F, 0xB0708A, 0x5A4C74, V(1.2f, .5f, .5f), V(.11f, .13f, .26f), .080f}, {3, 0x46609E, 0xF2A48F, 0xB4869C, V(3.4f, 1.40f, .85f), V(.24f, .30f, .52f), .085f}, {14, 0x3A74BC, 0xF0CDB4, 0xB9B4C6, V(3.3f, 2.25f, 1.55f), V(.33f, .44f, .70f), .065f}, {34, 0x1F62B8, 0xA9CDEB, 0xA9C6E2, V(2.6f, 2.45f, 2.2f), V(.36f, .50f, .78f), .045f}};
    static const Key P[] = {{-13, 0x0B1330, 0x24365F, 0x1C2C50, V(0), V(.045f, .07f, .15f), .060f}, {-4, 0x24265A, 0xB86A52, 0x57405C, V(1.5f, .4f, .2f), V(.12f, .12f, .25f), .080f}, {3, 0x3F2F70, 0xFF8A4A, 0xB4583F, V(4.0f, 1.35f, .45f), V(.29f, .22f, .42f), .085f}, {14, 0x4A6FB4, 0xFFC68E, 0xD8A68C, V(3.7f, 2.10f, 1.10f), V(.34f, .38f, .60f), .060f}, {34, 0x1F62B8, 0xA9CDEB, 0xA9C6E2, V(2.6f, 2.45f, 2.2f), V(.36f, .50f, .78f), .045f}};
    const F el = s.sel; const Key *K = (s.still ? s.still == 1 : s.saz < 180) ? A : P; int i = 0; while (i < 3 && el > K[i + 1].el) i++;
    F t = ss(K[i].el, K[i + 1].el, el); if (el > 34) { i = 3; t = 1; } if (el < -13) { i = 0; t = 0; }
    Look l; l.sd = dir(s.saz, s.sel, sc.heading); l.md = dir(s.maz, s.mel, sc.heading); l.lit = s.lit; l.disc = 1;
    const F su = ss(-3, 3, el), dark = ss(-4, -10, el), moon = ss(-1, 7, s.mel) * powf(s.lit, .8f); const bool night = el < -3.5f, byMoon = moon > .22f;
    // at night the moon lights the scene; without one, a faint glow of the stars keeps the shapes visible
    l.sun = !night ? dir(s.saz, fmax(el, 1.5), sc.heading) : byMoon ? dir(s.maz, fmax(s.mel, 4.0), sc.heading) : V(-.6455f, .6157f, -.4520f);
    l.sunc = night ? V(.36f, .46f, .74f) * (dark * (s.still ? .95f : byMoon ? .35f + .75f * moon : .22f)) : mix(K[i].sun, K[i + 1].sun, t) * fmaxf(.08f, su);
    l.zen = mix(hex(K[i].zen), hex(K[i + 1].zen), t); l.hor = mix(hex(K[i].hor), hex(K[i + 1].hor), t); l.fog = mix(hex(K[i].fog), hex(K[i + 1].fog), t);
    l.amb = mix(K[i].amb, K[i + 1].amb, t); l.fogd = mix(K[i].fogd, K[i + 1].fogd, t); l.exp = mix(1.f, 1.25f, ss(0, -12, el)); l.stars = ss(-3, -11, el) * (1 - .35f * moon * dark);
    l.snow = 1.7f; l.glow = night ? .12f * dark * moon : mix(.5f, 1.f, ss(40, 8, el)) * fmaxf(.1f, su);
    if (night) { l.zen = l.zen * (1 + .5f * moon * dark); l.hor = l.hor * (1 + .35f * moon * dark); l.amb = l.amb * (.9f + .35f * moon); }
    const QByteArray n = sc.id;
    if (n == "mountain") l.fogd *= .75f;
    if (n == "desert" || n == "canyon") { l.snow = 99; l.fogd *= n == "canyon" ? .55f : .45f; l.hor = mix(l.hor, hex(0xFFD9AE), .35f * su); l.fog = mix(l.fog, hex(0xE9B287), (n == "canyon" ? .4f : .55f) * su); l.amb = l.amb * V(1.05f, .95f, .95f); l.exp *= mix(1.f, n == "canyon" ? .86f : .74f, ss(8, 34, el)); if (night && n == "desert") l.sunc = l.sunc * V(.5f, .58f, .76f); }
    if (n == "volcano") { l.snow = 9; l.fogd *= .8f; F q = ss(4, -8, el); l.amb = mix(l.amb, V(.06f, .06f, .12f), q); l.hor = mix(l.hor, hex(0x3A2338), q); l.zen = mix(l.zen, hex(0x090B1C), q); l.fog = mix(l.fog, hex(0x2A1826), q); }
    if (n == "aurora") { l.stars = 1; l.exp = 1.25f; l.zen = hex(0x0B1330); l.sun = V(-.6455f, .6157f, -.4520f); l.sunc = V(.34f, .44f, .72f); l.glow = 0; l.amb = V(.04f, .12f, .14f); l.hor = hex(0x143A4A); l.fog = hex(0x123440); l.fogd = .03f; l.disc = 0; }
    if (n == "islands") { l.snow = 99; l.fogd *= .5f; l.exp *= mix(1.f, .88f, ss(8, 34, el)); }
    if (n == "hills") { l.snow = 99; l.fogd *= 1.0f; l.exp *= mix(1.f, .9f, ss(8, 34, el)); }
    if (n == "moon") { // no air: black sky, hard light, and blue light from the Earth when the sun is down
        const F up = ss(-1.5f, 1.5f, el); l.snow = 99; l.fogd = 0; l.zen = l.hor = l.fog = V(.0007f, .0008f, .0014f); l.stars = mix(1.f, .55f, up); l.exp = mix(1.6f, .74f, up); l.glow = 0;
        l.sun = up > .02f ? dir(s.saz, fmax(el, 2.0), sc.heading) : V(.38f, .52f, .76f); l.sunc = mix(V(.16f, .24f, .42f), V(3.1f, 2.95f, 2.75f), up); l.amb = mix(V(.02f, .028f, .05f), V(.075f, .075f, .085f), up); l.lit = .5f; }
    return l;
}
static Sky slotSky(const Scene &c, F h) { Sky s{}; s.sel = 55 * sin(M_PI * (h - 6) / 12); s.saz = nrm(c.heading - 70 - (h - 6) / 12 * 220); s.mel = -30; s.still = h < 12 ? 1 : 2; return s; }

// ---- drawing
static const QByteArray load(const QString &f) { QFile q(f); return q.open(QIODevice::ReadOnly) ? q.readAll() : QByteArray(); }
struct Gl {
    EGLDisplay d; EGLContext c; GLuint pr = 0, tex = 0, ubo = 0; bool soft = false; const char *err = nullptr;
    bool open()
    {
        auto gp = reinterpret_cast<PFNEGLGETPLATFORMDISPLAYEXTPROC>(eglGetProcAddress("eglGetPlatformDisplayEXT"));
        d = gp ? gp(EGL_PLATFORM_SURFACELESS_MESA, EGL_DEFAULT_DISPLAY, nullptr) : EGL_NO_DISPLAY;
        if (d == EGL_NO_DISPLAY || !eglInitialize(d, nullptr, nullptr)) { err = "no graphics"; return false; }
        eglBindAPI(EGL_OPENGL_ES_API);
        const EGLint low[] = {EGL_CONTEXT_MAJOR_VERSION, 3, EGL_CONTEXT_MINOR_VERSION, 1, EGL_CONTEXT_PRIORITY_LEVEL_IMG, EGL_CONTEXT_PRIORITY_LOW_IMG, EGL_NONE}, any[] = {EGL_CONTEXT_MAJOR_VERSION, 3, EGL_CONTEXT_MINOR_VERSION, 1, EGL_NONE};
        c = eglCreateContext(d, EGL_NO_CONFIG_KHR, EGL_NO_CONTEXT, low); if (c == EGL_NO_CONTEXT) c = eglCreateContext(d, EGL_NO_CONFIG_KHR, EGL_NO_CONTEXT, any);
        if (c == EGL_NO_CONTEXT || !eglMakeCurrent(d, EGL_NO_SURFACE, EGL_NO_SURFACE, c)) { err = "graphics too old"; return false; }
        const QByteArray r = reinterpret_cast<const char *>(glGetString(GL_RENDERER)); soft = r.contains("llvmpipe") || r.contains("softpipe");
        return true;
    }
    bool shader()
    {
        const QByteArray vs = "#version 310 es\nlayout(location=0) out highp vec2 qt_TexCoord0; layout(location=0) uniform highp vec2 jit; void main(){ vec2 p = vec2(float((gl_VertexID<<1)&2), float(gl_VertexID&2)); qt_TexCoord0 = p + jit * 0.5; gl_Position = vec4(p*2.0-1.0, 0.0, 1.0); }";
        QByteArray fs = load(":/terrain.frag"); fs.replace("#version 440", "#version 310 es\nprecision highp float; precision highp int; precision highp sampler2D;");
        pr = glCreateProgram();
        for (auto [t, s] : {std::pair{GL_VERTEX_SHADER, vs}, std::pair{GL_FRAGMENT_SHADER, fs}}) { GLuint o = glCreateShader(t); const char *p = s; glShaderSource(o, 1, &p, nullptr); glCompileShader(o); GLint ok; glGetShaderiv(o, GL_COMPILE_STATUS, &ok); if (!ok) { char b[2000]; glGetShaderInfoLog(o, 2000, nullptr, b); fputs(b, stderr); err = "shader"; return false; } glAttachShader(pr, o); }
        glLinkProgram(pr); GLint ok; glGetProgramiv(pr, GL_LINK_STATUS, &ok); if (!ok) { err = "link"; return false; }
        glUseProgram(pr); glGenBuffers(1, &ubo); return true;
    }
    bool terrain(const QString &id)
    {
        TerrainProvider p; QSize s; const QImage h = p.requestImage(id, &s, QSize()); if (h.isNull()) { err = "scene files missing"; return false; }
        glGenTextures(1, &tex); glActiveTexture(GL_TEXTURE1); glBindTexture(GL_TEXTURE_2D, tex); glPixelStorei(GL_UNPACK_ROW_LENGTH, h.bytesPerLine() / 8);
        glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA16F, h.width(), h.height(), 0, GL_RGBA, GL_HALF_FLOAT, h.constBits());
        glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR); glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MAG_FILTER, GL_LINEAR); glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_S, GL_CLAMP_TO_EDGE); glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_WRAP_T, GL_CLAMP_TO_EDGE);
        return true;
    }
    QImage draw(const Scene &s, const Look &l, F k, int W, int H, int samples)
    {
        F u[64] = {}; auto v = [&](int o, V a, F w = 0) { u[o] = a.x; u[o + 1] = a.y; u[o + 2] = a.z; u[o + 3] = w; };
        u[0] = u[5] = u[10] = u[15] = 1; u[16] = 1; u[17] = s.kind; u[18] = mix(s.fa, s.fb, k); u[19] = F(W) / H;
        v(20, l.sun, l.snow); v(24, l.sunc); v(28, l.zen); v(32, l.hor); v(36, l.amb); v(40, l.fog);
        V ro = mix(s.a, s.b, k); ro.y += s.up * sinf(M_PI * k); v(44, ro); v(48, mix(s.ta, s.tb, k)); u[52] = l.fogd; u[53] = l.exp; u[54] = l.stars; u[55] = l.glow; v(56, l.sd, l.disc); v(60, l.md, l.lit);
        glBindBuffer(GL_UNIFORM_BUFFER, ubo); glBufferData(GL_UNIFORM_BUFFER, sizeof u, u, GL_STATIC_DRAW); glBindBufferBase(GL_UNIFORM_BUFFER, 0, ubo);
        GLuint fb, rb; glGenFramebuffers(1, &fb); glBindFramebuffer(GL_FRAMEBUFFER, fb); glGenRenderbuffers(1, &rb); glBindRenderbuffer(GL_RENDERBUFFER, rb); glRenderbufferStorage(GL_RENDERBUFFER, GL_RGBA8, W, H); glFramebufferRenderbuffer(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_RENDERBUFFER, rb);
        std::vector<quint16> sum(size_t(W) * H * 3, 0); std::vector<uchar> px(size_t(W) * H * 4); const int T = 96; glEnable(GL_SCISSOR_TEST);
        static const F J[4][2] = {{-.375f, -.125f}, {.125f, -.375f}, {.375f, .125f}, {-.125f, .375f}};
        for (int q = 0; q < samples; ++q) {
            // a shift of part of a pixel per pass smooths the edges
            const F jx = samples > 1 ? J[q % 4][0] / W * 2 : 0, jy = samples > 1 ? J[q % 4][1] / H * 2 : 0; glUniform2f(0, jx, jy);
            for (int y = 0; y < H; y += T) for (int x = 0; x < W; x += soft ? W : 480) { // small pieces, so the desktop never waits
                glViewport(0, 0, W, H); glScissor(x, y, soft ? W : 480, T); glDrawArrays(GL_TRIANGLES, 0, 3); glFinish(); if (!soft) usleep(3000); }
            glReadPixels(0, 0, W, H, GL_RGBA, GL_UNSIGNED_BYTE, px.data());
            for (size_t i = 0, n = size_t(W) * H; i < n; ++i) for (int c = 0; c < 3; ++c) sum[i * 3 + c] += px[i * 4 + c];
        }
        QImage o(W, H, QImage::Format_RGB888); unsigned rnd = 1; // a grain of noise hides colour steps in the sky
        for (int y = 0; y < H; ++y) { uchar *p = o.scanLine(y); const quint16 *a = &sum[size_t(y) * W * 3]; for (int x = 0; x < W * 3; ++x) { rnd = rnd * 1664525 + 1013904223; p[x] = uchar(qMin(255u, (a[x] * 256u / samples + (rnd >> 24)) >> 8)); } }
        glDeleteFramebuffers(1, &fb); glDeleteRenderbuffers(1, &rb); return o;
    }
};
static QJsonArray arr(V a) { return {a.x, a.y, a.z}; }
static QJsonObject json(const Look &l) { return {{"sun", arr(l.sun)}, {"sunc", arr(l.sunc)}, {"zen", arr(l.zen)}, {"hor", arr(l.hor)}, {"amb", arr(l.amb)}, {"fog", arr(l.fog)}, {"m", QJsonArray{l.fogd, l.exp, l.stars, l.glow}}, {"snow", l.snow}, {"sund", QJsonArray{l.sd.x, l.sd.y, l.sd.z, l.disc}}, {"moonv", QJsonArray{l.md.x, l.md.y, l.md.z, l.lit}}}; }
static int fail(const char *m, int c) { fprintf(stderr, "kera-scene: %s\n", m); return c; }

int main(int c, char **v)
{
    static const F SLOTS[] = {0, 5.55f, 6.15f, 6.6f, 7.6f, 9.6f, 12, 14.4f, 16.4f, 17.4f, 17.85f, 18.45f};
    const QString mode = QString::fromLocal8Bit(c > 1 ? v[1] : "");
    if (mode == "--looks") {
        QJsonObject lk, fl, kd; for (auto &s : SCENES) { QJsonArray a; for (F h : SLOTS) a << json(look(s, slotSky(s, h))); lk[s.id] = a; kd[s.id] = s.kind; fl[s.id] = QJsonObject{{"a", arr(s.a)}, {"b", arr(s.b)}, {"ta", arr(s.ta)}, {"tb", arr(s.tb)}, {"fa", s.fa}, {"fb", s.fb}, {"up", s.up}}; }
        QJsonArray sl; for (F h : SLOTS) sl << qRound(h * 100) / 100.0; auto js = [](auto x) { return QJsonDocument(x).toJson(QJsonDocument::Compact); };
        printf("// Made by kera-scene --looks: the light at each hour, and the camera flights.\n.pragma library\nvar slots = %s;\nvar kinds = %s;\nvar looks = %s;\nvar fly = %s;\n", js(sl).constData(), js(kd).constData(), js(lk).constData(), js(fl).constData()); return 0; }
    const bool slot = mode == "--slot"; if (c < 7) return fail("see the top of scene.cpp", 2);
    const Scene *s = find(QString::fromLocal8Bit(v[slot ? 2 : 1])); if (!s) return fail("no such scene", 2);
    Gl g; if (!g.open()) return fail(g.err, 3);
    if (g.soft && !slot && !getenv("KERA_SOFT")) return fail("no graphics chip", 3); // the shell keeps the ready-made pictures
    if (!g.shader() || !g.terrain(s->id)) return fail(g.err, 4);
    if (slot) { const QImage o = g.draw(*s, look(*s, slotSky(*s, atof(v[3]))), atof(v[4]), atoi(v[5]), atoi(v[6]), getenv("SS") ? atoi(getenv("SS")) : 4); return o.save(QString::fromLocal8Bit(v[7]), nullptr, 92) ? 0 : 5; }
    const QString dir = QString::fromLocal8Bit(v[2]); QDir().mkpath(dir); const int W = qBound(640, atoi(v[3]), 3840), H = qBound(400, atoi(v[4]), 2400);
    const double lat = qBound(-89.0, atof(v[5]), 89.0), lon = atof(v[6]); const qint64 now = c > 7 ? atoll(v[7]) : QDateTime::currentSecsSinceEpoch();
    const Sky sk = skyAt(now, lat, lon); const Look l = look(*s, sk); QJsonObject o{{"scene", s->id}, {"time", now}, {"look", json(l)}, {"sun", sk.sel}, {"moon", sk.mel}, {"lit", sk.lit}}; const QString tag = QString::number(QDateTime::currentSecsSinceEpoch());
    for (int view : {1, 0}) {
        const QImage p = g.draw(*s, l, view, W, H, 4); const QString f = dir + "/" + s->id + "-" + QString::number(view) + "-" + tag + ".jpg"; if (!p.save(f, "JPG", 93)) return fail("couldn't save", 5); o[view ? "desk" : "lock"] = f;
        if (view) { quint64 a = 0; int n = 0; for (int y = H * 92 / 100; y < H; y += 4) { const uchar *q = p.constScanLine(y); for (int x = 0; x < W; x += 4, ++n) a += q[x * 3] * 54 + q[x * 3 + 1] * 183 + q[x * 3 + 2] * 19; } o["tone"] = a / 256.0 / n > 150 ? "light" : "dark"; } }
    QFile j(dir + "/now.json.new"); if (!j.open(QIODevice::WriteOnly)) return 5; j.write(QJsonDocument(o).toJson()); j.close(); rename((dir + "/now.json.new").toLocal8Bit(), (dir + "/now.json").toLocal8Bit());
    // keep this picture and the one before it
    QMap<QString, QStringList> old; for (const auto &f : QDir(dir).entryList({"*.jpg"}, QDir::Files, QDir::Name)) old[f.section('-', -1)] << f; while (old.size() > 2) { for (const auto &f : old.first()) QFile::remove(dir + "/" + f); old.erase(old.begin()); }
    puts((dir + "/now.json").toLocal8Bit()); return 0;
}
