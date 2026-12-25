// SPDX-License-Identifier: GPL-3.0-only
// Now playing: talks to any MPRIS media player (Firefox, Spotify, VLC...), exposed to QML as `Media`.
#pragma once
#include <QObject>
#include <QTimer>
#include <QVariant>
class Media : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantMap now READ now NOTIFY changed)
    Q_PROPERTY(bool active MEMBER m_active WRITE setActive)
public:
    explicit Media(QObject *p = nullptr);
    QVariantMap now() const { return m_now; }
    void setActive(bool on);
    Q_INVOKABLE void call(const QString &method); // PlayPause, Next, Previous
Q_SIGNALS:
    void changed();
private:
    void poll();
    QVariantMap m_now;
    QString m_player;
    QTimer m_t;
    bool m_active = false;
};
