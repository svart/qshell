// The bar's saved monitor selection and the temporary identification overlay.
pragma Singleton
import QtQuick
import Quickshell
import qs
import "../lib/displays.js" as Displays

Singleton {
    id: root

    readonly property var monitors: Quickshell.screens.map(screen => ({
        screen,
        name: screen.name,
        model: screen.model,
        serial: screen.serialNumber
    }))
    readonly property var selected: Config.values.appearance.barMonitors
    readonly property bool allMonitors: selected === null
    readonly property var matches: allMonitors ? null : selected.map(saved => Displays.findMonitor(saved, monitors)?.name)
    readonly property var barScreens: Displays.barMonitors(monitors, matches).map(monitor => monitor.screen)
    readonly property var unavailable: allMonitors ? [] : selected.filter((_, index) => !matches[index])
    readonly property bool usingFallback: !allMonitors && barScreens.length > 0 && matches.every(match => !match)
    readonly property bool identifying: identifyTimer.running

    function setAllMonitors(all) {
        if (all !== allMonitors)
            save(all ? null : monitors.map(identity));
    }

    function isSelected(name) {
        return allMonitors || matches.includes(name);
    }

    function setSelected(monitor, checked) {
        if (!allMonitors && checked !== isSelected(monitor.name))
            save(checked ? selected.concat(identity(monitor)) : selected.filter((_, index) => matches[index] !== monitor.name));
    }

    function removeUnavailable(monitor) {
        save(selected.filter(saved =>
            saved.name !== monitor.name || saved.model !== monitor.model || saved.serial !== monitor.serial));
    }

    function identify() {
        identifyTimer.restart();
    }

    function identity(monitor) {
        return { name: monitor.name, model: monitor.model, serial: monitor.serial };
    }

    function save(value) {
        Config.set("appearance.barMonitors", value);
    }

    Timer {
        id: identifyTimer
        interval: 5000
    }
}
