// SPDX-License-Identifier: GPL-3.0-only
#include "files.h"
#include <QCollator>
#include <QDateTime>
#include <QDesktopServices>
#include <QDir>
#include <QFile>
#include <QMimeDatabase>
#include <QProcess>
#include <QSettings>
#include <QStandardPaths>
#include <QStorageInfo>
#include <QUrl>
static QString human(qint64 b)
{
    if (b < 1000) return QString::number(b) + " bytes";
    const char *u[] = {"KB", "MB", "GB", "TB"};
    double v = b / 1000.0; int i = 0;
    while (v >= 1000 && i < 3) { v /= 1000; ++i; }
    return QString::number(v, 'f', v < 10 ? 1 : 0) + ' ' + u[i];
}
Files::Files(QObject *p) : QObject(p)
{
    m_t.setSingleShot(true); m_t.setInterval(150);
    connect(&m_w, &QFileSystemWatcher::directoryChanged, &m_t, qOverload<>(&QTimer::start));
    connect(&m_t, &QTimer::timeout, this, &Files::refresh);
    connect(this, &Files::hiddenChanged, this, &Files::refresh);
}
QString Files::trashPath() const { return QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation) + "/Trash/files"; }
void Files::setPath(const QString &p)
{
    const QString c = QDir::cleanPath(p);
    if (c == trashPath()) QDir().mkpath(c);
    const QFileInfo fi(c);
    if (!fi.isDir()) return fail("That folder doesn’t exist anymore.");
    if (!fi.isReadable()) return fail("You don’t have permission to open this folder.");
    if (c == m_path) return refresh();
    if (!m_path.isEmpty()) m_w.removePath(m_path);
    m_path = c; m_w.addPath(c);
    Q_EMIT pathChanged();
    refresh();
}
void Files::refresh()
{
    QVariantList out;
    static QMimeDatabase db;
    QDir::Filters f = QDir::AllEntries | QDir::NoDotAndDotDot | QDir::System;
    if (m_hidden) f |= QDir::Hidden;
    auto l = QDir(m_path).entryInfoList(f);
    QCollator c; c.setNumericMode(true); c.setCaseSensitivity(Qt::CaseInsensitive);
    std::sort(l.begin(), l.end(), [&c](const QFileInfo &a, const QFileInfo &b) { return a.isDir() != b.isDir() ? a.isDir() : c.compare(a.fileName(), b.fileName()) < 0; });
    for (const auto &i : l) {
        const auto m = db.mimeTypeForFile(i, QMimeDatabase::MatchExtension);
        const QString n = m.name(), suf = i.suffix().toLower();
        QString kind = "file";
        if (i.isDir()) kind = "folder";
        else if (n.startsWith("image/")) kind = "image";
        else if (n.startsWith("video/")) kind = "video";
        else if (n.startsWith("audio/")) kind = "audio";
        else if (suf == "exe" || suf == "msi") kind = "windows";
        else if (n == "application/pdf") kind = "pdf";
        else if (n.contains("zip") || n.contains("compressed") || n.contains("tar") || n.contains("debian")) kind = "archive";
        else if (m.inherits("text/plain")) kind = "text";
        out << QVariantMap{{"name", i.fileName()}, {"path", i.absoluteFilePath()}, {"dir", i.isDir()}, {"kind", kind},
            {"size", i.isDir() ? QString() : human(i.size())}, {"date", i.lastModified().toString("d MMM yyyy, HH:mm")}, {"type", i.isDir() ? "Folder" : m.comment()}};
    }
    m_entries = out;
    Q_EMIT entriesChanged();
}
QVariantList Files::places() const
{
    QVariantList l{QVariantMap{{"name", "Home"}, {"path", QDir::homePath()}, {"icon", "home"}}};
    const QList<std::tuple<QString, QStandardPaths::StandardLocation, QString>> std{
        {"Desktop", QStandardPaths::DesktopLocation, "desktop_windows"}, {"Documents", QStandardPaths::DocumentsLocation, "description"},
        {"Downloads", QStandardPaths::DownloadLocation, "download"}, {"Pictures", QStandardPaths::PicturesLocation, "image"},
        {"Music", QStandardPaths::MusicLocation, "music_note"}, {"Videos", QStandardPaths::MoviesLocation, "movie"}};
    for (const auto &[n, loc, ic] : std) { const auto p = QStandardPaths::writableLocation(loc); if (p != QDir::homePath() && QFile::exists(p)) l << QVariantMap{{"name", n}, {"path", p}, {"icon", ic}}; }
    l << QVariantMap{{"name", "Trash"}, {"path", trashPath()}, {"icon", "delete"}};
    l << QVariantMap{{"name", "KeraOS"}, {"path", "/"}, {"icon", "hard_drive"}, {"drive", true}};
    for (const auto &s : QStorageInfo::mountedVolumes())
        if (s.rootPath().startsWith("/media/") || s.rootPath().startsWith("/run/media/") || s.rootPath().startsWith("/mnt/"))
            l << QVariantMap{{"name", s.displayName()}, {"path", s.rootPath()}, {"icon", "usb"}, {"drive", true}};
    return l;
}
QVariantMap Files::space(const QString &p) const
{
    const QStorageInfo s(p);
    return {{"free", human(s.bytesAvailable())}, {"total", human(s.bytesTotal())}, {"used", s.bytesTotal() ? 1.0 - double(s.bytesAvailable()) / s.bytesTotal() : 0}};
}
void Files::open(const QString &file)
{
    const QFileInfo i(file);
    if (i.isDir()) return setPath(file);
    const QString s = i.suffix().toLower();
    if (s == "exe" || s == "msi") { QProcess::startDetached("/usr/lib/keraos/run-windows", {file}, i.path()); return; }
    if (s == "appimage") { QFile::setPermissions(file, i.permissions() | QFile::ExeOwner); QProcess::startDetached(file, {}, i.path()); return; }
    QProcess::startDetached("xdg-open", {file});
}
bool Files::mkdir(const QString &name)
{
    QString n = name.trimmed();
    if (n.isEmpty() || n.contains('/')) { fail("Folder names can’t be empty or contain “/”."); return false; }
    if (!QDir(m_path).mkdir(n)) { fail(QFile::exists(m_path + '/' + n) ? "Something with that name already exists here." : "The folder couldn’t be created here."); return false; }
    return true;
}
bool Files::rename(const QString &file, const QString &name)
{
    const QString to = QFileInfo(file).path() + '/' + name.trimmed();
    if (to == file) return true;
    if (name.trimmed().isEmpty() || name.contains('/')) { fail("Names can’t be empty or contain “/”."); return false; }
    if (QFile::exists(to)) { fail("Something with that name already exists here."); return false; }
    if (!QFile::rename(file, to)) { fail("It couldn’t be renamed."); return false; }
    return true;
}
void Files::trash(const QStringList &files)
{
    for (const auto &f : files) if (!QFile::moveToTrash(f)) { fail(QFileInfo(f).fileName() + " couldn’t be moved to Trash."); break; }
    refresh();
}
static bool rmAny(const QString &f) { const QFileInfo i(f); return i.isDir() && !i.isSymLink() ? QDir(f).removeRecursively() : QFile::remove(f); }
void Files::remove(const QStringList &files)
{
    for (const auto &f : files) {
        if (!rmAny(f)) { fail(QFileInfo(f).fileName() + " couldn’t be deleted."); break; }
        if (QFileInfo(f).path() == trashPath()) QFile::remove(trashPath() + "/../info/" + QFileInfo(f).fileName() + ".trashinfo");
    }
    refresh();
}
void Files::emptyTrash()
{
    QStringList l;
    for (const auto &i : QDir(trashPath()).entryInfoList(QDir::AllEntries | QDir::Hidden | QDir::System | QDir::NoDotAndDotDot)) l << i.filePath();
    remove(l);
}
void Files::restore(const QStringList &files)
{
    for (const auto &f : files) {
        const QString info = QDir::cleanPath(trashPath() + "/../info/" + QFileInfo(f).fileName() + ".trashinfo");
        QFile t(info);
        QString to;
        if (t.open(QIODevice::ReadOnly)) for (const auto &l : t.readAll().split('\n')) if (l.startsWith("Path=")) to = QUrl::fromPercentEncoding(l.mid(5));
        if (to.isEmpty() || QFile::exists(to) || !QFile::rename(f, to)) { fail(QFileInfo(f).fileName() + " couldn’t be restored to its original place."); break; }
        QFile::remove(info);
    }
    refresh();
}
void Files::copy(const QStringList &files, bool cut) { m_clip = files; m_cut = cut; Q_EMIT clipChanged(); }
void Files::paste()
{
    if (m_clip.isEmpty() || m_busy) return;
    QStringList src;
    for (const auto &f : m_clip) {
        if (m_path == f || m_path.startsWith(f + '/')) return fail("A folder can’t be placed inside itself.");
        if (m_cut && QFileInfo(f).path() == m_path) continue;
        src << f;
    }
    if (src.isEmpty()) return;
    m_busy = true; Q_EMIT busyChanged();
    auto *p = new QProcess(this);
    const bool cut = m_cut;
    connect(p, &QProcess::finished, this, [this, p, cut](int c) {
        if (c) fail("Some items couldn’t be pasted here.");
        else if (cut) { m_clip.clear(); Q_EMIT clipChanged(); }
        m_busy = false; Q_EMIT busyChanged(); p->deleteLater(); refresh();
    });
    // never overwrite: clashes keep both copies
    if (cut) p->start("mv", QStringList{"--backup=numbered", "-t", m_path, "--"} + src);
    else {
        // copying next to the original needs a new name
        QStringList script{"-c", "set -e; d=$1; shift; for s; do b=$(basename -- \"$s\"); t=\"$d/$b\"; n=2; "
            "e=; r=$b; if [ ! -d \"$s\" ]; then case \"$b\" in ?*.*) e=\".${b##*.}\"; r=${b%.*};; esac; fi; "
            "while [ -e \"$t\" ]; do t=\"$d/$r $n$e\"; n=$((n+1)); done; cp -a -- \"$s\" \"$t\"; done", "sh", m_path};
        p->start("sh", script + src);
    }
}
