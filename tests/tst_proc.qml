import QtQuick
import QtTest
import "../lib/proc.js" as Proc

TestCase {
    name: "Proc"

    // Lines as in /proc/stat on this laptop (2026-11-02).
    readonly property string stat1: "cpu  8594085 182 2270558 259236311 333603 634254 259991 0 0 0\n" + "cpu0 684641 1 271451 15588417 24411 176773 119486 0 0 0\n" + "cpu1 376910 1 73708 16408460 11045 13749 36197 0 0 0\n" + "intr 1 2 3\nctxt 42\n"
    // 10 s later: cpu0 busy 50/100 ticks, cpu1 idle 100/100 (with 20 iowait).
    readonly property string stat2: "cpu  8594135 182 2270558 259236441 333623 634254 259991 0 0 0\n" + "cpu0 684691 1 271451 15588467 24411 176773 119486 0 0 0\n" + "cpu1 376910 1 73708 16408540 11065 13749 36197 0 0 0\n"

    function test_parseStat() {
        const t = Proc.parseStat(stat1);
        compare(t.length, 3, "cpu, cpu0, cpu1; other lines ignored");
        compare(t[1].idle, 15588417 + 24411, "idle + iowait (waybar)");
        compare(t[1].total, 684641 + 1 + 271451 + 15588417 + 24411 + 176773 + 119486);
    }

    function test_cpuUsage() {
        const u = Proc.cpuUsage(Proc.parseStat(stat1), Proc.parseStat(stat2));
        compare(u, [25, 50, 0]);
    }

    function test_cpuUsage_sinceBoot() {
        const u = Proc.cpuUsage(null, Proc.parseStat(stat1));
        // 100 * (1 - idle/total), truncated
        const t = Proc.parseStat(stat1)[0];
        compare(u[0], Math.trunc(100 * (1 - t.idle / t.total)));
    }

    function test_cpuUsage_noTicks() {
        const s = Proc.parseStat(stat1);
        compare(Proc.cpuUsage(s, s), [0, 0, 0]);
    }

    readonly property string meminfo: "MemTotal:       32516332 kB\nMemFree:         1031156 kB\nMemAvailable:   23607856 kB\nBuffers:          100000 kB\n"

    function test_memory() {
        const m = Proc.memory(Proc.parseMeminfo(meminfo));
        compare(m.percent, 27, "100 * (32516332 - 23607856) / 32516332 = 27.39, truncated");
        fuzzyCompare(m.usedGiB, 8.5, 0.001, "0.01 * round(8908476 / 10485.76)");
        fuzzyCompare(m.totalGiB, 31.01, 0.001);
    }

    function test_memory_noMemAvailable() {
        const m = Proc.memory(Proc.parseMeminfo("MemTotal: 1000 kB\nMemFree: 100 kB\nBuffers: 100 kB\nCached: 300 kB\nSReclaimable: 100 kB\nShmem: 100 kB\n"));
        compare(m.percent, 50, "available = free + buffers + cached + sreclaimable - shmem");
    }

    function test_temperature() {
        compare(Proc.temperature("43000\n"), 43);
        compare(Proc.temperature("43500\n"), 44, "rounded");
        compare(Proc.temperature("43499"), 43);
    }

    function test_thermalZonePath() {
        const out = "/sys/class/thermal/thermal_zone0/type:acpitz\n"
            + "/sys/class/thermal/thermal_zone6/type:TCPU\n"
            + "/sys/class/thermal/thermal_zone9/type:x86_pkg_temp\n";
        compare(Proc.thermalZonePath(out, "x86_pkg_temp"), "/sys/class/thermal/thermal_zone9/temp");
        compare(Proc.thermalZonePath(out, "acpitz"), "/sys/class/thermal/thermal_zone0/temp");
        compare(Proc.thermalZonePath(out, "TCPU_PCI"), "", "whole type, not a prefix");
        compare(Proc.thermalZonePath(out, "coretemp"), "", "missing type");
        compare(Proc.thermalZonePath("", "x86_pkg_temp"), "", "grep found nothing");
    }
}
