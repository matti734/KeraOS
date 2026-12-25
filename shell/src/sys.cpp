// SPDX-License-Identifier: GPL-3.0-only
#include "sys.h"
#include <KWindowEffects>
#include <QDBusArgument>
#include <QDBusConnection>
#include <QDBusConnectionInterface>
#include <QDBusInterface>
#include <QDBusMetaType>
#include <QDBusReply>
#include <QDir>
#include <QFile>
#include <QJSEngine>
#include <QJSValue>
#include <QJsonDocument>
#include <QJsonObject>
#include <QLocalSocket>
#include <QPainterPath>
#include <QPointer>
#include <QProcess>
#include <QQuickWindow>
#include <QSaveFile>
#include <QStandardPaths>
#include <QThread>
#include <QtMath>
#include <cmath>
#include <pwd.h>
#include <security/pam_appl.h>
#include <unistd.h>

static const char *UP = "org.freedesktop.UPower";

Sys::Sys(QObject *p) : QObject(p)
{
    m_conf = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + "/keraos/prefs.json";
    QDir().mkpath(QFileInfo(m_conf).path());
    if (!QFile::exists(m_conf)) { QFile f(m_conf); if (f.open(QIODevice::WriteOnly)) f.write("{}"); }
    load();
    m_watch.addPath(QFileInfo(m_conf).path());
    connect(&m_watch, &QFileSystemWatcher::directoryChanged, this, [this] { load(); });

    auto bus = QDBusConnection::systemBus();
    bus.connect(UP, QString(), "org.freedesktop.DBus.Properties", "PropertiesChanged", this, SLOT(upowerChanged()));
    bus.connect(UP, "/org/freedesktop/UPower", UP, "DeviceAdded", this, SLOT(upowerChanged()));
    bus.connect("org.bluez", QString(), "org.freedesktop.DBus.Properties", "PropertiesChanged", this, SIGNAL(btChanged()));
    bus.connect("org.bluez", "/", "org.freedesktop.DBus.ObjectManager", "InterfacesAdded", this, SIGNAL(btChanged()));
    upowerChanged();

    const auto bl = QDir("/sys/class/backlight").entryList(QDir::Dirs | QDir::NoDotAndDotDot);
    if (!bl.isEmpty()) {
        m_bl = bl.first();
        m_blMax = qMax(1, read("/sys/class/backlight/" + m_bl + "/max_brightness").trimmed().toInt());
        m_bright = read("/sys/class/backlight/" + m_bl + "/brightness").trimmed().toDouble() / m_blMax;
    }
    refreshVolume();
    for (int ms : {500, 1500, 3000, 6000, 12000, 30000}) QTimer::singleShot(ms, this, &Sys::blurChanged);
    // NetworkManager says when something changed. In between only the signal strength is read, straight from the kernel.
    m_netSoon.setSingleShot(true);
    m_netSoon.setInterval(350);
    connect(&m_netSoon, &QTimer::timeout, this, &Sys::refreshNet);
    bus.connect("org.freedesktop.NetworkManager", "/org/freedesktop/NetworkManager", "org.freedesktop.DBus.Properties", "PropertiesChanged", this, SLOT(netChangedSoon()));
    bus.connect("org.freedesktop.NetworkManager", "/org/freedesktop/NetworkManager", "org.freedesktop.NetworkManager", "StateChanged", this, SLOT(netChangedSoon()));
    connect(&m_netT, &QTimer::timeout, this, [this] {
        static int n = 0;
        if (++n % 15 == 0) return refreshNet(); // in case a message got lost
        if (m_net.value("type") != "wifi") return;
        const int s = signal();
        if (qAbs(s - m_net.value("signal").toInt()) > 4) { m_net["signal"] = s; Q_EMIT netChanged(); }
    });
    m_netT.start(6000);
    refreshNet();
}

