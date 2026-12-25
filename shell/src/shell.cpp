// SPDX-License-Identifier: GPL-3.0-only
// kera-shell: wallpaper, taskbar, start menu, quick settings, lock screen and setup.
#include "shell.h"
#include "apps.h"
#include "icons.h"
#include "media.h"
#include "polkit.h"
#include "shot.h"
#include "terrain.h"
#include "sys.h"
#include "uicache.h"
#include <QTimer>
#include <malloc.h>
#include <QOffscreenSurface>
#include <QOpenGLContext>
#include <QOpenGLFunctions>
#include <KGlobalAccel>
#include <LayerShellQt/Shell>
#include <LayerShellQt/Window>
#include <QAction>
#include <QApplication>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusPendingCall>
#include <QQmlApplicationEngine>
#include <QPixmapCache>
#include <QQmlContext>
#include <taskmanager/abstracttasksmodel.h>
#include <taskmanager/tasksmodel.h>
TaskManager::TasksModel *Shell::tasks = nullptr;
uint Notifier::Notify(const QString &app, uint rep, const QString &icon, const QString &sum, const QString &body, const QStringList &act, const QVariantMap &h, int to)
{
    const uint id = rep ? rep : ++m_id;
    Q_EMIT posted({{"id", id}, {"app", app}, {"icon", icon.isEmpty() ? h.value("desktop-entry").toString() : icon}, {"title", sum}, {"body", body}, {"actions", act}, {"timeout", to}});
    return id;
}
Shell::Shell(QObject *p) : QObject(p)
{
    auto key = [this](const QString &n, const QList<QKeySequence> &k, auto fn) {
        auto *a = new QAction(n, this); a->setObjectName(n); a->setProperty("componentName", "kera-shell");
        KGlobalAccel::self()->setDefaultShortcut(a, k); KGlobalAccel::self()->setShortcut(a, k, KGlobalAccel::NoAutoloading);
        connect(a, &QAction::triggered, this, fn);
    };
    key("Start", {QKeySequence(Qt::Key_Meta), QKeySequence(Qt::ALT | Qt::Key_F1)}, [this] { Q_EMIT startRequested(); });
    key("Lock", {QKeySequence(Qt::META | Qt::Key_L), QKeySequence(Qt::Key_ScreenSaver)}, [this] { Q_EMIT lockRequested(); });
    key("Quick settings", {QKeySequence(Qt::META | Qt::Key_A)}, [this] { Q_EMIT quickRequested(); });
    key("Search", {QKeySequence(Qt::META | Qt::Key_S)}, [this] { Q_EMIT startRequested(); });
    key("Clipboard", {QKeySequence(Qt::META | Qt::Key_V)}, [this] { Q_EMIT clipRequested(); });
    key("Screenshot", {QKeySequence(Qt::Key_Print), QKeySequence(Qt::META | Qt::SHIFT | Qt::Key_S)}, [this] { Q_EMIT shotRequested(); });
    key("Window layouts", {QKeySequence(Qt::META | Qt::Key_Z)}, [this] { Q_EMIT snapRequested(); });
    key("Files", {QKeySequence(Qt::META | Qt::Key_E)}, [this] { Q_EMIT mediaKey("files"); });
    key("Settings", {QKeySequence(Qt::META | Qt::Key_I)}, [this] { Q_EMIT mediaKey("settings"); });
    key("Task Manager", {QKeySequence(Qt::CTRL | Qt::SHIFT | Qt::Key_Escape)}, [this] { Q_EMIT mediaKey("tasks"); });
    key("Volume up", {QKeySequence(Qt::Key_VolumeUp)}, [this] { Q_EMIT mediaKey("volup"); });
    key("Volume down", {QKeySequence(Qt::Key_VolumeDown)}, [this] { Q_EMIT mediaKey("voldown"); });
    key("Mute", {QKeySequence(Qt::Key_VolumeMute)}, [this] { Q_EMIT mediaKey("mute"); });
    key("Brightness up", {QKeySequence(Qt::Key_MonBrightnessUp)}, [this] { Q_EMIT mediaKey("brup"); });
    key("Brightness down", {QKeySequence(Qt::Key_MonBrightnessDown)}, [this] { Q_EMIT mediaKey("brdown"); });
}
void Shell::layer(QQuickWindow *w, const QString &name, int layer, int anchors, int zone, int kb)
{
    auto *l = LayerShellQt::Window::get(w);
    l->setScope(name);
    l->setLayer(LayerShellQt::Window::Layer(layer));
    l->setAnchors(LayerShellQt::Window::Anchors(anchors));
    l->setExclusiveZone(zone);
    l->setKeyboardInteractivity(LayerShellQt::Window::KeyboardInteractivity(kb));
}
void Shell::keyboard(QQuickWindow *w, int m) { LayerShellQt::Window::get(w)->setKeyboardInteractivity(LayerShellQt::Window::KeyboardInteractivity(m)); w->requestUpdate(); }
void Shell::mask(QWindow *w, const QVariantList &r) // x, y, width, height, and again for more areas
{
    QRegion g;
    for (int i = 0; i + 3 < r.size(); i += 4) g += QRect(r[i].toInt(), r[i + 1].toInt(), qMax(1, r[i + 2].toInt()), qMax(1, r[i + 3].toInt()));
    if (w) w->setMask(g);
}
void Shell::windowAction(const QString &n)
{
    auto m = QDBusMessage::createMethodCall("org.kde.kglobalaccel", "/component/kwin", "org.kde.kglobalaccel.Component", "invokeShortcut");
    QDBusConnection::sessionBus().asyncCall(m << n);
}
QRect Shell::activeGeometry() const { return tasks ? tasks->activeTask().data(TaskManager::AbstractTasksModel::Geometry).toRect() : QRect(); }
bool Shell::softwareGraphics()
{
    static const bool soft = [] {
        QOpenGLContext c; QOffscreenSurface s; s.create();
        if (!c.create() || !c.makeCurrent(&s)) return true;
        const QByteArray r = reinterpret_cast<const char *>(c.functions()->glGetString(GL_RENDERER)); c.doneCurrent();
        return r.contains("llvmpipe") || r.contains("softpipe") || r.contains("SWR");
    }();
    return soft;
}
QString Shell::windowIcon(const QModelIndex &t) const
{
    const QIcon ic = t.data(Qt::DecorationRole).value<QIcon>();
    if (ic.isNull()) return {};
    static const QStringList generic{"wayland", "xorg", "application-x-executable", "wine"};
    if (generic.contains(ic.name())) return {};
    if (!ic.name().isEmpty() && IconProvider::known(ic.name())) return ic.name();
    const QPixmap px = ic.pixmap(QSize(256, 256), 1.0);
    if (px.isNull()) return {};
    const QString key = "win:" + QString::number(ic.cacheKey());
    QMutexLocker l(&IconProvider::lock());
    if (IconProvider::windowIcons().size() > 64) IconProvider::windowIcons().clear();
    IconProvider::windowIcons().insert(key, px);
    return key;
}
void Shell::trim() { QPixmapCache::clear(); malloc_trim(0); }
void Shell::logout() { QDBusConnection::sessionBus().asyncCall(QDBusMessage::createMethodCall("org.kde.KWin", "/Session", "org.kde.KWin.Session", "quit")); }
int main(int c, char **v)
{
    if (c > 1 && !qstrcmp(v[1], "--check")) return 0; // kera-update: do all the libraries still load?
    useUiCache();
    qputenv("QT_QUICK_CONTROLS_STYLE", "Basic");
    QApplication a(c, v);
    a.setQuitOnLastWindowClosed(false);
    a.setApplicationName("kera-shell"); a.setDesktopFileName("kera-shell");
    a.setFont(QFont("Google Sans Flex", 10));
    Sys sys; Apps apps; Shell shell; Notifier notify; Media media;
    sys.applyTheme();
    auto bus = QDBusConnection::sessionBus();
    bus.registerObject("/Shell", &shell, QDBusConnection::ExportScriptableSlots);
    bus.registerService("org.keraos.shell");
    bus.registerObject("/org/freedesktop/Notifications", &notify, QDBusConnection::ExportScriptableSlots | QDBusConnection::ExportScriptableSignals);
    bus.registerService("org.freedesktop.Notifications");
    TaskManager::TasksModel tasks; Shell::tasks = &tasks; Shot shot;
    tasks.setFilterByActivity(false); tasks.setFilterByScreen(false); tasks.setFilterByVirtualDesktop(false);
    tasks.setSortMode(TaskManager::TasksModel::SortManual); tasks.setLaunchInPlace(true); tasks.setSeparateLaunchers(false);
    tasks.setGroupMode(TaskManager::TasksModel::GroupApplications); tasks.setGroupInline(false);
    tasks.setLauncherList({"applications:kera-files.desktop", "applications:firefox.desktop", "applications:kera-store.desktop", "applications:kera-settings.desktop", "applications:kera-tasks.desktop", "applications:kera-notes.desktop", "applications:org.kde.konsole.desktop"});
    tasks.classBegin(); tasks.componentComplete();
    PolkitAgent polkit;
    QQmlApplicationEngine e;
    e.addImageProvider("icon", new IconProvider); e.addImageProvider("shot", new ShotProvider); e.addImageProvider("terrain", new TerrainProvider);
    auto *x = e.rootContext();
    x->setContextProperty("Sys", &sys); x->setContextProperty("Apps", &apps); x->setContextProperty("Surface", &shell); x->setContextProperty("Notify", &notify); x->setContextProperty("Media", &media); x->setContextProperty("Tasks", &tasks); x->setContextProperty("Polkit", &polkit); x->setContextProperty("Shot", &shot);
    e.load(QUrl("qrc:/kera/Shell.qml"));
    QTimer::singleShot(120000, &a, tidyUiCache);
    return e.rootObjects().isEmpty() ? 1 : a.exec();
}
void Shell::margins(QQuickWindow *w, int l, int t, int r, int b) { LayerShellQt::Window::get(w)->setMargins(QMargins(l, t, r, b)); }
