// SPDX-License-Identifier: GPL-3.0-only
// KeraOS window frame: round controls on the left, soft shadow, rounded top corners.
#include <KDecoration3/DecoratedWindow>
#include <KDecoration3/Decoration>
#include <KDecoration3/DecorationButton>
#include <KDecoration3/DecorationSettings>
#include <KDecoration3/DecorationShadow>
#include <KPluginFactory>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusPendingCall>
#include <QPainter>
#include <QPainterPath>
#include <QTimer>
#include <QVariantAnimation>
using namespace KDecoration3;
static constexpr qreal H = 40, R = 16;
class Btn : public DecorationButton {
public:
    Btn(DecorationButtonType t, Decoration *d) : DecorationButton(t, d, d)
    {
        setGeometry(QRectF(0, 0, 26, 26));
        m_a.setDuration(160); m_a.setStartValue(0.0); m_a.setEndValue(1.0); m_a.setEasingCurve(QEasingCurve::OutCubic);
        connect(&m_a, &QVariantAnimation::valueChanged, this, [this] { update(); });
        connect(this, &DecorationButton::hoveredChanged, this, [this](bool h) { m_a.setDirection(h ? QAbstractAnimation::Forward : QAbstractAnimation::Backward); m_a.start(); });
    }
    void paint(QPainter *p, const QRectF &) override
    {
        if (!isVisible()) return;
        const auto w = decoration()->window();
        QColor c = type() == DecorationButtonType::Close ? QColor(0xFF5F52) : type() == DecorationButtonType::Minimize ? QColor(0xFFB62E) : QColor(0x37C558);
        if (!w->isActive() && !isHovered()) { c = w->color(ColorGroup::Active, ColorRole::Foreground); c.setAlphaF(0.22); }
        if (!isEnabled()) c.setAlphaF(0.12);
        if (isPressed()) c = c.darker(120);
        const qreal h = m_a.state() == QAbstractAnimation::Running ? m_a.currentValue().toReal() : (isHovered() ? 1 : 0);
        const QPointF m = geometry().center(); const qreal r = 6.5 + 1.5 * h;
        p->save(); p->setRenderHint(QPainter::Antialiasing); p->setPen(Qt::NoPen); p->setBrush(c); p->drawEllipse(m, r, r);
        if (h > 0) {
            p->setOpacity(h); p->setPen(QPen(QColor(0, 0, 0, 170), 1.5, Qt::SolidLine, Qt::RoundCap)); const qreal s = 2.8;
            if (type() == DecorationButtonType::Close) { p->drawLine(m + QPointF(-s, -s), m + QPointF(s, s)); p->drawLine(m + QPointF(-s, s), m + QPointF(s, -s)); }
            else { p->drawLine(m + QPointF(-3.6, 0), m + QPointF(3.6, 0)); if (type() == DecorationButtonType::Maximize && !w->isMaximized()) p->drawLine(m + QPointF(0, -3.6), m + QPointF(0, 3.6)); }
        }
        p->restore();
    }
private:
    QVariantAnimation m_a;
};
class Deco : public Decoration {
    Q_OBJECT
public:
    explicit Deco(QObject *p = nullptr, const QVariantList &a = {}) : Decoration(p, a) {}
    bool init() override
    {
        for (auto t : {DecorationButtonType::Close, DecorationButtonType::Minimize, DecorationButtonType::Maximize}) m_b << new Btn(t, this);
        auto *w = window();
        connect(m_b[0], &DecorationButton::clicked, this, [this] { requestClose(); }, Qt::QueuedConnection);
        connect(m_b[1], &DecorationButton::clicked, this, [this] { requestMinimize(); }, Qt::QueuedConnection);
        connect(m_b[2], &DecorationButton::clicked, this, [this](Qt::MouseButton b) { requestToggleMaximization(b); }, Qt::QueuedConnection);
        connect(w, &DecoratedWindow::widthChanged, this, &Deco::relayout);
        connect(w, &DecoratedWindow::maximizedChanged, this, [this] { relayout(); shadowNow(); });
        connect(w, &DecoratedWindow::activeChanged, this, [this] { shadowNow(); update(); });
        connect(w, &DecoratedWindow::captionChanged, this, [this] { update(); });
        connect(w, &DecoratedWindow::paletteChanged, this, [this] { update(); });
        m_rest.setSingleShot(true); m_rest.setInterval(450);
        connect(m_b[2], &DecorationButton::hoveredChanged, this, [this](bool h) { if (h && window()->isActive()) m_rest.start(); else m_rest.stop(); });
        connect(m_b[2], &DecorationButton::pressedChanged, this, [this] { m_rest.stop(); });
        connect(&m_rest, &QTimer::timeout, this, [] { QDBusConnection::sessionBus().asyncCall(QDBusMessage::createMethodCall("org.keraos.shell", "/Shell", "org.keraos.Shell", "snap")); });
        relayout(); shadowNow();
        return true;
    }
    void relayout()
    {
        setBorders(QMarginsF(0, H, 0, 0));
        setResizeOnlyBorders(window()->isMaximized() ? QMarginsF() : QMarginsF(8, 6, 8, 8));
        setTitleBar(QRectF(0, 0, window()->width(), H));
        qreal x = 9; for (auto *b : m_b) { b->setGeometry(QRectF(x, (H - 26) / 2, 26, 26)); x += 23; }
        setOpaque(window()->isMaximized());
        update();
    }
    void paint(QPainter *p, const QRectF &) override
    {
        auto *w = window();
        const QColor bg = w->color(QPalette::Normal, QPalette::Window), fg = w->color(QPalette::Normal, QPalette::WindowText);
        p->save(); p->setRenderHint(QPainter::Antialiasing); p->setPen(Qt::NoPen); p->setBrush(bg);
        const QRectF t(0, 0, size().width(), H);
        if (w->isMaximized()) p->drawRect(t);
        else { QPainterPath q; q.moveTo(0, H); q.lineTo(0, R); q.arcTo(0, 0, 2 * R, 2 * R, 180, -90); q.lineTo(t.width() - R, 0); q.arcTo(t.width() - 2 * R, 0, 2 * R, 2 * R, 90, -90); q.lineTo(t.width(), H); q.closeSubpath(); p->drawPath(q); }
        QColor f = fg; f.setAlphaF(w->isActive() ? 0.85 : 0.45);
        QFont fo("Google Sans Flex"); fo.setPixelSize(13); fo.setWeight(QFont::DemiBold); p->setFont(fo); p->setPen(f);
        const QRectF tr = t.adjusted(90, 0, -90, 0);
        p->drawText(tr, Qt::AlignCenter, QFontMetricsF(fo).elidedText(w->caption(), Qt::ElideMiddle, tr.width()));
        for (auto *b : m_b) b->paint(p, t);
        p->restore();
    }
private:
    void shadowNow()
    {
        if (window()->isMaximized()) return setShadow(nullptr);
        static std::shared_ptr<DecorationShadow> cache[2];
        auto &s = cache[window()->isActive()];
        if (!s) {
            const int P = 44, C = 24, S = 2 * (P + C) + 1; const qreal a0 = window()->isActive() ? 0.42 : 0.24;
            QImage im(S, S, QImage::Format_ARGB32_Premultiplied); im.fill(Qt::transparent);
            for (int y = 0; y < S; ++y) for (int x = 0; x < S; ++x) {
                const qreal cx = S / 2.0, cy = S / 2.0 + 8, hw = S / 2.0 - P, qx = qMax(0.0, qAbs(x + .5 - cx) - hw + R), qy = qMax(0.0, qAbs(y + .5 - cy) - hw + R);
                const qreal d = std::sqrt(qx * qx + qy * qy) - R; const qreal t = qBound(0.0, 1 - d / 34.0, 1.0);
                im.setPixelColor(x, y, QColor(0, 0, 0, qRound(255 * a0 * t * t * t)));
            }
            s = std::make_shared<DecorationShadow>(); s->setPadding(QMarginsF(P, P, P, P)); s->setInnerShadowRect(QRectF(P + C, P + C, 1, 1)); s->setShadow(im);
        }
        setShadow(s);
    }
    QList<Btn *> m_b; QTimer m_rest;
};
K_PLUGIN_FACTORY_WITH_JSON(KeraDecoFactory, "keradeco.json", registerPlugin<Deco>();)
#include "keradeco.moc"