void Sys::load()
{
    QFile f(m_conf);
    if (!f.open(QIODevice::ReadOnly)) return;
    const auto doc = QJsonDocument::fromJson(f.readAll());
    if (!doc.isObject()) return;
    const auto n = doc.object().toVariantMap();
    if (n == m_prefs) return;
    const bool was = dark();
    m_prefs = n;
    Q_EMIT prefsChanged();
    if (was != dark()) Q_EMIT themeChanged();
}
void Sys::setPref(const QString &k, const QVariant &value)
{
    // Lists and objects arrive from QML as a QJSValue, which JSON would write as null.
    const QVariant v = value.metaType() == QMetaType::fromType<QJSValue>() ? value.value<QJSValue>().toVariant() : value;
    if (m_prefs.value(k) == v) return;
    const bool was = dark();
    m_prefs[k] = v;
    QSaveFile f(m_conf);
    if (f.open(QIODevice::WriteOnly)) { f.write(QJsonDocument(QJsonObject::fromVariantMap(m_prefs)).toJson()); f.commit(); }
    Q_EMIT prefsChanged();
    if (was != dark()) { applyTheme(); Q_EMIT themeChanged(); }
}
bool Sys::dark() const { return m_prefs.value("dark", true).toBool(); }
void Sys::setDark(bool d) { setPref("dark", d); }

// Push the light/dark choice to KDE, GTK and portal-aware apps (Firefox, Konsole, ...).
void Sys::applyTheme() { detach({"/usr/lib/keraos/apply-theme", dark() ? "dark" : "light"}); }

