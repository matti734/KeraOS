// SPDX-License-Identifier: GPL-3.0-only
#include "media.h"
#include <QDBusArgument>
#include <QDBusConnection>
#include <QDBusConnectionInterface>
#include <QDBusMessage>
#include <QDBusReply>

Media::Media(QObject *p) : QObject(p) { connect(&m_t, &QTimer::timeout, this, &Media::poll); }
void Media::setActive(bool on)
{
    m_active = on;
    if (on) { m_t.start(1500); poll(); } else m_t.stop();
}
static QVariantMap playerProps(const QString &svc)
{
    auto m = QDBusMessage::createMethodCall(svc, "/org/mpris/MediaPlayer2", "org.freedesktop.DBus.Properties", "GetAll");
    m << QString("org.mpris.MediaPlayer2.Player");
    QDBusReply<QVariantMap> r = QDBusConnection::sessionBus().call(m, QDBus::Block, 300);
    return r.isValid() ? r.value() : QVariantMap();
}
void Media::poll()
{
    QVariantMap best;
    QString who;
    const auto names = QDBusConnection::sessionBus().interface()->registeredServiceNames().value();
    for (const auto &n : names) {
        if (!n.startsWith("org.mpris.MediaPlayer2.")) continue;
        const auto p = playerProps(n);
        if (p.isEmpty()) continue;
        const bool playing = p.value("PlaybackStatus").toString() == "Playing";
        if (!who.isEmpty() && !playing) continue;
        const auto md = qdbus_cast<QVariantMap>(p.value("Metadata").value<QDBusArgument>());
        best = {{"title", md.value("xesam:title")}, {"artist", md.value("xesam:artist").toStringList().join(", ")},
                {"art", md.value("mpris:artUrl")}, {"playing", playing}};
        who = n;
        if (playing) break;
    }
    m_player = who;
    if (best != m_now) { m_now = best; Q_EMIT changed(); }
}
void Media::call(const QString &method)
{
    if (m_player.isEmpty()) return;
    QDBusConnection::sessionBus().asyncCall(QDBusMessage::createMethodCall(m_player, "/org/mpris/MediaPlayer2", "org.mpris.MediaPlayer2.Player", method));
    QTimer::singleShot(250, this, &Media::poll);
}
