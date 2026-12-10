// AI coding agents from `ps` lines, with their working directories:
// terminal sessions, sessions without a terminal, and background daemons.
.pragma library

// Agents in display order: key, label, icon (lib/iconpaths.js).
const AGENTS = [
    { key: "claude", name: "Claude Code", icon: "anthropic" },
    { key: "codex", name: "Codex", icon: "openai" },
    { key: "opencode", name: "OpenCode", icon: "opencode" },
    { key: "dsh", name: "DeepSeek Harness", icon: "deepseek" },
    { key: "qwen", name: "Qwen Code", icon: "qwen" },
    { key: "kimi", name: "Kimi Code", icon: "kimi" }
];

// Index of the script a `node`/`node-MainThread` process runs: the first
// argument after the name that is not a node flag (the serve daemon spawns
// its runtime as `node --max-old-space-size=… --expose-gc …/cli.js --acp`).
// -1 when there is none.
function nodeScriptIndex(args) {
    for (let i = 1; i < args.length; i++)
        if (!args[i].startsWith("-"))
            return i;
    return -1;
}

// The script itself, "" when there is none.
function nodeScript(args) {
    const i = nodeScriptIndex(args);
    return i < 0 ? "" : args[i];
}

// Agent key of a process, "" for others. Claude Code, Codex and OpenCode
// by process name; dsh and Qwen Code are Node scripts (the name is "node",
// or "node-MainThread" once they have worker threads): `node …/dsh
// <profile>`; `node …/qwen` (the npm bin), `node …/qwen-code/cli-entry.js`
// (npm package) or `node …/qwen-code/lib/cli-entry.js` (standalone install).
function agentOf(comm, args) {
    if (comm === "claude" || comm === "codex" || comm === "opencode")
        return comm;
    // The launcher is kimi. The CLI sets its process title to kimi-code.
    if (comm === "kimi" || comm === "kimi-code")
        return "kimi";
    if (comm !== "node" && comm !== "node-MainThread")
        return "";
    const script = nodeScript(args);
    if (/(^|\/)dsh$|\/@deepseek-ai\/dsh\/lib\/bin\.js$/.test(script))
        return "dsh";
    if (/(^|\/)qwen$|\/qwen-code\/(lib\/)?cli(-entry)?\.js$/.test(script))
        return "qwen";
    return "";
}

// One process per line, as Services.Agents prints it:
// "<pid>\t<cwd>\t<ppid> <tty> <elapsed s> <comm> <args...>".
// [{ pid, ppid, tty, seconds, agent, args, cwd }]; other processes and
// broken lines are left out.
function parse(text) {
    const procs = [];
    for (const line of text.split("\n")) {
        const parts = line.split("\t");
        if (parts.length < 3)
            continue;
        const f = parts.slice(2).join("\t").trim().split(/\s+/);
        const pid = Number(parts[0]);
        const ppid = Number(f[0]);
        const seconds = Number(f[2]);
        if (f.length < 4 || !Number.isInteger(pid) || !Number.isInteger(ppid) || !Number.isFinite(seconds))
            continue;
        const agent = agentOf(f[3], f.slice(4));
        if (agent === "")
            continue;
        procs.push({
            pid: pid,
            ppid: ppid,
            tty: f[1] === "?" ? "" : f[1],
            seconds: seconds,
            agent: agent,
            args: f.slice(4),
            cwd: parts[1].replace(/ \(deleted\)$/, "")
        });
    }
    return procs;
}

// dsh's profile: `dsh web`, `dsh --profile web` or `--profile=web`.
function dshProfile(args) {
    const rest = args.slice(2);
    for (let i = 0; i < rest.length; i++) {
        if (rest[i] === "--profile")
            return rest[i + 1] || "";
        if (rest[i].startsWith("--profile="))
            return rest[i].slice(10);
        if (!rest[i].startsWith("-"))
            return rest[i];
    }
    return "";
}