static QVariantMap props(const QString &svc, const QString &path, const QString &iface)
{
    auto m = QDBusMessage::createMethodCall(svc, path, "org.freedesktop.DBus.Properties", "GetAll");
    m << iface;
    QDBusReply<QVariantMap> r = QDBusConnection::systemBus().call(m, QDBus::Block, 800);
    return r.isValid() ? r.value() : QVariantMap();
}
void Sys::upowerChanged()
{
    const auto d = props(UP, "/org/freedesktop/UPower/devices/DisplayDevice", "org.freedesktop.UPower.Device");
    m_hasBat = d.value("IsPresent").toBool() && d.value("Type").toUInt() == 2;
    m_pct = qRound(d.value("Percentage").toDouble());
    const uint st = d.value("State").toUInt();
    m_charging = st == 1 || st == 5;
    m_plugged = !props(UP, "/org/freedesktop/UPower", UP).value("OnBattery").toBool();
    // UPower reports placeholder values (e.g. ~4096h) when the time is unknown: treat anything
    // implausible, or any time while plugged in and not charging, as "no estimate".
    m_secs = (m_charging ? d.value("TimeToFull") : d.value("TimeToEmpty")).toLongLong();
    if (st == 4 || (m_plugged && !m_charging) || m_secs <= 0 || m_secs > 48 * 3600)
        m_secs = 0;
    for (const auto &b : QDir("/sys/class/power_supply").entryList({"BAT*"})) {
        const QString q = "/sys/class/power_supply/" + b + "/";
        const double full = (exists(q + "energy_full") ? read(q + "energy_full") : read(q + "charge_full")).trimmed().toDouble();
        const double des = (exists(q + "energy_full_design") ? read(q + "energy_full_design") : read(q + "charge_full_design")).trimmed().toDouble();
        m_health = des > 0 ? qMin(100, qRound(full * 100 / des)) : 0;
        m_cycles = read(q + "cycle_count").trimmed().toInt();
        break;
    }
    Q_EMIT batteryChanged();
}
void Sys::setBrightness(qreal v)
{
    if (m_bl.isEmpty()) return;
    m_bright = qBound(0.02, v, 1.0);
    auto m = QDBusMessage::createMethodCall("org.freedesktop.login1", "/org/freedesktop/login1/session/auto", "org.freedesktop.login1.Session", "SetBrightness");
    m << QString("backlight") << m_bl << uint(m_bright * m_blMax);
    QDBusConnection::systemBus().asyncCall(m);
    Q_EMIT brightnessChanged();
}
void Sys::refreshVolume()
{
    auto *p = new QProcess(this);
    connect(p, &QProcess::finished, this, [this, p] {
        const QString o = p->readAllStandardOutput(); // "Volume: 0.40 [MUTED]"
        p->deleteLater();
        const auto l = o.split(' ');
        if (l.size() < 2) return;
        const qreal v = l[1].trimmed().toDouble();
        const bool m = o.contains("MUTED");
        if (qAbs(v - m_vol) > 0.004 || m != m_muted) { m_vol = v; m_muted = m; Q_EMIT volumeChanged(); }
    });
    connect(p, &QProcess::errorOccurred, p, &QObject::deleteLater);
    p->start("wpctl", {"get-volume", "@DEFAULT_AUDIO_SINK@"});
}
void Sys::setVolume(qreal v)
{
    m_vol = qBound(0.0, v, 1.0);
    if (m_muted && v > 0) setMuted(false);
    detach({"wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", QString::number(m_vol, 'f', 2)});
    Q_EMIT volumeChanged();
}
void Sys::setMuted(bool m)
{
    m_muted = m;
    detach({"wpctl", "set-mute", "@DEFAULT_AUDIO_SINK@", m ? "1" : "0"});
    Q_EMIT volumeChanged();
}
int Sys::signal() const // strength of the active link, 0 to 100
{
    const auto w = read("/proc/net/wireless").split('\n');
    return w.size() > 2 ? qBound(0, qRound(w[2].simplified().split(' ').value(2).remove('.').toDouble() * 100 / 70), 100) : 0;
}
void Sys::refreshNet()
{
    auto *p = new QProcess(this);
    connect(p, &QProcess::errorOccurred, p, &QObject::deleteLater);
    connect(p, &QProcess::finished, this, [this, p] {
        QVariantMap n{{"type", "none"}, {"wifi", false}};
        const auto lines = QString::fromUtf8(p->readAllStandardOutput()).split('\n');
        p->deleteLater();
        for (const auto &l : lines) {
            const auto f = l.split(':'); // TYPE:STATE:CONNECTION
            if (f.size() < 3) continue;
            if (f[0] == "wifi") n["wifi"] = true;
            const bool up = f[1].startsWith("connected") && !f[1].contains("externally");
            if (up && f[0] == "ethernet") { n["type"] = "ethernet"; n["name"] = f.mid(2).join(':'); }
            if (up && f[0] == "wifi" && n["type"] != "ethernet") { n["type"] = "wifi"; n["name"] = f.mid(2).join(':'); }
        }
        if (n["type"] == "wifi") n["signal"] = signal();
        if (n != m_net) { m_net = n; Q_EMIT netChanged(); }
    });
    p->start("nmcli", {"-t", "-e", "no", "-f", "TYPE,STATE,CONNECTION", "device"});
}
QString Sys::loginName() const { auto *p = getpwuid(getuid()); return p ? QString::fromLocal8Bit(p->pw_name) : QString(); }
QString Sys::userName() const
{
    auto *p = getpwuid(getuid());
    const QString g = p ? QString::fromUtf8(p->pw_gecos).section(',', 0, 0) : QString();
    return g.isEmpty() ? loginName() : g;
}
void Sys::run(const QStringList &cmd, const QJSValue &cb, const QString &input)
{
    if (cmd.isEmpty()) return;
    auto *p = new QProcess(this);
    QPointer<QJSEngine> eng = qjsEngine(this);
    auto fin = [p, cb, eng](int code) {
        if (eng && cb.isCallable()) cb.call({QString::fromUtf8(p->readAllStandardOutput()), code, QString::fromUtf8(p->readAllStandardError())});
        p->deleteLater();
    };
    connect(p, &QProcess::finished, this, [fin](int c) { fin(c); });
    connect(p, &QProcess::errorOccurred, this, [fin](QProcess::ProcessError e) { if (e == QProcess::FailedToStart) fin(127); });
    p->start(cmd.first(), cmd.mid(1));
    if (!input.isNull()) p->write(input.toUtf8());
    p->closeWriteChannel();
}
int Sys::stream(const QStringList &cmd, const QJSValue &onLine, const QJSValue &done)
{
    if (cmd.isEmpty()) return 0;
    auto *p = new QProcess(this);
    const int id = ++m_streamId;
    m_streams.insert(id, p);
    QPointer<QJSEngine> eng = qjsEngine(this);
    p->setStandardErrorFile(QProcess::nullDevice());
    auto lines = [p, onLine, eng](bool all) { while (p->canReadLine() || (all && p->bytesAvailable())) { const QString l = QString::fromUtf8(p->readLine()).trimmed(); if (eng && !l.isEmpty()) onLine.call({l}); } };
    auto fin = [this, p, id, done, eng, lines](int code) { if (!m_streams.remove(id)) return; lines(true); if (eng) done.call({code}); p->deleteLater(); };
    connect(p, &QProcess::readyReadStandardOutput, this, [lines] { lines(false); });
    connect(p, &QProcess::finished, this, [fin](int c) { fin(c); });
    connect(p, &QProcess::errorOccurred, this, [fin](QProcess::ProcessError e) { if (e == QProcess::FailedToStart) fin(127); });
    p->start(cmd.first(), cmd.mid(1));
    return id;
}
void Sys::stopStream(int id) { if (auto *p = m_streams.value(id)) p->closeWriteChannel(); }
void Sys::detach(const QStringList &cmd) { if (!cmd.isEmpty()) QProcess::startDetached(cmd.first(), cmd.mid(1), QDir::homePath()); }
QString Sys::read(const QString &path) const { QFile f(path); return f.open(QIODevice::ReadOnly) ? QString::fromUtf8(f.readAll()) : QString(); }
bool Sys::exists(const QString &path) const { return QFile::exists(path); }
QString Sys::home() const { return QDir::homePath(); }
bool Sys::write(const QString &path, const QString &text)
{
    QDir().mkpath(QFileInfo(path).path());
    QSaveFile f(path);
    if (!f.open(QIODevice::WriteOnly)) return false;
    f.write(text.toUtf8());
    return f.commit();
}
QStringList Sys::list(const QString &dir, const QStringList &patterns) const
{
    QStringList out;
    for (const auto &i : QDir(dir).entryInfoList(patterns, QDir::Files | QDir::Dirs | QDir::NoDotAndDotDot, QDir::Name | QDir::IgnoreCase))
        out << i.filePath();
    return out;
}

