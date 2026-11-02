// `df -B1 --output=target,size,used <mounts>` parsing.
.pragma library

// [{ mount, size, used, percent }]; percent as waybar's statvfs math:
// used * 100 / size, truncated.
function parseDf(text) {
    const mounts = [];
    for (const line of text.trim().split("\n").slice(1)) {
        const f = line.trim().split(/\s+/);
        if (f.length !== 3)
            continue;
        const size = Number(f[1]);
        const used = Number(f[2]);
        if (!Number.isFinite(size) || !Number.isFinite(used) || size <= 0)
            continue;
        mounts.push({ mount: f[0], size: size, used: used, percent: Math.trunc(used * 100 / size) });
    }
    return mounts;
}

// The fullest mount, or null.
function fullest(mounts) {
    return mounts.reduce((best, m) => best === null || m.percent > best.percent ? m : best, null);
}
