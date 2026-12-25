// SPDX-License-Identifier: GPL-3.0-only
// Process list and performance counters for Task Manager.
#pragma once
#include <QAbstractListModel>
#include <QElapsedTimer>
#include <QHash>
#include <QTimer>
#include <QVariant>
struct Proc { int pid; QString name, user, cmd; double cpu = 0; qint64 mem = 0; quint64 t = 0; bool mine = false; };
class Procs : public QAbstractListModel {
    Q_OBJECT
    Q_PROPERTY(QString sortBy MEMBER m_sort NOTIFY sortChanged)
    Q_PROPERTY(QString filter MEMBER m_filter NOTIFY sortChanged)
    Q_PROPERTY(QVariantMap perf MEMBER m_perf NOTIFY updated)
    Q_PROPERTY(QVariantList cpuHist MEMBER m_ch NOTIFY updated)
    Q_PROPERTY(QVariantList memHist MEMBER m_mh NOTIFY updated)
    Q_PROPERTY(QVariantList netHist MEMBER m_nh NOTIFY updated)
    Q_PROPERTY(QVariantList diskHist MEMBER m_dh NOTIFY updated)
public:
    explicit Procs(QObject *p = nullptr);
    int rowCount(const QModelIndex & = {}) const override { return m_rows.size(); }
    QVariant data(const QModelIndex &i, int role) const override;
    QHash<int, QByteArray> roleNames() const override;
    Q_INVOKABLE void start(bool on) { on ? m_t.start(1500) : m_t.stop(); if (on) tick(); }
    Q_INVOKABLE bool end(int pid, bool force);
    void tick();
Q_SIGNALS:
    void sortChanged(); void updated();
private:
    void show();
    QTimer m_t; QElapsedTimer m_el;
    QList<Proc> m_all, m_rows;
    QHash<int, quint64> m_last;
    QString m_sort = "cpu", m_filter;
    QVariantMap m_perf; QVariantList m_ch, m_mh, m_nh, m_dh;
    quint64 m_tot = 0, m_idle = 0, m_net = 0, m_disk = 0;
};
