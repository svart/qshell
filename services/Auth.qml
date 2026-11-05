// Password check for the lock screen through PAM (service "login", which
// swaylock's PAM file includes too; pam_faillock counts failures). The
// password stays in the field until PAM asks for it; then the field is
// cleared. Nothing stores or logs it.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pam

Singleton {
    id: root

    // "Wrong password" or an error after the last check; "" otherwise.
    property string message: ""
    readonly property bool busy: pam.active
    // The TextInput whose text answers PAM's prompt.
    property var pendingField: null

    signal succeeded

    function submit(field) {
        if (pam.active || field.text === "" || Faillock.lockedOut)
            return;
        pendingField = field;
        message = "";
        pam.start();
    }

    // A lock-out that ended starts fresh.
    Connections {
        target: Faillock

        function onLockedOutChanged() {
            if (!Faillock.lockedOut)
                root.message = "";
        }
    }

    PamContext {
        id: pam
        config: "login"
        onResponseRequiredChanged: {
            if (!responseRequired)
                return;
            if (root.pendingField === null) {
                abort();
                return;
            }
            respond(root.pendingField.text);
            root.pendingField.text = "";
            root.pendingField = null;
        }
        onCompleted: result => {
            if (result === PamResult.Success) {
                root.succeeded();
                return;
            }
            root.message = result === PamResult.Error ? "Cannot check the password" : "Wrong password";
            Faillock.refresh();
        }
        onError: error => {
            console.warn("auth: PAM error:", PamError.toString(error));
            root.message = "Cannot check the password";
            if (root.pendingField !== null)
                root.pendingField.text = "";
            root.pendingField = null;
            Faillock.refresh();
        }
    }
}
