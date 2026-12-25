/*
    KeraOS glass, made from the blur effect of KWin 6.7.
    SPDX-FileCopyrightText: 2010 Fredrik Höglund <fredrik@kde.org>
    SPDX-FileCopyrightText: 2011 Philipp Knechtges <philipp-dev@knechtges.com>
    SPDX-FileCopyrightText: 2018 Alex Nemeth <alex.nemeth329@gmail.com>
    SPDX-FileCopyrightText: 2026 Kera Technologies
    SPDX-License-Identifier: GPL-2.0-or-later

    What differs from KWin's own blur: rounded panels are recognised in the region an app asks for and drawn with smooth
    corners, a curved edge and a lit rim. The buffers are sized in steps, so a panel that grows or moves keeps them instead
    of starting from an empty one in every frame.
*/
#include "glass.h"
#include "core/rendertarget.h"
#include "core/renderviewport.h"
#include "effect/effecthandler.h"
#include "scene/backgroundeffectitem.h"
#include "scene/windowitem.h"
#include "wayland/backgroundeffect_v1.h"
#include "wayland/surface.h"
#include "wayland_server.h"
#include "window.h"
#if KWIN_BUILD_X11
#include "utils/xcbutils.h"
#include "x11window.h"
#endif
#include <KConfigGroup>
#include <KDecoration3/Decoration>
#include <QTimer>
#include <QWindow>
#include <cmath>
static void initShaders() { Q_INIT_RESOURCE(glass); }
namespace KWin
{
static QMatrix4x4 colorTransformMatrix(qreal saturation, qreal contrast)
{
    QMatrix4x4 saturationMatrix;
    QMatrix4x4 contrastMatrix;

    if (!qFuzzyCompare(saturation, 1.0)) {
        const qreal rval = (1.0 - saturation) * 0.2126;
        const qreal gval = (1.0 - saturation) * 0.7152;
        const qreal bval = (1.0 - saturation) * 0.0722;

        saturationMatrix = QMatrix4x4(rval + saturation, rval, rval, 0.0,
                                      gval, gval + saturation, gval, 0.0,
                                      bval, bval, bval + saturation, 0.0,
                                      0.0, 0.0, 0.0, 1.0);
    }

    if (!qFuzzyCompare(contrast, 1.0)) {
        const float transl = (1.0 - contrast) / 2.0;

        contrastMatrix = QMatrix4x4(contrast, 0.0, 0.0, 0.0,
                                    0.0, contrast, 0.0, 0.0,
                                    0.0, 0.0, contrast, 0.0,
                                    transl, transl, transl, 1.0);
    }

    return contrastMatrix * saturationMatrix;
}


static bool decoHasBlur(const EffectWindow *w) { return w->decoration() && !w->decoration()->blurRegion().isNull(); }
static RegionF decoRegion(const EffectWindow *w) { return (RegionF(w->decoration()->rect()) - w->contentsRect()).intersected(RegionF(w->decoration()->blurRegion())); }

// KeraOS sends every panel as rows cut to a rounded rectangle, which any blur effect understands. Put them back together:
// rows that touch belong to one panel, and the number of rows before the full width is reached is the corner radius.
static void findPanels(const RegionF &region, QList<GlassPanel> &panels, RegionF &rest)
{
    panels.clear(); rest = RegionF();
    const auto rs = region.rects(); const int n = rs.size();
    if (n > 4000) { rest = region; return; }
    QList<int> up(n); for (int i = 0; i < n; ++i) up[i] = i;
    auto root = [&up](int i) { while (up[i] != i) i = up[i] = up[up[i]]; return i; };
    QHash<int, QList<int>> tops; // rows by where they start
    for (int i = 0; i < n; ++i) tops[qRound(rs[i].top())] << i;
    for (int i = 0; i < n; ++i) for (int j : tops.value(qRound(rs[i].bottom()))) if (rs[j].left() < rs[i].right() && rs[i].left() < rs[j].right()) up[root(j)] = root(i);
    QHash<int, QList<int>> groups; for (int i = 0; i < n; ++i) groups[root(i)] << i;
    for (const auto &g : groups) {
        RectF b = rs[g[0]]; qreal area = 0; for (int i : g) { b = b.united(rs[i]); area += rs[i].width() * rs[i].height(); }
        qreal full = b.bottom(); for (int i : g) if (rs[i].width() >= b.width() - 0.5) full = std::min(full, rs[i].top());
        const qreal r = std::clamp(full - b.top(), 0.0, std::min(b.width(), b.height()) / 2);
        if (std::abs(area - (b.width() * b.height() - (4 - M_PI) * r * r)) <= b.width() * b.height() * 0.03 + 4 * r) panels << GlassPanel{b, r};
        else for (int i : g) rest += rs[i];
    }
}

bool KeraGlass::load(Pass &p, const char *vert, const char *frag)
{
    p.shader = ShaderManager::instance()->generateShaderFromFile(ShaderTrait::MapTexture, QString(":/kera/glass/") + vert, QString(":/kera/glass/") + frag);
    if (!p.shader) return false;
    p.mvp = p.shader->uniformLocation("modelViewProjectionMatrix"); p.offset = p.shader->uniformLocation("offset"); p.halfpixel = p.shader->uniformLocation("halfpixel");
    return true;
}
KeraGlass::KeraGlass()
{
    initShaders();
    if (!load(m_down, "pass.vert", "downsample.frag") || !load(m_up, "pass.vert", "upsample.frag") || !load(m_glass, "glass.vert", "glass.frag")) { qWarning("kera_glass: the shaders didn't compile, using KWin's blur"); QTimer::singleShot(0, effects, [] { effects->loadEffect(QStringLiteral("blur")); }); return; }
    auto *s = m_glass.shader.get();
    m_color = s->uniformLocation("colorMatrix"); m_pixel = s->uniformLocation("pixel"); m_box = s->uniformLocation("box"); m_radius = s->uniformLocation("radius"); m_lens = s->uniformLocation("lens"); m_opacity = s->uniformLocation("opacity");
    reconfigure(ReconfigureAll);
#if KWIN_BUILD_X11
    auto atom = [this] { m_atom = effects->xcbConnection() ? effects->announceSupportProperty(QByteArrayLiteral("_KDE_NET_WM_BLUR_BEHIND_REGION"), this) : 0; };
    atom();
    connect(effects, &EffectsHandler::xcbConnectionChanged, this, atom);
    connect(effects, &EffectsHandler::propertyNotify, this, [this](EffectWindow *w, long a) { if (w && a == m_atom && m_atom) update(w); });
#endif
    waylandServer()->backgroundEffectManager()->addBlurCapability();
    connect(effects, &EffectsHandler::windowAdded, this, &KeraGlass::added);
    connect(effects, &EffectsHandler::windowDeleted, this, &KeraGlass::removed);
    connect(effects, &EffectsHandler::viewRemoved, this, [this](RenderView *v) { effects->makeOpenGLContextCurrent(); for (auto &[w, d] : m_windows) d.render.erase(v); });
    for (auto *w : effects->stackingOrder()) added(w);
    m_valid = true;
}
KeraGlass::~KeraGlass() { if (m_valid) waylandServer()->backgroundEffectManager()->removeBlurCapability(); }
bool KeraGlass::supported() // without a real graphics chip panels are solid, as before
{
    const auto c = effects->openglContext(); return effects->isOpenGLCompositing() && c && (!c->isSoftwareRenderer() || qEnvironmentVariableIsSet("KERA_GLASS_SOFT"));
}

void KeraGlass::reconfigure(ReconfigureFlags)
{
    effects->config()->reparseConfiguration();
    const KConfigGroup g = effects->config()->group("Effect-kera_glass");
    m_liquid = g.readEntry("Style", "frosted") == QLatin1String("liquid");
    const int strength = std::clamp(g.readEntry("Strength", m_liquid ? 4 : 10), 1, 15);
    // how often the picture is halved, and how far each pass reaches
    static const struct { int steps; float spread; int expand; } T[] = {{1, 2, 10}, {2, 2.5, 20}, {2, 3, 20}, {3, 2.4, 50}, {3, 2.8, 50}, {3, 3.2, 50}, {3, 3.6, 50}, {3, 4, 50}, {3, 4.5, 50}, {3, 5, 50}, {4, 3.4, 150}, {4, 4.2, 150}, {4, 5, 150}, {4, 6, 150}, {4, 7.5, 150}};
    const auto &t = T[strength - 1]; m_steps = t.steps; m_spread = t.spread; m_expand = t.expand;
    m_colors = colorTransformMatrix(m_liquid ? 1.35 : 1.45, 1.0);
    for (auto &[w, d] : m_windows) d.item->setPixelsToExpandRepaintsBelowOpaqueRegions(m_expand);
    effects->addRepaintFull();
}

// The area to capture, in steps of 64 pixels.
static RectF snapped(const RectF &r) { const qreal k = 64, x = std::floor(r.left() / k) * k, y = std::floor(r.top() / k) * k; return RectF(x, y, std::ceil(r.right() / k) * k - x, std::ceil(r.bottom() / k) * k - y); }

void KeraGlass::update(EffectWindow *w)
{
    std::optional<RegionF> content, frame;
#if KWIN_BUILD_X11
    if (m_atom != XCB_ATOM_NONE) {
        if (const auto x11Window = qobject_cast<X11Window *>(w->window())) {
            Xcb::Property wmBlurRegionProperty(false, x11Window->window(), m_atom, XCB_ATOM_CARDINAL, 0, 32768);
            if (const auto cardinals = wmBlurRegionProperty.array<uint32_t>()) {
                if (cardinals->size() == 0 || cardinals->size() == 1) {
                    // It means blur background behind whole window.
                    content = RegionF();
                } else if (cardinals->size() % 4 == 0) {
                    RegionF region;
                    for (uint i = 0; i < cardinals->size();) {
                        const int x = (*cardinals)[i++];
                        const int y = (*cardinals)[i++];
                        const int w = (*cardinals)[i++];
                        const int h = (*cardinals)[i++];
                        region += Xcb::fromXNative(Rect(x, y, w, h));
                    }
                    content = region;
                }
            }
        }
    }
#endif

    if (SurfaceInterface *surface = w->surface()) {
        if (!surface->blurRegion().isEmpty()) {
            content = surface->blurRegion();
        }
    }

    if (auto internal = w->internalWindow()) {
        const auto property = internal->property("kwin_blur");
        if (property.isValid()) {
            content = property.value<RegionF>();
        }
    }

    if (w->decorationHasAlpha() && decoHasBlur(w)) {
        frame = decoRegion(w);
    }


    if (!content && !frame) { if (auto it = m_windows.find(w); it != m_windows.end()) { effects->makeOpenGLContextCurrent(); m_windows.erase(it); } return; }
    GlassWindow &d = m_windows[w];
    d.content = content; d.frame = frame; 
    d.ours = w->window() && w->window()->inherits("KWin::LayerShellV1Window"); // the shell's panels are layer surfaces
    if (!d.item) d.item = std::make_unique<BackgroundEffectItem>(w->windowItem());
    d.item->setPixelsToExpandRepaintsBelowOpaqueRegions(m_expand);
    RegionF region; // an empty region from an app means its whole window
    if (content) region = content->isEmpty() ? RegionF(w->contentsRect()) : content->translated(w->contentsRect().topLeft()) & w->contentsRect();
    if (frame) region += *frame;
    findPanels(region, d.panels, d.rest);
    d.item->setEffectBoundingRect(snapped(region.boundingRect()));
}
void KeraGlass::added(EffectWindow *w)
{
    if (auto *s = w->surface()) m_links[w] = connect(s, &SurfaceInterface::blurChanged, this, [this, w] { update(w); });
    if (auto *i = w->internalWindow()) i->installEventFilter(this);
    decoration(w);
    connect(w, &EffectWindow::windowDecorationChanged, this, [this, w] { decoration(w); update(w); });
    connect(w, &EffectWindow::windowFrameGeometryChanged, this, [this, w](EffectWindow *, const RectF &old) { if (m_windows.contains(w) && old.size() != w->frameGeometry().size()) update(w); });
    update(w);
}
void KeraGlass::removed(EffectWindow *w)
{
    if (auto it = m_windows.find(w); it != m_windows.end()) { effects->makeOpenGLContextCurrent(); m_windows.erase(it); }
    if (auto it = m_links.find(w); it != m_links.end()) { disconnect(*it); m_links.erase(it); }
}
void KeraGlass::decoration(EffectWindow *w) { if (w->decoration()) connect(w->decoration(), &KDecoration3::Decoration::blurRegionChanged, this, [this, w] { update(w); }); }
bool KeraGlass::eventFilter(QObject *o, QEvent *e)
{
    if (auto *i = qobject_cast<QWindow *>(o); i && e->type() == QEvent::DynamicPropertyChange && static_cast<QDynamicPropertyChangeEvent *>(e)->propertyName() == "kwin_blur") if (auto *w = effects->findWindow(i)) update(w);
    return false;
}
void KeraGlass::prePaintScreen(ScreenPrePaintData &data) { m_view = data.view; effects->prePaintScreen(data); }
bool KeraGlass::isActive() const { return m_valid && !effects->isScreenLocked() && !m_windows.empty(); }
void KeraGlass::drawWindow(const RenderTarget &t, const RenderViewport &v, EffectWindow *w, int mask, const Region &r, WindowPaintData &data) { paint(t, v, w, mask, r, data); effects->drawWindow(t, v, w, mask, r, data); }

static void quad(GLVertex2D *&m, const RectF &r, const QSizeF &of)
{
    const float x0 = r.left(), y0 = r.top(), x1 = r.right(), y1 = r.bottom(), u0 = x0 / of.width(), v0 = 1 - y0 / of.height(), u1 = x1 / of.width(), v1 = 1 - y1 / of.height();
    const GLVertex2D a{{x0, y0}, {u0, v0}}, b{{x1, y1}, {u1, v1}}, c{{x0, y1}, {u0, v1}}, d{{x1, y0}, {u1, v0}};
    for (const auto &p : {a, b, c, a, d, b}) *m++ = p;
}
void KeraGlass::paint(const RenderTarget &target, const RenderViewport &viewport, EffectWindow *w, int mask, const Region &deviceRegion, WindowPaintData &data)
{
    const auto it = m_windows.find(w);
    if (it == m_windows.end() || w->isDesktop()) return;
    const bool forced = w->data(WindowForceBlurRole).toBool(), moved = data.xScale() != 1 || data.yScale() != 1 || data.xTranslation() || data.yTranslation() || (mask & PAINT_WINDOW_TRANSFORMED);
    if (effects->activeFullScreenEffect() && !forced) return;
    GlassWindow &g = it->second;
    if (moved && !forced && !g.ours) return;
    const float opacity = w->opacity() * data.opacity(); if (opacity <= 0.003f) return;
    const qreal sc = viewport.scale();
    auto place = [&](const RectF &r) { return RectF(r.x() * data.xScale() + data.xTranslation() + w->x(), r.y() * data.yScale() + data.yTranslation() + w->y(), r.width() * data.xScale(), r.height() * data.yScale()); };

    RectF all; for (const auto &p : g.panels) all = all.isEmpty() ? place(p.rect) : all.united(place(p.rect));
    if (!g.rest.isEmpty()) all = all.isEmpty() ? place(g.rest.boundingRect()) : all.united(place(g.rest.boundingRect()));
    if (all.isEmpty()) return;
    const Rect back = snapped(all.adjusted(-1, -1, 1, 1)).rounded() & viewport.renderRect().rounded();
    if (back.isEmpty()) return;
    const Rect dev = back.scaled(sc).rounded(), devOnTarget = viewport.mapToDeviceCoordinates(back).rounded();

    // what is drawn: one piece per panel, and the odd shapes together
    struct Piece { QList<RectF> rects; RectF box; float radius; bool lens; };
    QList<Piece> pieces; int count = 0;
    auto clip = [&](const RectF &r, QList<RectF> &out) {
        if (deviceRegion == Region::infinite()) { out << r; return; }
        for (const Rect &c : deviceRegion.rects()) if (const RectF i = RectF(c.translated(-devOnTarget.topLeft())).intersected(r); !i.isEmpty()) out << i;
    };
    for (const auto &p : g.panels) {
        const RectF b = place(p.rect).translated(-back.topLeft()).scaled(sc); Piece q{{}, b, float(p.radius * std::min(data.xScale(), data.yScale()) * sc), g.ours};
        clip(b.adjusted(-1, -1, 1, 1), q.rects); if (!q.rects.isEmpty()) { count += q.rects.size(); pieces << q; }
    }
    if (!g.rest.isEmpty()) {
        Piece q{{}, RectF(-1e4, -1e4, 4e4, 4e4), 0, false};
        for (const RectF &r : g.rest.rects()) clip(place(r).translated(-back.topLeft()).scaled(sc).rounded(), q.rects);
        if (!q.rects.isEmpty()) { count += q.rects.size(); pieces << q; }
    }
    if (!count) return;

    GlassRender &r = g.render[m_view];
    const GLenum format = target.texture() ? target.texture()->internalFormat() : GL_RGBA8;
    if (r.framebuffers.size() != m_steps + 1 || r.textures[0]->size() != back.size() || r.textures[0]->internalFormat() != format) {
        r.framebuffers.clear(); r.textures.clear();
        for (size_t i = 0; i <= m_steps; ++i) {
            const QSize s(std::max(1, back.width() >> i), std::max(1, back.height() >> i));
            auto tex = GLTexture::allocate(format, s); if (!tex) { r.framebuffers.clear(); r.textures.clear(); return; }
            tex->setFilter(GL_LINEAR); tex->setWrapMode(GL_CLAMP_TO_EDGE);
            auto fb = std::make_unique<GLFramebuffer>(tex.get()); if (!fb->valid()) { r.framebuffers.clear(); r.textures.clear(); return; }
            r.textures.push_back(std::move(tex)); r.framebuffers.push_back(std::move(fb));
        }
        r.at = Rect();
    }
    if (r.at != back) { // new, or the panel is somewhere else now: take the whole picture
        r.at = back; r.framebuffers[0]->blitFromRenderTarget(target, viewport, back, Rect(QPoint(0, 0), back.size()));
    } else {
        for (const Rect &d : (viewport.mapFromDeviceCoordinatesContained(deviceRegion) & back).rects()) r.framebuffers[0]->blitFromRenderTarget(target, viewport, d, d.translated(-back.topLeft()));
    }

    auto *vbo = GLVertexBuffer::streamingBuffer(); vbo->reset(); vbo->setAttribLayout(std::span(GLVertexBuffer::GLVertex2DLayout), sizeof(GLVertex2D));
    const auto map = vbo->map<GLVertex2D>(6 + 6 * count); if (!map) return;
    GLVertex2D *m = map->data(); quad(m, RectF(0, 0, back.width(), back.height()), QSizeF(back.width(), back.height()));
    for (const auto &p : pieces) for (const auto &q : p.rects) quad(m, q, QSizeF(dev.width(), dev.height()));
    vbo->unmap(); vbo->bindArrays();

    QMatrix4x4 flat; flat.ortho(QRectF(0, 0, back.width(), back.height()));
    auto half = [](GLTexture *t) { return QVector2D(0.5f / t->width(), 0.5f / t->height()); };
    auto *sm = ShaderManager::instance();
    sm->pushShader(m_down.shader.get()); m_down.shader->setUniform(m_down.mvp, flat); m_down.shader->setUniform(m_down.offset, m_spread);
    for (size_t i = 1; i <= m_steps; ++i) { auto *t = r.textures[i - 1].get(); m_down.shader->setUniform(m_down.halfpixel, half(t)); t->bind(); GLFramebuffer::pushFramebuffer(r.framebuffers[i].get()); vbo->draw(GL_TRIANGLES, 0, 6); }
    sm->popShader();
    sm->pushShader(m_up.shader.get()); m_up.shader->setUniform(m_up.mvp, flat); m_up.shader->setUniform(m_up.offset, m_spread);
    for (size_t i = m_steps; i > 1; --i) { GLFramebuffer::popFramebuffer(); auto *t = r.textures[i].get(); m_up.shader->setUniform(m_up.halfpixel, half(t)); t->bind(); vbo->draw(GL_TRIANGLES, 0, 6); }
    sm->popShader(); GLFramebuffer::popFramebuffer();

    QMatrix4x4 onscreen = viewport.projectionMatrix(); onscreen.translate(dev.x(), dev.y());
    auto *s = m_glass.shader.get(); sm->pushShader(s); auto *t = r.textures[1].get(); t->bind();
    s->setUniform(m_glass.mvp, onscreen); s->setUniform(m_glass.offset, m_spread); s->setUniform(m_glass.halfpixel, half(t));
    s->setUniform(m_color, m_colors); s->setUniform(m_pixel, QVector2D(1.0f / dev.width(), 1.0f / dev.height())); s->setUniform(m_opacity, opacity * opacity);
    glEnable(GL_BLEND); glBlendFunc(GL_ONE, GL_ONE_MINUS_SRC_ALPHA);
    int at = 6;
    for (const auto &p : pieces) {
        const float hw = p.box.width() / 2, hh = p.box.height() / 2, edge = std::min({float((m_liquid ? 26 : 12) * sc), hw, hh}), k = std::min(1.0f, edge / float(12 * sc));
        s->setUniform(m_box, QVector4D(p.box.left() + hw, p.box.top() + hh, hw, hh)); s->setUniform(m_radius, std::min(p.radius, std::min(hw, hh)));
        s->setUniform(m_lens, p.lens ? (m_liquid ? QVector4D(edge, 58 * sc * k, 0.09f, 0.62f) : QVector4D(edge, 11 * sc * k, 0, 0.26f)) : QVector4D(0, 0, 0, 0));
        vbo->draw(GL_TRIANGLES, at, 6 * p.rects.size()); at += 6 * p.rects.size();
    }
    glDisable(GL_BLEND); sm->popShader(); vbo->unbindArrays();
}
KWIN_EFFECT_FACTORY_SUPPORTED(KeraGlass, "glass.json", return KeraGlass::supported();)
}
#include "glass.moc"