// Daemon role ("app server", "server", "web server") of a process, "" for
// a session. Codex: `codex app-server …` and its `app-server daemon …`
// helpers. OpenCode: `opencode serve` and `opencode web`. dsh: the web
// profile. Qwen Code: `qwen serve`.
function daemonRole(proc) {
    const sub = proc.args.slice(1);
    if (proc.agent === "codex" && sub[0] === "app-server")
        return "app server";
    if (proc.agent === "opencode" && (sub[0] === "serve" || sub[0] === "web"))
        return "server";
    if (proc.agent === "dsh" && dshProfile(proc.args) === "web")
        return "web server";
    // Qwen Code is a Node script: the subcommand follows the script.
    if (proc.agent === "qwen") {
        const i = nodeScriptIndex(proc.args);
        if (i >= 0 && proc.args[i + 1] === "serve")
            return "server";
    }
    return "";
}

// The outermost process of the same agent above `proc` (itself if none):
// an agent's own child processes belong to it.
function rootOf(proc, byPid) {
    let p = proc;
    const seen = {};
    while (byPid[p.ppid] && byPid[p.ppid].agent === p.agent && !seen[p.ppid]) {
        seen[p.pid] = true;
        p = byPid[p.ppid];
    }
    return p;
}

// `path` with the home directory as "~".
function shortPath(path, home) {
    if (home && (path === home || path.startsWith(home + "/")))
        return "~" + path.slice(home.length);
    return path;
}

// Last part of a path: "qshell" for "~/work/qshell", "/" for "/".
function baseName(path) {
    const parts = path.split("/").filter(s => s !== "");
    return parts.length ? parts[parts.length - 1] : path === "" ? "" : "/";
}

// { sessions, daemons }. Each entry: { agent, name, icon, kind ("terminal",
// "headless", "daemon"), role, pid, tty, seconds (of the oldest process),
// processes (count), pids (of all of them, to kill), cwd, path (with "~"),
// dir (last part) }.
// Daemon processes of one agent in one directory are one entry. Sorted by
// agent, then oldest first.
function group(procs, home) {
    const byPid = {};
    for (const p of procs)
        byPid[p.pid] = p;

    const entries = {};
    const order = [];
    for (const p of procs) {
        const root = rootOf(p, byPid);
        const role = daemonRole(root);
        const key = role ? root.agent + "\n" + root.cwd : String(root.pid);
        let e = entries[key];
        if (!e) {
            e = entries[key] = {
                agent: root.agent,
                name: info(root.agent).name,
                icon: info(root.agent).icon,
                kind: role ? "daemon" : root.tty ? "terminal" : "headless",
                role: role,
                pid: root.pid,
                tty: root.tty,
                seconds: root.seconds,
                processes: 0,
                pids: [],
                cwd: root.cwd,
                path: shortPath(root.cwd, home),
                dir: baseName(root.cwd)
            };
            order.push(e);
        }
        e.processes += 1;
        e.pids.push(p.pid);
        e.seconds = Math.max(e.seconds, p.seconds);
    }

    const rank = e => AGENTS.findIndex(a => a.key === e.agent);
    order.sort((a, b) => rank(a) - rank(b) || b.seconds - a.seconds || a.pid - b.pid);
    return {
        sessions: order.filter(e => e.kind !== "daemon"),
        daemons: order.filter(e => e.kind === "daemon")
    };
}

function info(key) {
    return AGENTS.find(a => a.key === key);
}

// Sessions in sections by agent: [{ name, icon, entries }], in agent order.
function sections(sessions) {
    const out = [];
    for (const a of AGENTS) {
        const entries = sessions.filter(e => e.agent === a.key);
        if (entries.length)
            out.push({ name: a.name, icon: a.icon, entries: entries });
    }
    return out;
}

// Running time: "<1m", "47m", "1h 07m", "2d 3h".
function duration(seconds) {
    const m = Math.floor(seconds / 60);
    if (m < 1)
        return "<1m";
    if (m < 60)
        return m + "m";
    const h = Math.floor(m / 60);
    if (h < 24)
        return h + "h " + String(m % 60).padStart(2, "0") + "m";
    return Math.floor(h / 24) + "d " + (h % 24) + "h";
}
