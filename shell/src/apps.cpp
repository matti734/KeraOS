// SPDX-License-Identifier: GPL-3.0-only
#include "apps.h"
#include "icons.h"
#include <KService>
#include <KSycoca>
#include <QDir>
#include <QProcess>
#include <QUrl>
#include <QCollator>
Apps::Apps(QObject *p) : QObject(p)
{
    reload();
    connect(KSycoca::self(), &KSycoca::databaseChanged, this, &Apps::reload);
}
void Apps::reload()
{
    m_list.clear();
    for (const auto &s : KService::allServices()) {
        if (!s->isApplication() || s->noDisplay() || s->exec().isEmpty() || !s->showInCurrentDesktop()) continue;
        static const QHash<QString, QString> nice{{"org.kde.konsole", "Terminal"}, {"org.kde.kwrite", "Text Editor"}, {"org.kde.kate", ""}};
        const QString nm = nice.value(s->desktopEntryName(), s->name());
        if (nm.isEmpty()) continue;
        m_list << QVariantMap{{"id", s->desktopEntryName()}, {"name", nm}, {"icon", s->icon()}, {"comment", s->comment()}, {"keywords", s->keywords().join(' ')}, {"categories", s->categories()}, {"wm", s->property<QString>("StartupWMClass")}};
    }
    QCollator c; c.setCaseSensitivity(Qt::CaseInsensitive);
    std::sort(m_list.begin(), m_list.end(), [&c](const QVariant &a, const QVariant &b) { return c.compare(a.toMap()["name"].toString(), b.toMap()["name"].toString()) < 0; });
    ++m_rev; Q_EMIT changed();
}
bool Apps::iconKnown(const QString &n) const { return IconProvider::known(n); }
bool Apps::fullBleed(const QString &n) const { return IconProvider::fullBleed(n); }
bool Apps::ownIcon(const QString &n) const { return !IconProvider::own(n).isEmpty(); }
QVariantMap Apps::get(const QString &id) const
{
    if (id.isEmpty()) return {};
    for (const auto &v : m_list) if (v.toMap()["id"].toString() == id) return v.toMap();
    // some apps call their windows something else than their menu entry
    for (const auto &v : m_list) {
        const auto m = v.toMap();
        if (!m["wm"].toString().compare(id, Qt::CaseInsensitive) || !m["id"].toString().compare(id, Qt::CaseInsensitive)) return m;
    }
    return {};
}
void Apps::launch(const QString &id, const QStringList &files)
{
    auto s = KService::serviceByDesktopName(id);
    if (!s) return;
    QStringList out;
    for (QString a : QProcess::splitCommand(s->exec())) {
        if (a == "%f" || a == "%u") { if (!files.isEmpty()) out << files.first(); continue; }
        if (a == "%F" || a == "%U") { out << files; continue; }
        if (a == "%i") { if (!s->icon().isEmpty()) out << "--icon" << s->icon(); continue; }
        if (a.size() == 2 && a[0] == '%' && a[1] != '%') { if (a == "%c") out << s->name(); continue; }
        out << a.replace("%%", "%");
    }
    if (out.isEmpty()) return;
    if (s->terminal()) out = QStringList{"konsole", "-e"} + out;
    QProcess p;
    p.setProgram(out.takeFirst()); p.setArguments(out);
    p.setWorkingDirectory(s->workingDirectory().isEmpty() ? QDir::homePath() : s->workingDirectory());
    p.setStandardOutputFile(QProcess::nullDevice()); p.setStandardErrorFile(QProcess::nullDevice());
    p.startDetached();
    Q_EMIT launched(id);
}
