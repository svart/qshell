// `df -B1 --output=size,used,file -- <paths>` parsing, and read and write
// speed from /proc/diskstats.
.pragma library

// Keep the input path as the label, even when two paths share a filesystem.
function parseDf(text) {
    const mounts = [];
    for (const line of text.split("\n").slice(1)) {
        const fields = /^\s*(\d+)\s+(\d+)\s+(\/.*)$/.exec(line);
        if (!fields)
            continue;
        const size = Number(fields[1]);
        const used = Number(fields[2]);
        if (size > 0)
            mounts.push({ mount: fields[3].trim(), size: size, used: used, percent: Math.trunc(used * 100 / size) });
    }
    return mounts;
}

// The fullest mount, or null.
function fullest(mounts) {
    return mounts.reduce((best, m) => best === null || m.percent > best.percent ? m : best, null);
}

// Whole physical disks. Partitions, device mapper, md, loop and zram
// devices are left out: they count bytes a physical disk counts too.
const wholeDisk = /^(nvme\d+n\d+|mmcblk\d+|[shv]d[a-z]+|xvd[a-z]+)$/;

// Bytes read and written since boot, summed over whole physical disks:
// { devices: "nvme0n1 sda", read, written }. /proc/diskstats counts
// 512-byte sectors (fields 6 and 10) whatever the disk's sector size.
function diskstatsBytes(text) {
    const names = [];
    let read = 0;
    let written = 0;
    for (const line of text.split("\n")) {
        const f = line.trim().split(/\s+/);
        if (f.length < 10 || !wholeDisk.test(f[2]))
            continue;
        names.push(f[2]);
        read += Number(f[5]) * 512;
        written += Number(f[9]) * 512;
    }
    return { devices: names.join(" "), read: read, written: written };
}

// Bytes per second { read, written } between two samples { devices, time
// (ms), read, written }. Zero for a missing sample, a changed set of
// disks, no elapsed time or counters that went back.
function rate(prev, curr) {
    const zero = { read: 0, written: 0 };
    if (!prev || !curr || prev.devices !== curr.devices)
        return zero;
    const seconds = (curr.time - prev.time) / 1000;
    if (seconds <= 0 || curr.read < prev.read || curr.written < prev.written)
        return zero;
    return { read: (curr.read - prev.read) / seconds, written: (curr.written - prev.written) / seconds };
}