// Frosted glass: hand KWin the rounded areas behind which it should blur. rects = [[x,y,w,h,r],...]
void Sys::blur(QWindow *w, const QVariantList &rects)
{
    if (!w) return;
    QRegion reg;
    for (const auto &v : rects) {
        const auto r = v.toList();
        if (r.size() < 5 || r[2].toDouble() < 2 || r[3].toDouble() < 2) continue;
        // One strip per row, rounded inwards, so the blur never shows past the panel's smooth corners.
        const double in = r.size() > 5 ? r[5].toDouble() : 0;
        const double x = r[0].toDouble() + in, y = r[1].toDouble() + in, w2 = r[2].toDouble() - 2 * in, h = r[3].toDouble() - 2 * in;
        const double rad = qMin(qMax(0.0, r[4].toDouble() - in), qMin(w2, h) / 2);
        const int edge = qCeil(rad);
        for (int i = 0; i < edge; ++i) {
            const double d = rad - i, cut = rad - std::sqrt(qMax(0.0, rad * rad - d * d));
            const int l = qCeil(x + cut), rt = qFloor(x + w2 - cut);
            if (rt <= l) continue;
            reg += QRect(l, qRound(y) + i, rt - l, 1);
            reg += QRect(l, qRound(y + h) - 1 - i, rt - l, 1);
        }
        reg += QRect(qCeil(x), qRound(y) + edge, qFloor(x + w2) - qCeil(x), qMax(0, qRound(h) - 2 * edge));
    }
    // The compositor applies the blur with the window's next frame. Sending it while that frame is handed over, and not
    // earlier, keeps the frost and the panel together in every step of an animation.
    auto *q = qobject_cast<QQuickWindow *>(w);
    if (!q || reg.isEmpty() || !m_blurred.contains(w)) { // on, off, or an ordinary window: at once
        m_blur.remove(w);
        if (reg.isEmpty()) m_blurred.remove(w); else m_blurred.insert(w);
        KWindowEffects::enableBlurBehind(w, !reg.isEmpty(), reg);
    } else m_blur.insert(w, reg);
    if (!q || m_known.contains(w)) return;
    m_known.insert(w);
    connect(q, &QQuickWindow::beforeSynchronizing, this, [this, w] { if (const auto i = m_blur.find(w); i != m_blur.end()) { KWindowEffects::enableBlurBehind(w, true, *i); m_blur.erase(i); } }, Qt::DirectConnection);
    connect(q, &QObject::destroyed, this, [this, w] { m_known.remove(w); m_blur.remove(w); m_blurred.remove(w); });
}

