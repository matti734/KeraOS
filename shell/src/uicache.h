// SPDX-License-Identifier: GPL-3.0-only
// Qt keeps compiled copies of the interface files. Every version of the interface gets a folder of its own, so after
// going back to an earlier KeraOS the desktop never meets files made for a later one, and the other way round.
#pragma once
#include <QByteArray>
#include <QDir>
#include <QString>
inline QString uiCacheRoot() { const QString c = qEnvironmentVariable("XDG_CACHE_HOME"); return (c.isEmpty() ? QDir::homePath() + "/.cache" : c) + "/kera-qml"; }
inline void useUiCache() { qputenv("QML_DISK_CACHE_PATH", (uiCacheRoot() + "/" KERA_UI).toUtf8()); }
inline void tidyUiCache() { for (const QFileInfo &f : QDir(uiCacheRoot()).entryInfoList(QDir::Files | QDir::Dirs | QDir::NoDotAndDotDot)) { if (f.fileName() == KERA_UI) continue; if (f.isDir() && !f.isSymLink()) QDir(f.filePath()).removeRecursively(); else QFile::remove(f.filePath()); } }
