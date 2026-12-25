// SPDX-License-Identifier: GPL-3.0-only
#include "polkit.h"
#include <PolkitQt1/Subject>
#include <QCoreApplication>
#include <unistd.h>

PolkitAgent::PolkitAgent(QObject *parent)
{
    setParent(parent);
    const QString id = qEnvironmentVariable("XDG_SESSION_ID");
    const QString path = QStringLiteral("/org/keraos/PolkitAgent");
    if (id.isEmpty())
        registerListener(PolkitQt1::UnixSessionSubject(qint64(getpid())), path);
    else
        registerListener(PolkitQt1::UnixSessionSubject(id), path);
}

void PolkitAgent::initiateAuthentication(const QString &, const QString &message, const QString &, const PolkitQt1::Details &,
                                         const QString &cookie, const PolkitQt1::Identity::List &identities, PolkitQt1::Agent::AsyncResult *result)
{
    if (m_result || identities.isEmpty()) { // one request at a time
        result->setError(QStringLiteral("Another request is open"));
        result->setCompleted();
        return;
    }
    const QString me = QStringLiteral("unix-user:") + qEnvironmentVariable("USER");
    m_identity = identities.first();
    for (const auto &i : identities)
        if (i.toString() == me) m_identity = i;
    m_result = result;
    m_cookie = cookie;
    m_message = message;
    m_error.clear();
    m_tries = 0;
    start();
}

void PolkitAgent::start()
{
    m_busy = false;
    m_ready = false;
    auto *s = new PolkitQt1::Agent::Session(m_identity, m_cookie, m_result, this);
    m_session = s;
    connect(s, &PolkitQt1::Agent::Session::request, this, [this] { m_ready = true; Q_EMIT changed(); });
    connect(s, &PolkitQt1::Agent::Session::completed, this, [this, s](bool ok) {
        s->deleteLater();
        if (s != m_session) return;
        if (ok || ++m_tries >= 3) { finish(); return; }
        m_error = QStringLiteral("That password didn't work. Try again.");
        start();
    });
    s->initiate();
    Q_EMIT changed();
}

void PolkitAgent::respond(const QString &password)
{
    if (!m_session || !m_ready || m_busy) return;
    m_busy = true;
    m_error.clear();
    Q_EMIT changed();
    m_session->setResponse(password);
}

void PolkitAgent::cancel()
{
    if (!m_result) return;
    if (auto *s = m_session.data()) {
        m_session = nullptr;
        s->cancel();
        s->deleteLater();
    }
    finish();
}

void PolkitAgent::finish()
{
    auto *r = m_result;
    m_result = nullptr;
    m_session = nullptr;
    m_busy = false;
    if (r) r->setCompleted();
    Q_EMIT changed();
}
