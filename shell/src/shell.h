// SPDX-License-Identifier: GPL-3.0-only
// Shell-only services: notifications, layer-shell helpers, shortcuts.
#pragma once
#include <QModelIndex>
#include <QObject>
#include <QQuickWindow>
#include <QVariant>
#include <QDBusContext>
namespace TaskManager { class TasksModel; }
class Notifier : public QObject, protected QDBusContext {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.freedesktop.Notifications")
public:
    using QObject::QObject;
public Q_SLOTS:
    Q_SCRIPTABLE QStringList GetCapabilities() { return {"body", "actions", "icon-static"}; }
    Q_SCRIPTABLE QString GetServerInformation(QString &vendor, QString &version, QString &spec) { vendor = "KeraOS"; version = "1.0"; spec = "1.2"; return "KeraOS Shell"; }
    Q_SCRIPTABLE void CloseNotification(uint id) { Q_EMIT closeRequested(id); Q_EMIT NotificationClosed(id, 3); }
    Q_SCRIPTABLE uint Notify(const QString &app, uint replaces, const QString &icon, const QString &summary, const QString &body, const QStringList &actions, const QVariantMap &hints, int timeout);
public:
    Q_INVOKABLE void invoke(uint id, const QString &a) { Q_EMIT ActionInvoked(id, a); Q_EMIT NotificationClosed(id, 2); }
    Q_INVOKABLE void dismissed(uint id) { Q_EMIT NotificationClosed(id, 2); }
Q_SIGNALS:
    Q_SCRIPTABLE void NotificationClosed(uint id, uint reason);
    Q_SCRIPTABLE void ActionInvoked(uint id, const QString &key);
    void posted(const QVariantMap &n);
    void closeRequested(uint id);
private:
    uint m_id = 0;
};
class Shell : public QObject {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.keraos.Shell")
public:
    explicit Shell(QObject *p = nullptr);
    Q_INVOKABLE void layer(QQuickWindow *w, const QString &name, int layer, int anchors, int zone, int keyboard);
    Q_INVOKABLE void keyboard(QQuickWindow *w, int mode);
    Q_INVOKABLE void mask(QWindow *w, const QVariantList &rect);
    Q_INVOKABLE void logout();
    Q_INVOKABLE void windowAction(const QString &shortcut); // a KWin shortcut by name, for the active window
    Q_INVOKABLE QRect activeGeometry() const;
    Q_INVOKABLE bool softwareGraphics(); // true without a real graphics driver
    static TaskManager::TasksModel *tasks;
    Q_INVOKABLE void margins(QQuickWindow *w, int l, int t, int r, int b);
public Q_SLOTS:
    Q_SCRIPTABLE void toggleStart() { Q_EMIT startRequested(); }
    Q_SCRIPTABLE void quickSettings() { Q_EMIT quickRequested(); }
    Q_INVOKABLE QString windowIcon(const QModelIndex &task) const; // the icon the window itself brought along
    Q_INVOKABLE void trim(); // hand freed memory back to the system
    Q_SCRIPTABLE void stepAside(bool on) { Q_EMIT asideRequested(on); } // the installer needs the whole height of a low screen
    Q_SCRIPTABLE void lock() { Q_EMIT lockRequested(); }
    Q_SCRIPTABLE void screenshot() { Q_EMIT shotRequested(); }
    Q_SCRIPTABLE void clipboard() { Q_EMIT clipRequested(); }
    Q_SCRIPTABLE void snap() { Q_EMIT snapRequested(); } // from the window frame, when the pointer rests on maximise
Q_SIGNALS:
    void shotRequested(); void clipRequested(); void snapRequested(); void startRequested(); void quickRequested(); void lockRequested(); void asideRequested(bool on); void osd(const QString &kind); void mediaKey(const QString &k);
};
