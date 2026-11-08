import QtQuick
import QtTest
import "../lib/agents.js" as Agents

TestCase {
    name: "Agents"

    // Services.Agents output on this laptop (2026-11-07): two Claude Code
    // sessions, the Codex app server with its helper; plus an OpenCode
    // server, a headless Claude, a child of a session, dsh in a terminal and
    // as a web server, other Node scripts and broken lines.
    readonly property string sample: [
        "111452\t/home/svart/work/my-projects/qshell\t82972 pts/6 4011 claude claude",
        "115322\t/home/svart/work/my-projects/all-scenario\t1476 ? 3953 codex /home/svart/.codex/packages/app-server-daemon/releases/0.167.0/bin/codex app-server --listen unix:// --managed-daemon",
        "115388\t/home/svart/work/my-projects/all-scenario\t1476 ? 3951 codex /home/svart/.codex/packages/app-server-daemon/releases/0.167.0/bin/codex app-server daemon pid-update-loop",
        "130804\t/home/svart/work/temp/system-packages\t130592 pts/8 2802 claude claude",
        "130900\t/home/svart/work/temp/system-packages\t130804 pts/8 100 claude claude --child",
        "201858\t/tmp/x y\t1476 ? 30 opencode opencode serve --port 0",
        "202000\t/home/svart/work/bot\t1476 ? 5 claude claude -p hello",
        "202001\t/home/svart\t1476 ? 5 python3 python3 claude.py",
        "203000\t/home/svart/work/ds\t83223 pts/7 300 node node /home/svart/.local/bin/dsh tui",
        "213066\t/home/svart/work/ds\t1476 ? 120 node-MainThread node /home/svart/.local/bin//dsh web --no-open --port 0",
        "213100\t/home/svart\t1476 ? 50 node node /usr/lib/node_modules/typescript/lib/typingsInstaller.js",
        "213101\t/home/svart\t1476 ? 50 node node /home/svart/bin/notdsh",
        "garbage",
        "1\t/\tx ? 5 claude claude",
        ""
    ].join("\n")

    function test_parse() {
        const p = Agents.parse(sample);
        compare(p.length, 9, "other processes and broken lines left out");
        compare(p[0], {
            pid: 111452,
            ppid: 82972,
            tty: "pts/6",
            seconds: 4011,
            agent: "claude",
            args: ["claude"],
            cwd: "/home/svart/work/my-projects/qshell"
        });
        compare(p[1].tty, "", "no terminal");
        compare(p[5].cwd, "/tmp/x y", "a path with a space");
        compare(p[7].agent, "dsh");
        compare(p[8].agent, "dsh", "node-MainThread");
        compare(Agents.parse("").length, 0);
        compare(Agents.parse("7\t/gone (deleted)\t1 ? 5 codex codex")[0].cwd, "/gone");
    }

    function test_daemonRole() {
        const p = Agents.parse(sample);
        compare(Agents.daemonRole(p[0]), "");
        compare(Agents.daemonRole(p[1]), "app server");
        compare(Agents.daemonRole(p[2]), "app server", "the helper too");
        compare(Agents.daemonRole(p[5]), "server");
        compare(Agents.daemonRole({ agent: "codex", args: ["codex", "exec", "app-server"] }), "", "only the subcommand counts");
        compare(Agents.daemonRole(p[7]), "", "dsh tui");
        compare(Agents.daemonRole(p[8]), "web server", "dsh web");
        compare(Agents.daemonRole({ agent: "dsh", args: ["node", "/x/dsh", "--profile", "web"] }), "web server");
        compare(Agents.daemonRole({ agent: "dsh", args: ["node", "/x/dsh", "--profile=web", "--no-open"] }), "web server");
        compare(Agents.daemonRole({ agent: "dsh", args: ["node", "/x/dsh", "headless", "web"] }), "", "the first word is the profile");
    }

    function test_group() {
        const g = Agents.group(Agents.parse(sample), "/home/svart");
        compare(g.sessions.map(e => e.pid), [111452, 130804, 202000, 203000], "by agent, oldest first; the child folded in");
        compare(g.sessions[3].name, "DeepSeek Harness");
        compare(g.sessions[3].icon, "deepseek");
        compare(g.sessions[0].kind, "terminal");
        compare(g.sessions[0].path, "~/work/my-projects/qshell");
        compare(g.sessions[0].dir, "qshell");
        compare(g.sessions[1].processes, 2, "session and its child");
        compare(g.sessions[1].pids, [130804, 130900], "every process, to kill");
        compare(g.sessions[2].kind, "headless");

        compare(g.daemons.map(e => e.name), ["Codex", "OpenCode", "DeepSeek Harness"]);
        compare(g.daemons[0].name, "Codex");
        compare(g.daemons[0].role, "app server");
        compare(g.daemons[0].processes, 2, "server and helper are one daemon");
        compare(g.daemons[0].pids, [115322, 115388]);
        compare(g.daemons[0].seconds, 3953, "the oldest process");
        compare(g.daemons[1].name, "OpenCode");
        compare(g.daemons[1].path, "/tmp/x y");

        compare(Agents.group([], "/home/svart"), { sessions: [], daemons: [] });
    }

    function test_sections() {
        const s = Agents.sections(Agents.group(Agents.parse(sample), "/home/svart").sessions);
        compare(s.map(x => x.name), ["Claude Code", "DeepSeek Harness"]);
        compare(s.map(x => x.icon), ["anthropic", "deepseek"]);
        compare(s[0].entries.length, 3);
        compare(Agents.sections([]), []);
    }

    function test_paths() {
        compare(Agents.shortPath("/home/svart", "/home/svart"), "~");
        compare(Agents.shortPath("/home/svartx/a", "/home/svart"), "/home/svartx/a", "not a prefix match");
        compare(Agents.shortPath("/etc", ""), "/etc");
        compare(Agents.baseName("/"), "/");
        compare(Agents.baseName("~"), "~");
        compare(Agents.baseName(""), "");
    }

    function test_duration() {
        compare(Agents.duration(30), "<1m");
        compare(Agents.duration(47 * 60 + 5), "47m");
        compare(Agents.duration(3600 + 7 * 60), "1h 07m");
        compare(Agents.duration(2 * 86400 + 3 * 3600 + 59), "2d 3h");
    }
}
