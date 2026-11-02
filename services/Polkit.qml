// Polkit authentication agent for this session (one per session; gated by
// Features.polkit). The dialog is modules/PolkitDialog.qml.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Polkit

Singleton {
    // The running authentication (AuthFlow), or null. The linter cannot map
    // the property's type name to the exported AuthFlow type.
    // qmllint disable unresolved-type
    readonly property var flow: agent.flow
    // qmllint enable unresolved-type
    readonly property bool registered: agent.isRegistered

    PolkitAgent {
        id: agent
    }
}
