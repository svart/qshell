#include "GpuCounter.h"

#include <QDir>
#include <QFile>
#include <algorithm>
#include <cerrno>
#include <cstring>
#include <linux/perf_event.h>
#include <sys/syscall.h>
#include <unistd.h>

namespace {
const QString pmuPath = QStringLiteral("/sys/bus/event_source/devices/i915/");
const QString eventSuffix = QStringLiteral("-busy");

QByteArray readSysfs(const QString &path)
{
    QFile file(path);
    return file.open(QIODevice::ReadOnly) ? file.readAll().trimmed() : QByteArray();
}

QVariantMap failure(const QString &reason)
{
    return {{QStringLiteral("error"), reason}};
}
}

GpuCounter::~GpuCounter()
{
    for (auto &engine : m_engines)
        closeCounter(engine);
}

void GpuCounter::closeCounter(Engine &engine)
{
    if (engine.fd >= 0)
        ::close(engine.fd);
    engine.fd = -1;
    engine.previous = {};
}

QString GpuCounter::openCounter(Engine &engine)
{
    const auto event = readSysfs(pmuPath + QStringLiteral("events/") + engine.name + eventSuffix);
    if (event.isEmpty())
        return tr("The Intel i915 busy counter is unavailable.");

    constexpr char configPrefix[] = "config=";
    bool configOk = false;
    const auto config = event.startsWith(configPrefix)
        ? event.mid(sizeof(configPrefix) - 1).toULongLong(&configOk, 0) : 0;
    bool typeOk = false;
    const auto type = readSysfs(pmuPath + QStringLiteral("type")).toUInt(&typeOk);
    // The PMU lists which CPUs can host a system-wide i915 event.
    bool cpuOk = false;
    const auto cpu = readSysfs(pmuPath + QStringLiteral("cpumask"))
                         .split(',').first().split('-').first().toInt(&cpuOk);
    if (!configOk || !typeOk || !cpuOk || cpu < 0)
        return tr("The kernel returned invalid Intel i915 counter settings.");

    perf_event_attr attr{};
    attr.size = sizeof(attr);
    attr.type = type;
    attr.config = config;
    attr.read_format = PERF_FORMAT_TOTAL_TIME_RUNNING;
    engine.fd = static_cast<int>(::syscall(SYS_perf_event_open, &attr, -1, cpu, -1,
                                           PERF_FLAG_FD_CLOEXEC));
    if (engine.fd >= 0)
        return {};

    const auto error = errno;
    if (error == EACCES || error == EPERM)
        return tr("Permission denied. Check that the running Quickshell process has CAP_PERFMON.");
    return tr("Could not open the Intel i915 counter (%1).")
        .arg(QString::fromLocal8Bit(std::strerror(error)));
}

QVariantMap GpuCounter::sample()
{
    if (m_engines.isEmpty()) {
        const QDir events(pmuPath + QStringLiteral("events"));
        const auto files = events.entryList({QStringLiteral("*") + eventSuffix}, QDir::Files, QDir::Name);
        for (const auto &file : files)
            m_engines.append(Engine{file.chopped(eventSuffix.size())});
        if (m_engines.isEmpty())
            return failure(tr("This system does not expose Intel i915 engine busy counters."));
    }

    QVariantList results;
    for (auto &engine : m_engines) {
        auto result = sampleEngine(engine);
        result.insert(QStringLiteral("name"), engine.name);
        results.append(result);
    }
    return {{QStringLiteral("engines"), results}};
}

QVariantMap GpuCounter::sampleEngine(Engine &engine)
{
    const bool firstSample = engine.fd < 0;
    if (firstSample) {
        const auto error = openCounter(engine);
        if (!error.isEmpty())
            return failure(error);
    }

    Reading current{};
    ssize_t size;
    do {
        size = ::read(engine.fd, &current, sizeof(current));
    } while (size < 0 && errno == EINTR);
    if (size != static_cast<ssize_t>(sizeof(current))) {
        const auto error = size < 0 ? QString::fromLocal8Bit(std::strerror(errno))
                                    : tr("incomplete reading");
        closeCounter(engine);
        return failure(tr("Could not read the Intel i915 counter (%1).").arg(error));
    }

    const auto previous = engine.previous;
    engine.previous = current;
    if (firstSample)
        return {};
    if (current.runningNs <= previous.runningNs || current.busyNs < previous.busyNs) {
        closeCounter(engine);
        return failure(tr("The Intel i915 counter stopped advancing or reset."));
    }

    const double percent = 100.0 * (current.busyNs - previous.busyNs)
        / (current.runningNs - previous.runningNs);
    return {{QStringLiteral("percent"), std::clamp(percent, 0.0, 100.0)}};
}
