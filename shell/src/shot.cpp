// SPDX-License-Identifier: GPL-3.0-only
#include "shot.h"
#include <QCoreApplication>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDBusUnixFileDescriptor>
#include <QDateTime>
#include <QDir>
#include <QPointer>
#include <QProcess>
#include <QStandardPaths>
#include <QThread>
#include <unistd.h>
void Shot::take()
{
    int fd[2];
    if (pipe(fd)) { Q_EMIT failed(); return; }
    auto m = QDBusMessage::createMethodCall("org.kde.KWin", "/org/kde/KWin/ScreenShot2", "org.kde.KWin.ScreenShot2", "CaptureActiveScreen");
    m << QVariantMap{{"native-resolution", true}, {"include-cursor", false}} << QVariant::fromValue(QDBusUnixFileDescriptor(fd[1]));
    close(fd[1]);
    const int in = fd[0];
    auto *w = new QDBusPendingCallWatcher(QDBusConnection::sessionBus().asyncCall(m, 8000), this);
    connect(w, &QDBusPendingCallWatcher::finished, this, [this, w, in] {
        w->deleteLater();
        const QDBusPendingReply<QVariantMap> r = *w;
        if (r.isError()) { close(in); qWarning("screenshot: %s", qPrintable(r.error().message())); Q_EMIT failed(); return; }
        const auto v = r.value();
        const int wd = v["width"].toInt(), ht = v["height"].toInt(), st = v["stride"].toInt(), f = v["format"].toInt();
        QPointer<Shot> self(this);
        auto *t = QThread::create([self, in, wd, ht, st, f] {
            QImage i(wd, ht, QImage::Format(f)); QByteArray row(st, 0); bool ok = !i.isNull();
            for (int y = 0; ok && y < ht; ++y) {
                int got = 0; while (got < st) { const auto n = read(in, row.data() + got, st - got); if (n <= 0) { ok = false; break; } got += n; }
                if (ok) memcpy(i.scanLine(y), row.constData(), qMin<qsizetype>(st, i.bytesPerLine()));
            }
            close(in);
            const QImage o = ok ? i.convertToFormat(QImage::Format_RGB32) : QImage();
            QMetaObject::invokeMethod(qApp, [self, o] { if (self) self->finish(o); });
        });
        connect(t, &QThread::finished, t, &QObject::deleteLater); t->start();
    });
}
void Shot::finish(const QImage &i)
{
    if (i.isNull()) { Q_EMIT failed(); return; }
    { QMutexLocker l(&lock()); image() = i; }
    ++m_rev; Q_EMIT ready();
}
QString Shot::save(const QRectF &p)
{
    QMutexLocker l(&lock());
    const QImage &i = image();
    const QRect r = QRectF(p.x() * i.width(), p.y() * i.height(), p.width() * i.width(), p.height() * i.height()).toAlignedRect() & i.rect();
    if (r.width() < 2 || r.height() < 2) return {};
    const QString d = QStandardPaths::writableLocation(QStandardPaths::PicturesLocation) + "/Screenshots";
    QDir().mkpath(d);
    const QString f = d + "/Screenshot " + QDateTime::currentDateTime().toString("yyyy-MM-dd HH.mm.ss") + ".png";
    if (!i.copy(r).save(f, "PNG", 60)) return {};
    QProcess::startDetached("sh", {"-c", "exec wl-copy -t image/png < \"$0\"", f});
    return f;
}
