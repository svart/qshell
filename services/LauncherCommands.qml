// Launcher provider: the shell's commands (lib/commands.js): light/dark,
// Do Not Disturb, Keep Awake, power mode, session, the settings pages. The
// items follow the shell's state (a toggle says what it will do). Provider
// contract: docs/explanation/architecture.md.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower as UP
import qs
import "../lib/commands.js" as CommandsLib

Singleton {
    id: root

    readonly property string providerId: "commands"
    // Notifications is read only with its feature on: reading a singleton
    // creates it.
    readonly property var items: CommandsLib.commandItems({
        dark: Appearance.dark,
        notifications: Features.notifications,
        dnd: Features.notifications && Notifications.dnd,
        awake: KeepAwake.on,
        powerHelper: PowerProfile.helperInstalled,
        profile: PowerProfile.profile,
        onBattery: UP.UPower.onBattery,
        wallpaper: Features.wallpaper,
        monitors: Features.monitors
    })

    function activate(item) {
        const page = CommandsLib.settingsPage(item.key);
        if (page !== "") {
            Settings.openPage(page);
            return;
        }
        switch (item.key) {
        case "light":
            Appearance.setMode("light");
            break;
        case "dark":
            Appearance.setMode("dark");
            break;
        case "dnd":
            Notifications.dnd = !Notifications.dnd;
            break;
        case "notifications":
            Notifications.openCenter();
            break;
        case "clear-notifications":
            Notifications.clearAll();
            break;
        case "awake":
            KeepAwake.toggle();
            break;
        case "power-saver":
            PowerProfile.setProfile("low-power");
            break;
        case "power-balanced":
            PowerProfile.setProfile("balanced");
            break;
        case "power-performance":
            PowerProfile.setProfile("performance");
            break;
        case "lock":
            Session.lock();
            break;
        case "sleep":
            Session.suspend();
            break;
        case "restart":
            Session.reboot();
            break;
        case "shutdown":
            Session.poweroff();
            break;
        case "settings":
            Settings.open = true;
            break;
        }
    }
}