static int conv(int n, const pam_message **msg, pam_response **resp, void *data)
{
    auto *r = static_cast<pam_response *>(calloc(n, sizeof(pam_response)));
    for (int i = 0; i < n; ++i)
        if (msg[i]->msg_style == PAM_PROMPT_ECHO_OFF || msg[i]->msg_style == PAM_PROMPT_ECHO_ON)
            r[i].resp = strdup(static_cast<QByteArray *>(data)->constData());
    *resp = r;
    return PAM_SUCCESS;
}
void Sys::checkPassword(const QString &pw, const QJSValue &cb)
{
    QPointer<QJSEngine> eng = qjsEngine(this);
    const QByteArray user = loginName().toLocal8Bit();
    auto ok = std::make_shared<bool>(false);
    auto *t = QThread::create([user, pw, ok] {
        QByteArray d = pw.toUtf8();
        pam_conv c{conv, &d};
        pam_handle_t *h = nullptr;
        if (pam_start("keraos-lock", user.constData(), &c, &h) != PAM_SUCCESS) return;
        *ok = pam_authenticate(h, 0) == PAM_SUCCESS;
        pam_end(h, 0);
    });
    connect(t, &QThread::finished, this, [t, ok, cb, eng] { t->deleteLater(); if (eng) cb.call({*ok}); });
    t->start();
}

int Sys::auth(const QVariantMap &q, const QJSValue &cb)
{
    static int last = 0;
    const int id = ++last;
    auto *s = new QLocalSocket(this);
    m_auth.insert(id, s);
    QPointer<QJSEngine> eng = qjsEngine(this);
    auto done = std::make_shared<bool>(false);
    auto tell = [cb, eng, done](const QVariantMap &m) { if (*done) return; if (m.contains("ok")) *done = true; if (eng) cb.call({eng->toScriptValue(m)}); };
    connect(s, &QLocalSocket::connected, this, [s, q] { s->write(QJsonDocument(QJsonObject::fromVariantMap(q)).toJson(QJsonDocument::Compact) + '\n'); });
    connect(s, &QLocalSocket::readyRead, this, [s, tell] { while (s->canReadLine()) tell(QJsonDocument::fromJson(s->readLine()).object().toVariantMap()); });
    auto end = [this, id, s, tell] { if (!m_auth.remove(id)) return; tell({{"ok", false}, {"why", "service"}}); s->deleteLater(); };
    connect(s, &QLocalSocket::disconnected, this, end);
    connect(s, &QLocalSocket::errorOccurred, this, [end](QLocalSocket::LocalSocketError e) { if (e != QLocalSocket::PeerClosedError) end(); });
    s->connectToServer("/run/keraos/auth.sock");
    return id;
}
void Sys::authStop(int id) { if (auto *s = m_auth.take(id)) { s->disconnect(this); s->abort(); s->deleteLater(); } }

