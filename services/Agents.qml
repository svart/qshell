// AI coding agents that run now (Claude Code, Codex, OpenCode, DeepSeek
// Harness), with their working directories, every 5 s: `ps` finds the
// processes by name (dsh among the Node processes, by its script), the
// directory is the /proc/<pid>/cwd link. Daemons (Codex app server,
// OpenCode server, dsh web) are listed apart from sessions.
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
