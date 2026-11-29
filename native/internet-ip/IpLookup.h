#pragma once

#include <QFutureWatcher>
#include <QJsonDocument>
#include <QJsonObject>
#include <QObject>
#include <QUrl>
#include <QVariantMap>
#include <QtConcurrentRun>
#include <QtQml/qqmlregistration.h>
#include <memory>

extern "C" char *qshell_internet_ip_check();
extern "C" void qshell_internet_ip_free(char *);

class IpLookup : public QObject
{
    Q_OBJECT
    QML_ELEMENT

public:
    explicit IpLookup(QObject *parent = nullptr) : QObject(parent)
    {
        connect(&m_lookup, &QFutureWatcherBase::finished, this, [this] {
            emit completed(m_lookup.result());
        });
    }

    Q_INVOKABLE void start()
    {
        if (m_lookup.isRunning())
            return;

        m_lookup.setFuture(QtConcurrent::run([] {
            const std::unique_ptr<char, decltype(&qshell_internet_ip_free)> result(
                qshell_internet_ip_check(), qshell_internet_ip_free);
            auto fields = QJsonDocument::fromJson(QByteArray(result.get())).object().toVariantMap();
            const auto server = fields.find(QStringLiteral("server"));
            if (server != fields.end())
                *server = QUrl(server->toString()).host();
            return fields;
        }));
    }

signals:
    void completed(const QVariantMap &result);

private:
    QFutureWatcher<QVariantMap> m_lookup;
};
