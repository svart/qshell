// AI coding agents that run now (Claude Code, Codex, OpenCode, DeepSeek
// Harness, Qwen Code), with their working directories, every 5 s: `ps`
// finds the processes by name (dsh and qwen among the Node processes, by
// their scripts), the directory is the /proc/<pid>/cwd link. Daemons
// (Codex app server, OpenCode server, dsh web, qwen serve) are listed
// apart from sessions. kill() ends an entry's processes with SIGTERM.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/agents.js" as AgentsLib

Singleton {
    id: root

    // Lists of entries, see AgentsLib.group().
    property var sessions: []
    property var daemons: []

    // Read again now (the dropdown opens).
    function refresh() {
        ps.running = true;
    }

    // SIGTERM to an entry's processes (entry.pids), then read again soon.
    // Only positive pids: kill takes a negative one as a process group.
    function kill(pids) {
        const valid = pids.filter(p => Number.isInteger(p) && p > 1).map(String);
        if (valid.length === 0)
            return;
        Quickshell.execDetached(["kill", "-s", "TERM", "--"].concat(valid));
        afterKill.restart();
    }

    Timer {
        id: afterKill
        interval: 500
        onTriggered: ps.running = true
    }

    Process {
        id: ps
        // One line per process: "<pid>\t<cwd>\t<ppid> <tty> <elapsed s> <comm> <args>".
        command: ["sh", "-c", "ps -C claude,codex,opencode,node,node-MainThread -o pid=,ppid=,tty=,etimes=,comm=,args= | while read -r pid rest; do printf '%s\\t%s\\t%s\\n' \"$pid\" \"$(readlink \"/proc/$pid/cwd\")\" \"$rest\"; done"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                const g = AgentsLib.group(AgentsLib.parse(text), Quickshell.env("HOME"));
                root.sessions = g.sessions;
                root.daemons = g.daemons;
            }
        }
    }

    Timer {
        interval: 5000
        running: true
        repeat: true
        onTriggered: ps.running = true
    }
}
