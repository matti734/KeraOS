// SPDX-License-Identifier: GPL-3.0-only
// File manager backend.
#pragma once
#include <QFileSystemWatcher>
#include <QObject>
#include <QTimer>
#include <QVariant>
class Files : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString path READ path WRITE setPath NOTIFY pathChanged)
    Q_PROPERTY(QVariantList entries READ entries NOTIFY entriesChanged)
    Q_PROPERTY(bool hidden MEMBER m_hidden NOTIFY hiddenChanged)
    Q_PROPERTY(QString error MEMBER m_error NOTIFY errorChanged)
    Q_PROPERTY(bool busy MEMBER m_busy NOTIFY busyChanged)
    Q_PROPERTY(bool canPaste READ canPaste NOTIFY clipChanged)
public:
    explicit Files(QObject *p = nullptr);
    QString path() const { return m_path; }
    void setPath(const QString &p);
    QVariantList entries() const { return m_entries; }
    bool canPaste() const { return !m_clip.isEmpty(); }
    Q_INVOKABLE void refresh();
    Q_INVOKABLE QVariantList places() const;
    Q_INVOKABLE QVariantMap space(const QString &p) const;
    Q_INVOKABLE void open(const QString &file);
    Q_INVOKABLE bool mkdir(const QString &name);
    Q_INVOKABLE bool rename(const QString &file, const QString &name);
    Q_INVOKABLE void trash(const QStringList &files);
    Q_INVOKABLE void remove(const QStringList &files);
    Q_INVOKABLE void emptyTrash();
    Q_INVOKABLE void restore(const QStringList &files);
    Q_INVOKABLE void copy(const QStringList &files, bool cut);
    Q_INVOKABLE void paste();
    Q_INVOKABLE QString trashPath() const;
Q_SIGNALS:
    void pathChanged(); void entriesChanged(); void hiddenChanged(); void errorChanged(); void busyChanged(); void clipChanged();
private:
    void fail(const QString &e) { m_error = e; Q_EMIT errorChanged(); }
    QString m_path, m_error;
    QVariantList m_entries;
    QStringList m_clip;
    bool m_cut = false, m_hidden = false, m_busy = false;
    QFileSystemWatcher m_w;
    QTimer m_t;
};
