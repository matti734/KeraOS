// SPDX-License-Identifier: GPL-3.0-only
// KeraOS system backend: settings, power, audio, processes and PAM, exposed to QML as `Sys`.
#pragma once
#include <QHash>
#include <QRegion>
#include <QSet>
#include <QObject>
#include <QColor>
#include <QDBusMessage>
#include <QFileSystemWatcher>
#include <QJSValue>
#include <QTimer>
#include <QVariant>
#include <QWindow>
class Sys : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool dark READ dark WRITE setDark NOTIFY themeChanged)
    Q_PROPERTY(QVariantMap prefs READ prefs NOTIFY prefsChanged)
    Q_PROPERTY(bool hasBattery READ hasBattery NOTIFY batteryChanged)
    Q_PROPERTY(int battery MEMBER m_pct NOTIFY batteryChanged)
    Q_PROPERTY(bool charging MEMBER m_charging NOTIFY batteryChanged)
    Q_PROPERTY(bool plugged MEMBER m_plugged NOTIFY batteryChanged)
    Q_PROPERTY(int batterySeconds MEMBER m_secs NOTIFY batteryChanged)
    Q_PROPERTY(int batteryHealth MEMBER m_health NOTIFY batteryChanged)
    Q_PROPERTY(int batteryCycles MEMBER m_cycles NOTIFY batteryChanged)
    Q_PROPERTY(bool hasBacklight READ hasBacklight CONSTANT)
    Q_PROPERTY(qreal brightness READ brightness WRITE setBrightness NOTIFY brightnessChanged)
    Q_PROPERTY(qreal volume READ volume WRITE setVolume NOTIFY volumeChanged)
    Q_PROPERTY(bool muted READ muted WRITE setMuted NOTIFY volumeChanged)
    Q_PROPERTY(QVariantMap net MEMBER m_net NOTIFY netChanged)
    Q_PROPERTY(QString userName READ userName NOTIFY userChanged)
    Q_PROPERTY(bool canBlur READ canBlur NOTIFY blurChanged)
    Q_PROPERTY(QString loginName READ loginName CONSTANT)
    Q_PROPERTY(bool installed READ installed CONSTANT)
    Q_PROPERTY(QString home READ home CONSTANT)
    Q_PROPERTY(QString runtime READ runtime CONSTANT)
public:
    explicit Sys(QObject *parent = nullptr);
    bool dark() const;
    void setDark(bool d);
    QVariantMap prefs() const { return m_prefs; }
    bool hasBattery() const { return m_hasBat; }
    bool hasBacklight() const { return !m_bl.isEmpty(); }
    qreal brightness() const { return m_bright; }
    void setBrightness(qreal v);
    qreal volume() const { return m_vol; }
    void setVolume(qreal v);
    bool muted() const { return m_muted; }
    void setMuted(bool m);
    QString userName() const;
    QString loginName() const;
    QString runtime() const { return qEnvironmentVariable("XDG_RUNTIME_DIR", "/tmp"); }
    Q_INVOKABLE void setPref(const QString &k, const QVariant &v);
    Q_INVOKABLE void run(const QStringList &cmd, const QJSValue &cb = QJSValue(), const QString &input = QString());
    // a long job: onLine gets each line it prints, done the exit code. stopStream closes its input, which asks it to stop.
    Q_INVOKABLE int stream(const QStringList &cmd, const QJSValue &onLine, const QJSValue &done);
    Q_INVOKABLE void stopStream(int id);
    Q_INVOKABLE void detach(const QStringList &cmd);
    Q_INVOKABLE QString read(const QString &path) const;
    Q_INVOKABLE bool exists(const QString &path) const;
    Q_INVOKABLE bool write(const QString &path, const QString &text);
    Q_INVOKABLE QStringList list(const QString &dir, const QStringList &patterns = {}) const;
    bool installed() const { return exists("/etc/keraos/installed"); }
    QString home() const;
    Q_INVOKABLE void blur(QWindow *w, const QVariantList &rects); // takes effect together with the next frame of this window
    Q_INVOKABLE void checkPassword(const QString &pw, const QJSValue &cb);
    // Pattern and face unlock (kera-auth). cb gets every answer as an object; the last one has "ok". Returns an id for authStop.
    Q_INVOKABLE int auth(const QVariantMap &request, const QJSValue &cb);
    Q_INVOKABLE void authStop(int id);
    Q_INVOKABLE void refreshNet();
    Q_INVOKABLE void refreshVolume();
    Q_INVOKABLE void refreshUser() { Q_EMIT userChanged(); }
    Q_INVOKABLE QVariantList touchpads() const;
    Q_INVOKABLE void setInput(const QString &dev, const QString &prop, const QVariant &v);
    Q_INVOKABLE QVariantList btDevices() const;
    Q_INVOKABLE QVariantMap btState() const;
    Q_INVOKABLE void btCall(const QString &path, const QString &method);
    Q_INVOKABLE void btPower(bool on);
    void applyTheme();
    bool canBlur() const;
public Q_SLOTS:
    void upowerChanged();
    void netChangedSoon() { m_netSoon.start(); }
Q_SIGNALS:
    void themeChanged(); void prefsChanged(); void batteryChanged(); void brightnessChanged();
    void volumeChanged(); void netChanged(); void userChanged(); void btChanged(); void blurChanged();
private:
    QHash<QWindow *, QRegion> m_blur; QSet<QWindow *> m_known, m_blurred;
    QHash<int, class QLocalSocket *> m_auth;
    QHash<int, class QProcess *> m_streams; int m_streamId = 0;
    void load();
    QString m_conf, m_bl;
    QVariantMap m_prefs, m_net;
    QFileSystemWatcher m_watch;
    bool m_hasBat = false, m_charging = false, m_plugged = false, m_muted = false;
    int m_pct = 0, m_secs = 0, m_health = 0, m_cycles = 0, m_blMax = 1;
    qreal m_bright = 1, m_vol = 0.5;
    int signal() const;
    QTimer m_netT, m_netSoon;
};
