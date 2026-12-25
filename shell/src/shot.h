// SPDX-License-Identifier: GPL-3.0-only
// Screenshots: asks KWin for a picture of the screen, then crops, saves and copies it.
#pragma once
#include <QImage>
#include <QMutex>
#include <QObject>
#include <QQuickImageProvider>
#include <QRectF>
class Shot : public QObject {
    Q_OBJECT
    Q_PROPERTY(int rev MEMBER m_rev NOTIFY ready)
public:
    using QObject::QObject;
    Q_INVOKABLE void take();                                    // emits ready() or failed()
    Q_INVOKABLE QString save(const QRectF &part);               // part: 0..1 of the screen. Returns the file.
    Q_INVOKABLE void drop() { QMutexLocker l(&lock()); image() = QImage(); }
    static QImage &image() { static QImage i; return i; }
    static QMutex &lock() { static QMutex m; return m; }
Q_SIGNALS:
    void ready(); void failed();
private:
    void finish(const QImage &i);
    int m_rev = 0;
};
class ShotProvider : public QQuickImageProvider {
public:
    ShotProvider() : QQuickImageProvider(QQuickImageProvider::Image) {}
    QImage requestImage(const QString &, QSize *s, const QSize &) override { QMutexLocker l(&Shot::lock()); if (s) *s = Shot::image().size(); return Shot::image(); }
};
