pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/monitors.js" as LayoutLib

Singleton {
    id: root

    readonly property string unit: "qshell-monitorsd.service"
    property bool watching: false
    property bool installed: false
    property bool automatic: false
    property bool active: false
    readonly property bool changing: toggle.running || operation.running
    property var status: null
    property var appliedProfile: null
    property var layoutDraft: null
    property int selectedDisplay: 0
    property string statusError: ""
    property string serviceError: ""
    property string preview: ""
    signal operationSucceeded(request: var)

    function editProfile(profile: var): void {
        layoutDraft = profile ? {profile: profile, original: profile, outputs: null, baseProfile: null} : null;
        selectedDisplay = 0;
        preview = "";
    }

    function setAutomatic(enabled: bool): void {
        if (!installed || changing || status?.trial || status?.manual_worker)
            return;
        serviceError = "";
        toggle.exec(["systemctl", "--user", enabled ? "enable" : "disable", "--now", unit]);
    }

    function refresh(): void {
        if (!probe.running && !changing)
            probe.running = true;
    }

    function backend(args: list<string>): list<string> {
        const binary = Quickshell.env("QSHELL_MONITORS_BINARY") || "qshell-monitorsd";
        const localBinary = Quickshell.env("HOME") + "/.local/bin/qshell-monitorsd";
        return ["sh", "-c", 'binary="$1"; shift; if [ "$binary" = qshell-monitorsd ] && [ -x "$1" ]; then binary="$1"; fi; shift; exec "$binary" "$@"', "qshell-monitor-command", binary, localBinary].concat(args);
    }

    function request(value: var): void {
        if (changing)
            return;
        serviceError = "";
        preview = "";
        operation.requestData = value;
        const arguments = ["--request", JSON.stringify(value)];
        if (!automatic && !active && ["begin_trial", "preview_trial", "save_profile"].includes(value.type))
            arguments.push("--manual");
        operation.exec(backend(arguments));
    }

    function updateStatus(next: var): void {
        const applied = LayoutLib.appliedSavedProfile(next);
        if (applied) {
            appliedProfile = applied;
        } else if (!next.trial && (next.auto_apply || next.manual_layout || next.selected_profile || next.last_apply
                    || !LayoutLib.sameLayout(status?.outputs ?? [], next.outputs))) {
            appliedProfile = null;
        }
        // A stopped daemon has no profile status. Keep the last confirmed profile
        // while the same layout remains live, including after the manual worker exits.
        status = next;
    }

    function readStatus(text: string): void {
        try {
            updateStatus(JSON.parse(text));
            statusError = "";
        } catch (error) {
            statusError = "Invalid monitor status: " + error;
            status = null;
        }
    }

    Timer {
        running: root.watching
        triggeredOnStart: true
        repeat: true
        interval: root.status?.trial ? 500 : 1500
        onTriggered: root.refresh()
    }

    Process {
        id: probe
        command: ["systemctl", "--user", "show", "--property=LoadState,UnitFileState,ActiveState", root.unit]
        stdout: StdioCollector {
            id: unitInfo
        }
        onExited: {
            const fields = unitInfo.text.trim().split("\n");
            root.installed = fields.includes("LoadState=loaded");
            root.automatic = fields.includes("UnitFileState=enabled") || fields.includes("UnitFileState=enabled-runtime");
            root.active = fields.includes("ActiveState=active");
            if (!root.installed) {
                root.statusError = "The monitor service is unavailable.";
                root.status = null;
                return;
            }
            if (!snapshot.running && !root.changing)
                snapshot.exec(root.backend([root.active ? "--service-status" : "--status"]));
        }
    }

    Process {
        id: toggle
        stderr: StdioCollector {
            id: toggleErrors
        }
        onExited: code => {
            root.serviceError = code === 0 ? "" : toggleErrors.text.trim() || "Could not change the automatic monitor service.";
            Qt.callLater(root.refresh);
        }
    }

    Process {
        id: snapshot
        stdout: StdioCollector {
            id: output
        }
        stderr: StdioCollector {
            id: errors
        }
        onExited: code => {
            if (code === 0) {
                root.readStatus(output.text);
                return;
            }
            root.statusError = errors.text.trim() || "Could not read monitor status.";
            root.status = null;
        }
    }

    Process {
        id: operation
        property var requestData: null
        stdout: StdioCollector {
            id: reply
        }
        stderr: StdioCollector {
            id: operationErrors
        }
        onExited: code => {
            if (code === 0) {
                try {
                    const response = JSON.parse(reply.text);
                    if (response.preview !== undefined)
                        root.preview = response.preview;
                    else
                        root.updateStatus(response);
                    const request = operation.requestData;
                    if (request.type === "finish_trial" && request.keep && response.manual_layout && root.layoutDraft?.outputs)
                        root.layoutDraft = Object.assign({}, root.layoutDraft, {outputs: response.outputs});
                    if (request.type === "save_profile") {
                        const saved = response.profiles.find(item => item.name === request.replacement?.name);
                        root.editProfile(saved?.profile);
                    }
                    root.statusError = "";
                    root.operationSucceeded(request);
                } catch (error) {
                    root.serviceError = "Invalid monitor response: " + error;
                }
            } else {
                root.serviceError = operationErrors.text.trim() || "Could not change the monitor layout.";
            }
            Qt.callLater(root.refresh);
        }
    }
}
