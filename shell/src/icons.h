// SPDX-License-Identifier: GPL-3.0-only
// image://icon/<name>?bg : app icon by name or absolute path.
#pragma once
#include <QDir>
#include <QFile>
#include <QHash>
#include <QMutex>
#include <QFont>
#include <QRegularExpression>
#include <QFileInfo>
#include <QIcon>
#include <QPainter>
#include <QPainterPath>
#include <QQuickImageProvider>
#include <QSvgRenderer>
// Square app icons are cropped to their artwork and given KeraOS rounded corners; colours are untouched.
inline bool squareArt(const QImage &img, QRect *box)
{
    int x0 = img.width(), y0 = img.height(), x1 = -1, y1 = -1, solid = 0;
    for (int y = 0; y < img.height(); ++y)
        for (int x = 0; x < img.width(); ++x)
            if (qAlpha(img.pixel(x, y)) > 200) { x0 = qMin(x0, x); y0 = qMin(y0, y); x1 = qMax(x1, x); y1 = qMax(y1, y); ++solid; }
    if (x1 < 0) return false;
    const int w = x1 - x0 + 1, h = y1 - y0 + 1;
    if (box) *box = QRect(x0, y0, w, h);
    // a circle covers 0.785 of its box, a (rounded) square well over 0.85
    return w >= img.width() * 0.7 && qAbs(w - h) <= w * 0.08 && solid >= w * h * 0.85;
}
inline QPixmap roundedArt(const QPixmap &px, const QRect &box, int s)
{
    QPixmap out(s, s); out.fill(Qt::transparent);
    QPainter p(&out);
    p.setRenderHints(QPainter::Antialiasing | QPainter::SmoothPixmapTransform);
    QPainterPath clip; clip.addRoundedRect(0, 0, s, s, s * 0.26, s * 0.26);
    p.setClipPath(clip);
    p.drawPixmap(QRect(0, 0, s, s), px, box);
    return out;
}
class IconProvider : public QQuickImageProvider {
public:
    // Looks on disk every time, so apps installed after login (Store, Wine) are found at once.
    static QString onDisk(QString n)
    {
        if (n.isEmpty() || n.contains('/') || n.startsWith("win:")) return {};
        for (const char *e : {".png", ".svg", ".xpm", ".svgz"}) if (n.endsWith(e)) n.chop(int(strlen(e)));
        const QString h = QDir::homePath();
        QStringList base{h + "/.local/share/flatpak/exports/share", h + "/.local/share", "/var/lib/flatpak/exports/share"};
        base += qEnvironmentVariable("XDG_DATA_DIRS", "/usr/local/share:/usr/share").split(':', Qt::SkipEmptyParts);
        base.removeDuplicates();
        for (const auto &b : std::as_const(base)) {
            // big pictures first: Qt draws complex SVGs less accurately than the app's own PNG
            for (const char *s : {"512x512/apps/", "256x256/apps/", "192x192/apps/", "128x128/apps/"})
                if (const QString p = b + "/icons/hicolor/" + s + n + ".png"; QFile::exists(p)) return p;
            for (const char *e : {".svg", ".svgz"})
                if (const QString p = b + "/icons/hicolor/scalable/apps/" + n + e; QFile::exists(p)) return p;
            for (const char *s : {"96x96/apps/", "72x72/apps/", "64x64/apps/", "48x48/apps/", "32x32/apps/"})
                if (const QString p = b + "/icons/hicolor/" + s + n + ".png"; QFile::exists(p)) return p;
            for (const char *e : {".svg", ".png", ".xpm"})
                for (const char *d : {"/icons/", "/pixmaps/"})
                    if (const QString p = b + d + n + e; QFile::exists(p)) return p;
        }
        return {};
    }
    static QHash<QString, QPixmap> &windowIcons() { static QHash<QString, QPixmap> h; return h; }
    static QMutex &lock() { static QMutex m; return m; }
    static QIcon find(const QString &n)
    {
        if (n.startsWith("win:")) { QMutexLocker l(&lock()); return QIcon(windowIcons().value(n)); }
        if (n.startsWith('/')) return QFile::exists(n) ? QIcon(n) : QIcon();
        if (const QString p = onDisk(n); !p.isEmpty()) return QIcon(p);
        return QIcon::hasThemeIcon(n) ? QIcon::fromTheme(n) : QIcon();
    }
    static bool known(const QString &n) { return !own(n).isEmpty() || !find(n).isNull(); }
    // No icon anywhere: a coloured tile with the app's first letter instead of a system placeholder.
    static QPixmap letter(const QString &n, int s)
    {
        QString t = QFileInfo(n).completeBaseName().isEmpty() ? n : n.section('/', -1);
        t.remove(QRegularExpression("\\.(exe|png|svg|desktop)$", QRegularExpression::CaseInsensitiveOption));
        t = t.section('.', -1); if (t.isEmpty()) t = "?";
        static const QRgb tones[] = {0xffd9480f, 0xff1f7a8c, 0xff7048e8, 0xffc2255c, 0xff2b8a3e, 0xff1c6dd0};
        QPixmap px(s, s); px.fill(Qt::transparent);
        QPainter p(&px); p.setRenderHint(QPainter::Antialiasing);
        const QColor c(tones[qHash(t, 7) % 6]); QLinearGradient g(0, 0, 0, s); g.setColorAt(0, c.lighter(135)); g.setColorAt(1, c);
        p.setPen(Qt::NoPen); p.setBrush(g); p.drawRoundedRect(QRectF(0, 0, s, s), s * 0.26, s * 0.26);
        QFont f("Google Sans Flex"); f.setPixelSize(int(s * 0.55)); f.setWeight(QFont::Bold); p.setFont(f); p.setPen(Qt::white);
        p.drawText(QRect(0, 0, s, s), Qt::AlignCenter, t.left(1).toUpper());
        return px;
    }
    IconProvider() : QQuickImageProvider(QQuickImageProvider::Pixmap) {}
    static bool fullBleed(const QString &n)
    {
        if (n.isEmpty() || !own(n).isEmpty()) return false;
        const QIcon ic = find(n);
        return ic.isNull() || squareArt(ic.pixmap(QSize(64, 64), 1.0).toImage(), nullptr);
    }
    static QString own(const QString &n) { const QString p = "/usr/share/keraos/icons/" + n + ".svg"; return !n.contains('/') && QFile::exists(p) ? p : QString(); }
    QPixmap requestPixmap(const QString &id, QSize *size, const QSize &req) override
    {
        QString n = QUrl::fromPercentEncoding(id.toUtf8());
        n.remove(QRegularExpression("\\?r=\\d+$")); // only there to refresh the cached picture
        const bool night = n.endsWith("?dark");
        if (night) n.chop(5);
        const int s = qMax(16, qMax(req.width(), req.height()));
        QPixmap px;
        if (auto o = own(n); !o.isEmpty()) {
            if (const QString d = "/usr/share/keraos/icons/dark/" + n + ".svg"; night && QFile::exists(d)) o = d;
            px = QPixmap(s, s); px.fill(Qt::transparent);
            QPainter p(&px); QSvgRenderer(o).render(&p);
        } else {
            const QIcon ic = find(n);
            px = ic.pixmap(QSize(s, s), 1.0);
            if (px.isNull()) { px = letter(n, s); if (size) *size = px.size(); return px; }
            QRect box;
            if (squareArt(px.toImage(), &box)) px = roundedArt(px, box, s);
        }
        if (size) *size = px.size();
        return px;
    }
};
