// SPDX-License-Identifier: GPL-3.0-only
#pragma once
// Built-in polkit agent: the shell asks for the password itself, so no separate agent process runs.
#include <PolkitQt1/Agent/Listener>
#include <PolkitQt1/Agent/Session>
#include <PolkitQt1/Details>
#include <PolkitQt1/Identity>
#include <QPointer>

class PolkitAgent : public PolkitQt1::Agent::Listener
{
    Q_OBJECT
    Q_PROPERTY(bool active READ active NOTIFY changed)
    Q_PROPERTY(bool busy READ busy NOTIFY changed)
    Q_PROPERTY(QString message READ message NOTIFY changed)
    Q_PROPERTY(QString error READ error NOTIFY changed)
public:
    explicit PolkitAgent(QObject *parent = nullptr);
    bool active() const { return m_result; }
    bool busy() const { return m_busy; }
    QString message() const { return m_message; }
    QString error() const { return m_error; }
    Q_INVOKABLE void respond(const QString &password);
    Q_INVOKABLE void cancel();
public Q_SLOTS:
    void initiateAuthentication(const QString &actionId, const QString &message, const QString &iconName, const PolkitQt1::Details &details,
                                const QString &cookie, const PolkitQt1::Identity::List &identities, PolkitQt1::Agent::AsyncResult *result) override;
    bool initiateAuthenticationFinish() override { return true; }
    void cancelAuthentication() override { cancel(); }
Q_SIGNALS:
    void changed();
private:
    void start();
    void finish();
    PolkitQt1::Agent::AsyncResult *m_result = nullptr;
    QPointer<PolkitQt1::Agent::Session> m_session;
    PolkitQt1::Identity m_identity;
    QString m_cookie, m_message, m_error;
    bool m_busy = false, m_ready = false;
    int m_tries = 0;
};
