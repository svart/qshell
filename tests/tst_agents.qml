import QtQuick
import QtTest
import "../lib/agents.js" as Agents

TestCase {
    name: "Agents"

    // Services.Agents output on this laptop (2026-11-07): two Claude Code
    // sessions, the Codex app server with its helper; plus an OpenCode
    // server, a headless Claude, a child of a session, dsh in a terminal and
    // as a web server, Qwen Code in a terminal (standalone install), as a
    // serve daemon (npm bin) with its runtime child and headless (npm
    // package entry), other Node scripts and broken lines.
    readonly property string sample: [
        "111452\t/home/example/projects/examples/desktop-shell\t82972 pts/6 4011 claude claude",
        "115322\t/home/example/projects/examples/workflow-demo\t1476 ? 3953 codex /home/example/.codex/packages/app-server-daemon/releases/0.167.0/bin/codex app-server --listen unix:// --managed-daemon",
        "115388\t/home/example/projects/examples/workflow-demo\t1476 ? 3951 codex /home/example/.codex/packages/app-server-daemon/releases/0.167.0/bin/codex app-server daemon pid-update-loop",
        "130804\t/home/example/projects/sandbox/package-builder\t130592 pts/8 2802 claude claude",
        "130900\t/home/example/projects/sandbox/package-builder\t130804 pts/8 100 claude claude --child",
        "201858\t/tmp/x y\t1476 ? 30 opencode opencode serve --port 0",
        "202000\t/home/example/work/bot\t1476 ? 5 claude claude -p hello",
        "202001\t/home/example\t1476 ? 5 python3 python3 claude.py",
        "203000\t/home/example/work/ds\t83223 pts/7 300 node node /home/example/.local/bin/dsh tui",
        "213066\t/home/example/work/ds\t1476 ? 120 node-MainThread node /home/example/.local/bin//dsh web --no-open --port 0",
        "220000\t/home/example/work/qw\t83223 pts/9 600 node node /home/example/.local/lib/qwen-code/lib/cli-entry.js",
        "220001\t/home/example/work/qw\t1476 ? 45 node-MainThread node /home/example/.local/bin/qwen serve --port 0",
        "220004\t/home/example/work/qw\t220001 ? 40 node node --max-old-space-size=15877 --expose-gc /home/example/.local/lib/qwen-code/lib/cli.js --acp",
        "220002\t/home/example/work/qw2\t1476 ? 20 node node /usr/lib/node_modules/@qwen-code/qwen-code/cli-entry.js",
        "220003\t/home/example\t1476 ? 50 node node /home/example/bin/notqwen",
        "213100\t/home/example\t1476 ? 50 node node /usr/lib/node_modules/typescript/lib/typingsInstaller.js",
        "213101\t/home/example\t1476 ? 50 node node /home/example/bin/notdsh",
        "garbage",
        "1\t/\tx ? 5 claude claude",
        ""
    ].join("\n")

    function test_parse() {
        const p = Agents.parse(sample);
        compare(p.length, 13, "other processes and broken lines left out");
        compare(p[0], {
            pid: 111452,
            ppid: 82972,
            tty: "pts/6",
            seconds: 4011,
            agent: "claude",
            args: ["claude"],
            cwd: "/home/example/projects/examples/desktop-shell"
        });
        compare(p[1].tty, "", "no terminal");
        compare(p[5].cwd, "/tmp/x y", "a path with a space");
        compare(p[7].agent, "dsh");
        compare(p[8].agent, "dsh", "node-MainThread");
        compare(p[9].agent, "qwen", "standalone install entry");
        compare(p[10].agent, "qwen", "npm bin, node-MainThread");
        compare(p[11].agent, "qwen", "the serve runtime child, node flags before the script");
        compare(p[12].agent, "qwen", "npm package entry");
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
        compare(Agents.daemonRole(p[9]), "", "qwen session");
        compare(Agents.daemonRole(p[10]), "server", "qwen serve");
        compare(Agents.daemonRole({ agent: "qwen", args: ["node", "--max-old-space-size=15877", "/home/example/.local/bin/qwen", "serve", "--port", "0"] }), "server", "serve after a node flag");
    }

    function test_group() {
        const g = Agents.group(Agents.parse(sample), "/home/example");
        compare(g.sessions.map(e => e.pid), [111452, 130804, 202000, 203000, 220000, 220002], "by agent, oldest first; the child folded in");
        compare(g.sessions[3].name, "DeepSeek Harness");
        compare(g.sessions[3].icon, "deepseek");
        compare(g.sessions[4].name, "Qwen Code");
        compare(g.sessions[4].icon, "qwen");
        compare(g.sessions[4].kind, "terminal");
        compare(g.sessions[5].kind, "headless", "npm package entry, no terminal");
        compare(g.sessions[0].kind, "terminal");
        compare(g.sessions[0].path, "~/projects/examples/desktop-shell");
        compare(g.sessions[0].dir, "desktop-shell");
        compare(g.sessions[1].processes, 2, "session and its child");
        compare(g.sessions[1].pids, [130804, 130900], "every process, to kill");
        compare(g.sessions[2].kind, "headless");

        compare(g.daemons.map(e => e.name), ["Codex", "OpenCode", "DeepSeek Harness", "Qwen Code"]);
        compare(g.daemons[0].name, "Codex");
        compare(g.daemons[0].role, "app server");
        compare(g.daemons[0].processes, 2, "server and helper are one daemon");
        compare(g.daemons[0].pids, [115322, 115388]);
        compare(g.daemons[0].seconds, 3953, "the oldest process");
        compare(g.daemons[1].name, "OpenCode");
        compare(g.daemons[1].path, "/tmp/x y");
        compare(g.daemons[3].role, "server", "qwen serve");
        compare(g.daemons[3].path, "~/work/qw");
        compare(g.daemons[3].processes, 2, "daemon and its runtime child");
        compare(g.daemons[3].pids, [220001, 220004]);

        compare(Agents.group([], "/home/example"), { sessions: [], daemons: [] });
    }

    function test_sections() {
        const s = Agents.sections(Agents.group(Agents.parse(sample), "/home/example").sessions);
        compare(s.map(x => x.name), ["Claude Code", "DeepSeek Harness", "Qwen Code"]);
        compare(s.map(x => x.icon), ["anthropic", "deepseek", "qwen"]);
        compare(s[0].entries.length, 3);
        compare(Agents.sections([]), []);
    }

    function test_kimiCodeSessions() {
        const procs = Agents.parse([
            "230000\t/home/example/work/kimi\t83223 pts/10 600 kimi-code kimi-code",
            "230001\t/home/example/work/kimi\t230000 ? 50 kimi-code kimi-code",
            "230002\t/home/example/work/job\t1476 ? 20 kimi /home/example/bin/kimi -p example",
            "230003\t/home/example\t1476 ? 50 node node /home/example/bin/not-kimi.js"
        ].join("\n"));
        const g = Agents.group(procs, "/home/example");
        compare(g.sessions.map(e => e.pid), [230000, 230002]);
        compare(g.sessions[0].kind, "terminal");
        compare(g.sessions[0].path, "~/work/kimi");
        compare(g.sessions[0].pids, [230000, 230001]);
        compare(g.sessions[1].kind, "headless");
        compare(g.daemons, []);

        const sections = Agents.sections(g.sessions);
        compare(sections.length, 1);
        compare(sections[0].name, "Kimi Code");
        compare(sections[0].icon, "kimi");
        compare(sections[0].entries.length, 2);
    }

    function test_paths() {
        compare(Agents.shortPath("/home/example", "/home/example"), "~");
        compare(Agents.shortPath("/home/examplex/a", "/home/example"), "/home/examplex/a", "not a prefix match");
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
