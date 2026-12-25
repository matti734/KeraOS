/*
    KeraOS glass, made from the blur effect of KWin 6.7.
    SPDX-FileCopyrightText: 2010 Fredrik Höglund <fredrik@kde.org>
    SPDX-FileCopyrightText: 2018 Alex Nemeth <alex.nemeth329@gmail.com>
    SPDX-FileCopyrightText: 2026 Kera Technologies
    SPDX-License-Identifier: GPL-2.0-or-later
*/
#pragma once
#include "effect/effect.h"
#include "opengl/glutils.h"
#include "scene/item.h"
#include <QMatrix4x4>
#include <optional>
#include <unordered_map>
namespace KWin
{
class BackgroundEffectItem;
struct GlassPanel { RectF rect; qreal radius; };
struct GlassRender { Rect at; std::vector<std::unique_ptr<GLTexture>> textures; std::vector<std::unique_ptr<GLFramebuffer>> framebuffers; };
struct GlassWindow {
    std::optional<RegionF> content;
    std::optional<RegionF> frame;
    QList<GlassPanel> panels; // rounded panels found in the region, in window coordinates
    RegionF rest;             // whatever isn't a rounded panel
    bool ours = false;        // KeraOS panels get the lens and the rim, other apps plain frost
    std::unordered_map<RenderView *, GlassRender> render;
    std::unique_ptr<BackgroundEffectItem> item;
};
class KeraGlass : public Effect
{
    Q_OBJECT
public:
    KeraGlass();
    ~KeraGlass() override;
    static bool supported();
    void reconfigure(ReconfigureFlags flags) override;
    void prePaintScreen(ScreenPrePaintData &data) override;
    void drawWindow(const RenderTarget &renderTarget, const RenderViewport &viewport, EffectWindow *w, int mask, const Region &deviceRegion, WindowPaintData &data) override;
    bool provides(Feature f) override { return f == Blur || Effect::provides(f); }
    bool isActive() const override;
    bool blocksDirectScanout() const override { return false; }
    int requestedEffectChainPosition() const override { return 20; }
    bool eventFilter(QObject *watched, QEvent *event) override;
private:
    struct Pass { std::unique_ptr<GLShader> shader; int mvp, offset, halfpixel; };
    bool load(Pass &p, const char *vert, const char *frag);
    void added(EffectWindow *w);
    void removed(EffectWindow *w);
    void update(EffectWindow *w);
    void decoration(EffectWindow *w);
    void paint(const RenderTarget &renderTarget, const RenderViewport &viewport, EffectWindow *w, int mask, const Region &deviceRegion, WindowPaintData &data);
    Pass m_down, m_up, m_glass;
    int m_color, m_pixel, m_box, m_radius, m_lens, m_opacity;
    QMatrix4x4 m_colors;
    size_t m_steps = 3; float m_spread = 3; int m_expand = 50; bool m_liquid = false; bool m_valid = false;
    long m_atom = 0;
    RenderView *m_view = nullptr;
    QMap<EffectWindow *, QMetaObject::Connection> m_links;
    std::unordered_map<EffectWindow *, GlassWindow> m_windows;
};
}
