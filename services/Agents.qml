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
import qs
import "../lib/agents.js" as AgentsLib

Singleton {
    id: root

    readonly property bool enabled: Config.ready && Config.values.widgets.agents.enabled

    onEnabledChanged: {
        if (!enabled) {
            afterKill.stop();
            ps.running = false;
            sessions = [];
            daemons = [];
        }
    }

    // Lists of entries, see AgentsLib.group().
    property var sessions: []
    property var daemons: []

    // Read again now (the dropdown opens).
    function refresh() {
        if (enabled)
            ps.running = true;
    }

    // SIGTERM to an entry's processes (entry.pids), then read again soon.
    // Only positive pids: kill takes a negative one as a process group.
    function kill(pids) {
        const valid = pids.filter(p => Number.isInteger(p) && p > 1).map(String);
        if (!enabled || valid.length === 0)
            return;
        Quickshell.execDetached(["kill", "-s", "TERM", "--"].concat(valid));
        afterKill.restart();
    }

    Timer {
        id: afterKill
        interval: 500
        onTriggered: root.refresh()
    }

    Process {
        id: ps
        // One line per process: "<pid>\t<cwd>\t<ppid> <tty> <elapsed s> <comm> <args>".
        command: ["sh", "-c", "ps -C claude,codex,opencode,node,node-MainThread -o pid=,ppid=,tty=,etimes=,comm=,args= | while read -r pid rest; do printf '%s\\t%s\\t%s\\n' \"$pid\" \"$(readlink \"/proc/$pid/cwd\")\" \"$rest\"; done"]
        stdout: StdioCollector {
            onStreamFinished: {
                if (!root.enabled)
                    return;
                const g = AgentsLib.group(AgentsLib.parse(text), Quickshell.env("HOME"));
                root.sessions = g.sessions;
                root.daemons = g.daemons;
            }
        }
    }

    Timer {
        interval: 5000
        running: root.enabled
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }
}
