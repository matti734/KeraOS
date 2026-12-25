// SPDX-License-Identifier: GPL-3.0-only
// Installed applications.
#pragma once
#include <QObject>
#include <QVariant>
class Apps : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantList list READ list NOTIFY changed)
    Q_PROPERTY(int rev READ rev NOTIFY changed) // goes up when apps change, so pictures reload
public:
    explicit Apps(QObject *p = nullptr);
    int rev() const { return m_rev; }
    Q_INVOKABLE bool iconKnown(const QString &name) const;
    QVariantList list() const { return m_list; }
    Q_INVOKABLE void launch(const QString &id, const QStringList &files = {});
    Q_INVOKABLE QVariantMap get(const QString &id) const;
    Q_INVOKABLE bool ownIcon(const QString &name) const;
    Q_INVOKABLE bool fullBleed(const QString &name) const;
    Q_INVOKABLE void reload();
Q_SIGNALS:
    void changed();
    void launched(const QString &id);
private:
    QVariantList m_list; int m_rev = 0;
};
