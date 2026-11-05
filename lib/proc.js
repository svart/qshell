// Parsers for /proc and sysfs files, matching waybar's calculations
// (waybar 0.15.0 cpu_usage/linux.cpp + common.cpp, memory/common.cpp,
// temperature.cpp).
.pragma library

// /proc/stat "cpu" lines (total first, then cpu0, cpu1, ...) as
// { idle, total }: idle = idle + iowait, total = sum of all fields.
function parseStat(text) {
    const out = [];
    for (const line of text.split("\n")) {
        if (!line.startsWith("cpu"))
            continue;
        const times = line.trim().split(/\s+/).slice(1).map(Number);
        if (times.length < 5)
            continue;
        out.push({ idle: times[3] + times[4], total: times.reduce((a, b) => a + b, 0) });
    }
    return out;
}

// Integer usage per line between two samples: 100 * (1 - Δidle / Δtotal),
// truncated. Without a previous sample: since boot (as waybar's first update).
function cpuUsage(prev, curr) {
    return curr.map((c, i) => {
        const p = prev && prev[i] ? prev[i] : { idle: 0, total: 0 };
        const dTotal = c.total - p.total;
        if (dTotal <= 0)
            return 0;
        return Math.trunc(100 * (1 - (c.idle - p.idle) / dTotal));
    });
}

// /proc/meminfo as { Key: kB }.
function parseMeminfo(text) {
    const out = {};
    for (const line of text.split("\n")) {
        const m = /^(\w+):\s+(\d+)/.exec(line);
        if (m)
            out[m[1]] = Number(m[2]);
    }
    return out;
}

// { percent (truncated), usedGiB, totalGiB (0.01 GiB steps) }.
// used = total - available; old kernels without MemAvailable use waybar's
// approximation.
function memory(m) {
    const total = m.MemTotal || 0;
    const available = "MemAvailable" in m ? m.MemAvailable : (m.MemFree || 0) + (m.Buffers || 0) + (m.Cached || 0) + (m.SReclaimable || 0) - (m.Shmem || 0);
    const used = total - available;
    const gib = kib => 0.01 * Math.round(kib / 10485.76);
    return {
        percent: total > 0 ? Math.trunc(100 * used / total) : 0,
        usedGiB: gib(used),
        totalGiB: gib(total)
    };
}

// thermal_zone*/temp (millidegrees) to whole degrees, rounded.
function temperature(text) {
    return Math.round(parseInt(text) / 1000);
}

// The temp file of the first thermal zone of the given type, from
// `grep -H . /sys/class/thermal/thermal_zone*/type` output (one
// "<dir>/type:<type>" line per zone); "" if no zone has that type.
function thermalZonePath(grepOutput, type) {
    for (const line of grepOutput.split("\n")) {
        const sep = line.lastIndexOf(":");
        if (sep > 0 && line.slice(sep + 1).trim() === type)
            return line.slice(0, sep).replace(/\/type$/, "/temp");
    }
    return "";
}
