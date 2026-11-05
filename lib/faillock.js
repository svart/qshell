// pam_faillock state for the lock screen: attempts left and the wait after
// too many failures. Sources: /etc/security/faillock.conf and
// `faillock --user <name>` (the tally file belongs to the user).
.pragma library

// { deny, unlockTime, failInterval } in seconds; unlockTime 0 = never.
// Defaults are pam_faillock's.
function parseConf(text) {
    const conf = { deny: 3, unlockTime: 600, failInterval: 900 };
    const keys = { deny: "deny", unlock_time: "unlockTime", fail_interval: "failInterval" };
    for (const raw of text.split("\n")) {
        const m = raw.trim().match(/^(\w+)\s*=\s*(\S+)$/);
        if (!m || !(m[1] in keys))
            continue;
        const value = m[2] === "never" ? 0 : parseInt(m[2]);
        if (Number.isInteger(value) && value >= 0)
            conf[keys[m[1]]] = value;
    }
    return conf;
}

// Times (ms since epoch, local time) of the valid ("V") failures in
// `faillock --user` output, oldest first.
function parseTally(text) {
    const out = [];
    for (const line of text.split("\n")) {
        const m = line.match(/^(\d{4})-(\d{2})-(\d{2}) (\d{2}):(\d{2}):(\d{2})\s.*\sV\s*$/);
        if (m)
            out.push(new Date(+m[1], +m[2] - 1, +m[3], +m[4], +m[5], +m[6]).getTime());
    }
    return out.sort((a, b) => a - b);
}

// { left, lockedUntil }: attempts before the lock-out, and when it ends
// (ms; 0 = not locked). As pam_faillock: locked while `deny` failures lie
// within fail_interval of the latest one, until latest + unlock_time; after
// that the next failure clears the old ones. Otherwise a new failure at
// `now` drops those older than fail_interval.
function status(failures, conf, now) {
    if (failures.length > 0) {
        const latest = failures[failures.length - 1];
        const burst = failures.filter(t => latest - t < conf.failInterval * 1000).length;
        if (burst >= conf.deny) {
            if (conf.unlockTime === 0)
                return { left: 0, lockedUntil: Number.MAX_SAFE_INTEGER };
            const until = latest + conf.unlockTime * 1000;
            return until > now ? { left: 0, lockedUntil: until } : { left: conf.deny, lockedUntil: 0 };
        }
    }
    const recent = failures.filter(t => t > now - conf.failInterval * 1000);
    return { left: Math.max(0, conf.deny - recent.length), lockedUntil: 0 };
}

// Seconds as "m:ss" or "h:mm:ss".
function formatWait(seconds) {
    const h = Math.floor(seconds / 3600);
    const m = Math.floor((seconds % 3600) / 60);
    const s = seconds % 60;
    const pad = n => String(n).padStart(2, "0");
    return h > 0 ? h + ":" + pad(m) + ":" + pad(s) : m + ":" + pad(s);
}

function attemptsText(left) {
    return left + (left === 1 ? " attempt left" : " attempts left");
}