static QVariant kwinProp(const QString &path, const QString &prop)
{
    auto m = QDBusMessage::createMethodCall("org.kde.KWin", path, "org.freedesktop.DBus.Properties", "Get");
    m << QString(path.endsWith("InputDevice") ? "org.kde.KWin.InputDeviceManager" : "org.kde.KWin.InputDevice") << prop;
    QDBusReply<QVariant> r = QDBusConnection::sessionBus().call(m, QDBus::Block, 500);
    return r.isValid() ? r.value() : QVariant();
}
QVariantList Sys::touchpads() const
{
    QVariantList out;
    for (const auto &n : kwinProp("/org/kde/KWin/InputDevice", "devicesSysNames").toStringList()) {
        const QString p = "/org/kde/KWin/InputDevice/" + n;
        const bool tp = kwinProp(p, "touchpad").toBool(), ts = kwinProp(p, "touch").toBool();
        if (!tp && !ts && !kwinProp(p, "pointer").toBool()) continue;
        out << QVariantMap{{"id", n}, {"name", kwinProp(p, "name")}, {"touchpad", tp}, {"touch", ts},
            {"tap", kwinProp(p, "tapToClick")}, {"natural", kwinProp(p, "naturalScroll")},
            {"speed", kwinProp(p, "pointerAcceleration")}, {"enabled", kwinProp(p, "enabled")},
            {"typing", kwinProp(p, "disableWhileTyping")}};
    }
    return out;
}
void Sys::setInput(const QString &dev, const QString &prop, const QVariant &v)
{
    auto m = QDBusMessage::createMethodCall("org.kde.KWin", "/org/kde/KWin/InputDevice/" + dev, "org.freedesktop.DBus.Properties", "Set");
    m << QString("org.kde.KWin.InputDevice") << prop << QVariant::fromValue(QDBusVariant(v));
    QDBusConnection::sessionBus().asyncCall(m);
}

typedef QMap<QString, QVariantMap> IfMap;
typedef QMap<QDBusObjectPath, IfMap> ObjMap;
Q_DECLARE_METATYPE(IfMap)
Q_DECLARE_METATYPE(ObjMap)
static ObjMap bluez()
{
    static bool once = (qDBusRegisterMetaType<IfMap>(), qDBusRegisterMetaType<ObjMap>(), true);
    Q_UNUSED(once)
    if (!QDBusConnection::systemBus().interface()->isServiceRegistered("org.bluez")) return {};
    QDBusReply<ObjMap> r = QDBusConnection::systemBus().call(QDBusMessage::createMethodCall("org.bluez", "/", "org.freedesktop.DBus.ObjectManager", "GetManagedObjects"), QDBus::Block, 800);
    return r.isValid() ? r.value() : ObjMap();
}
QVariantMap Sys::btState() const
{
    const auto objs = bluez();
    for (auto i = objs.begin(); i != objs.end(); ++i)
        if (i->contains("org.bluez.Adapter1")) {
            const auto a = i->value("org.bluez.Adapter1");
            return {{"present", true}, {"on", a.value("Powered")}, {"scanning", a.value("Discovering")}, {"path", i.key().path()}};
        }
    return {{"present", false}, {"on", false}};
}
QVariantList Sys::btDevices() const
{
    QVariantList l;
    const auto objs = bluez();
    for (auto i = objs.begin(); i != objs.end(); ++i) {
        if (!i->contains("org.bluez.Device1")) continue;
        const auto d = i->value("org.bluez.Device1");
        if (!d.contains("Name")) continue;
        l << QVariantMap{{"path", i.key().path()}, {"name", d.value("Alias")}, {"icon", d.value("Icon")}, {"paired", d.value("Paired")}, {"connected", d.value("Connected")}};
    }
    return l;
}
void Sys::btCall(const QString &path, const QString &method)
{
    const QString ifc = method.contains("Discovery") ? "org.bluez.Adapter1" : "org.bluez.Device1";
    QDBusConnection::systemBus().asyncCall(QDBusMessage::createMethodCall("org.bluez", path, ifc, method), 40000);
}
void Sys::btPower(bool on)
{
    if (on) detach({"rfkill", "unblock", "bluetooth"});
    auto m = QDBusMessage::createMethodCall("org.bluez", btState().value("path").toString(), "org.freedesktop.DBus.Properties", "Set");
    m << QString("org.bluez.Adapter1") << QString("Powered") << QVariant::fromValue(QDBusVariant(on));
    QTimer::singleShot(on ? 400 : 0, this, [m] { QDBusConnection::systemBus().asyncCall(m); });
}
bool Sys::canBlur() const { return KWindowEffects::isEffectAvailable(KWindowEffects::BlurBehind); }
