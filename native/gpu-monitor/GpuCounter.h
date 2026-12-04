#pragma once

#include <QObject>
#include <QVariantMap>
#include <QVector>
#include <QtQml/qqmlregistration.h>
#include <cstdint>

class GpuCounter : public QObject
{
    Q_OBJECT
    QML_ELEMENT

public:
    using QObject::QObject;
    ~GpuCounter() override;

    Q_INVOKABLE QVariantMap sample();

private:
    struct Reading {
        std::uint64_t busyNs;
        std::uint64_t runningNs;
    };

    struct Engine {
        QString name;
        int fd = -1;
        Reading previous{};
    };

    static QString openCounter(Engine &engine);
    static void closeCounter(Engine &engine);
    static QVariantMap sampleEngine(Engine &engine);

    QVector<Engine> m_engines;
};
