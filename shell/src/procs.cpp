// SPDX-License-Identifier: GPL-3.0-only
#include "procs.h"
#include <QDir>
#include <QFile>
#include <QStorageInfo>
#include <csignal>
#include <pwd.h>
#include <sys/stat.h>
#include <unistd.h>
static QByteArray rd(const QString &p) { QFile f(p); return f.open(QIODevice::ReadOnly) ? f.readAll() : QByteArray(); }
Procs::Procs(QObject *p) : QAbstractListModel(p)
{
    for (int i = 0; i < 60; ++i) { m_ch << 0.0; m_mh << 0.0; m_nh << 0.0; m_dh << 0.0; }
    connect(&m_t, &QTimer::timeout, this, &Procs::tick);
    connect(this, &Procs::sortChanged, this, &Procs::show);
}
QHash<int, QByteArray> Procs::roleNames() const { return {{257, "pid"}, {258, "name"}, {259, "user"}, {260, "cpu"}, {261, "mem"}, {262, "cmd"}, {263, "mine"}}; }
QVariant Procs::data(const QModelIndex &i, int r) const
{
    if (!i.isValid() || i.row() >= m_rows.size()) return {};
    const auto &p = m_rows[i.row()];
    switch (r) { case 257: return p.pid; case 258: return p.name; case 259: return p.user; case 260: return p.cpu; case 261: return p.mem / 1048576.0; case 262: return p.cmd; case 263: return p.mine; }
    return {};
}
bool Procs::end(int pid, bool force) { const bool ok = pid > 1 && ::kill(pid, force ? SIGKILL : SIGTERM) == 0; QTimer::singleShot(300, this, &Procs::tick); return ok; }
void Procs::tick()
{
    const double secs = m_el.isValid() ? qMax<qint64>(1, m_el.restart()) / 1000.0 : (m_el.start(), 0.0);
    static const int hz = sysconf(_SC_CLK_TCK), pg = sysconf(_SC_PAGESIZE), cores = sysconf(_SC_NPROCESSORS_ONLN);
    // cpu
    const auto c = rd("/proc/stat").split('\n').first().simplified().split(' ');
    quint64 tot = 0; for (int i = 1; i < qMin<int>(9, c.size()); ++i) tot += c[i].toULongLong();
    const quint64 idle = c.value(4).toULongLong() + c.value(5).toULongLong();
    const double cpu = m_tot && tot > m_tot ? 100.0 * (1 - double(idle - m_idle) / (tot - m_tot)) : 0;
    m_tot = tot; m_idle = idle;
    // memory
    qint64 mt = 0, ma = 0;
    for (const auto &l : rd("/proc/meminfo").split('\n')) {
        if (l.startsWith("MemTotal")) mt = l.simplified().split(' ')[1].toLongLong();
        if (l.startsWith("MemAvailable")) ma = l.simplified().split(' ')[1].toLongLong();
    }
    // network + disk throughput
    quint64 net = 0, disk = 0;
    for (const auto &l : rd("/proc/net/dev").split('\n').mid(2)) {
        const auto f = l.simplified().split(' ');
        if (f.size() > 9 && f[0] != "lo:") net += f[1].toULongLong() + f[9].toULongLong();
    }
    for (const auto &l : rd("/proc/diskstats").split('\n')) {
        const auto f = l.simplified().split(' ');
        if (f.size() > 9 && !f[2].startsWith("loop") && !f[2].startsWith("dm-") && QFile::exists("/sys/block/" + f[2])) disk += (f[5].toULongLong() + f[9].toULongLong()) * 512;
    }
    const double nr = m_net && secs > 0 ? (net - m_net) / secs : 0, dr = m_disk && secs > 0 ? (disk - m_disk) / secs : 0;
    m_net = net; m_disk = disk;
    auto push = [](QVariantList &l, double v) { l.removeFirst(); l.append(v); };
    const double mem = mt ? 100.0 * (mt - ma) / mt : 0;
    push(m_ch, cpu); push(m_mh, mem); push(m_nh, nr); push(m_dh, dr);
    QString model; double mhz = 0; int n = 0;
    for (const auto &l : rd("/proc/cpuinfo").split('\n')) {
        if (model.isEmpty() && l.startsWith("model name")) model = QString::fromUtf8(l.mid(l.indexOf(':') + 1)).trimmed();
        if (l.startsWith("cpu MHz")) { mhz += l.mid(l.indexOf(':') + 1).trimmed().toDouble(); ++n; }
    }
    // processes
    QHash<int, quint64> now; m_all.clear();
    int threads = 0;
    for (const auto &e : QDir("/proc").entryList(QDir::Dirs)) {
        bool ok; const int pid = e.toInt(&ok); if (!ok) continue;
        const auto st = rd("/proc/" + e + "/stat"); const int rp = st.lastIndexOf(')'); if (rp < 0) continue;
        const auto f = st.mid(rp + 2).split(' '); if (f.size() < 22) continue;
        threads += f[17].toInt();
        const auto cmd = rd("/proc/" + e + "/cmdline");
        if (cmd.isEmpty()) continue; // kernel thread
        Proc p; p.pid = pid; p.t = f[11].toULongLong() + f[12].toULongLong(); now[pid] = p.t;
        const auto a = cmd.split('\0');
        p.name = QString::fromUtf8(st.mid(st.indexOf('(') + 1, rp - st.indexOf('(') - 1));
        const QString full = QString::fromUtf8(a[0]).section('/', -1);
        if (full.startsWith(p.name)) p.name = full.section(' ', 0, 0);
        p.cmd = QString::fromUtf8(QByteArray(cmd).replace('\0', ' ')).trimmed();
        p.mem = rd("/proc/" + e + "/statm").split(' ').value(1).toLongLong() * pg - rd("/proc/" + e + "/statm").split(' ').value(2).toLongLong() * pg;
        if (m_last.contains(pid) && secs > 0) p.cpu = 100.0 * (p.t - m_last[pid]) / hz / secs / cores;
        struct stat s; if (!stat(("/proc/" + e).toUtf8().constData(), &s)) { p.mine = s.st_uid == getuid(); auto *pw = getpwuid(s.st_uid); p.user = pw ? pw->pw_name : QString::number(s.st_uid); }
        m_all << p;
    }
    m_last = now;
    m_perf = {{"cpu", cpu}, {"mem", mem}, {"memUsed", (mt - ma) / 1024.0}, {"memTotal", mt / 1024.0}, {"net", nr}, {"disk", dr}, {"model", model}, {"ghz", n ? mhz / n / 1000 : 0},
        {"cores", cores}, {"procs", m_all.size()}, {"threads", threads}, {"uptime", rd("/proc/uptime").split(' ').first().toDouble()}};
    Q_EMIT updated();
    show();
}
void Procs::show()
{
    QList<Proc> r;
    for (const auto &p : m_all) if (m_filter.isEmpty() || p.name.contains(m_filter, Qt::CaseInsensitive) || p.cmd.contains(m_filter, Qt::CaseInsensitive)) r << p;
    std::stable_sort(r.begin(), r.end(), [this](const Proc &a, const Proc &b) {
        if (m_sort == "name") return a.name.compare(b.name, Qt::CaseInsensitive) < 0;
        if (m_sort == "mem") return a.mem > b.mem;
        if (m_sort == "pid") return a.pid < b.pid;
        return a.cpu != b.cpu ? a.cpu > b.cpu : a.mem > b.mem; });
    if (r.size() > m_rows.size()) { beginInsertRows({}, m_rows.size(), r.size() - 1); m_rows = r; endInsertRows(); }
    else if (r.size() < m_rows.size()) { beginRemoveRows({}, r.size(), m_rows.size() - 1); m_rows = r; endRemoveRows(); }
    else m_rows = r;
    if (!m_rows.isEmpty()) Q_EMIT dataChanged(index(0), index(m_rows.size() - 1));
}
