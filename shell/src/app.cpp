// SPDX-License-Identifier: GPL-3.0-only
// kera-app <settings|files|tasks> [args]: the built-in KeraOS applications.
#include "apps.h"
#include "files.h"
#include "icons.h"
#include "media.h"
#include "procs.h"
#include "sys.h"
#include "uicache.h"
#include <QApplication>
#include <QDir>
#include <QQmlApplicationEngine>
#include <QQmlContext>

int main(int c, char **v)
{
    if (c > 1 && !qstrcmp(v[1], "--check")) return 0;
    useUiCache();
    qputenv("QML_DISABLE_DISTANCEFIELD", "0");
    QApplication a(c, v);
    const QString m = a.arguments().value(1, "settings");
    const QHash<QString, QString> t{{"settings", "SettingsApp"}, {"files", "FilesApp"}, {"tasks", "TasksApp"}, {"calc", "CalcApp"},
        {"notes", "NotesApp"}, {"devices", "DevicesApp"}, {"store", "StoreApp"}, {"install", "InstallApp"}, {"photos", "PhotosApp"}, {"news", "NewsApp"}, {"report", "ReportApp"}, {"rescue", "RescueApp"}, {"write", "WriteApp"}};
    if (!t.contains(m)) return 2;
    a.setApplicationName("kera-" + m);
    a.setDesktopFileName(m == "news" ? "kera-settings" : "kera-" + m); // What’s new belongs to Settings in the dock
    a.setFont(QFont("Google Sans Flex", 10));
    a.setWindowIcon(QIcon("/usr/share/keraos/icons/kera-" + m + ".svg"));
    qputenv("QT_QUICK_CONTROLS_STYLE", "Basic");
    Sys sys; Apps apps; Files files; Procs procs; Media media;
    QQmlApplicationEngine e;
    e.addImageProvider("icon", new IconProvider);
    auto *x = e.rootContext();
    x->setContextProperty("Sys", &sys); x->setContextProperty("Apps", &apps); x->setContextProperty("FileOps", &files); x->setContextProperty("Procs", &procs); x->setContextProperty("Media", &media);
    QString arg = a.arguments().value(2);
    if (arg.startsWith("file://")) arg = QUrl(arg).toLocalFile();
    if (arg == "trash:") arg = files.trashPath();
    x->setContextProperty("Arg", arg);
    x->setContextProperty("HomePath", QDir::homePath());
    e.load(QUrl("qrc:/kera/" + t[m] + ".qml"));
    return e.rootObjects().isEmpty() ? 1 : a.exec();
}
