import QtQuick
import QtTest
import "../lib/commands.js" as Commands

TestCase {
    name: "Commands"

    function state(extra) {
        return Object.assign({ dark: true, notifications: true, dnd: false, awake: false, powerHelper: true, profile: "balanced", onBattery: false, wallpaper: true }, extra || {});
    }

    function keys(items) {
        return items.map(i => i.key);
    }

    function byKey(items, key) {
        return items.find(i => i.key === key);
    }

    function test_allWhenEverythingIsAvailable() {
        compare(keys(Commands.commandItems(state())), ["light", "dark", "dnd", "notifications", "clear-notifications", "awake", "power-saver", "power-balanced", "power-performance", "lock", "sleep", "restart", "shutdown", "settings", "settings-idle", "settings-clock", "settings-thresholds", "settings-appearance", "settings-battery", "settings-system-monitor", "settings-wallpaper"]);
    }

    function test_itemShape() {
        for (const it of Commands.commandItems(state())) {
            compare(it.kind, "command", it.key);
            verify(it.title !== "", it.key);
            verify(it.glyph !== "", it.key);
            verify(Array.isArray(it.terms), it.key);
            compare(it.terms.every(t => t === t.toLowerCase()), true, it.key + ": terms are lower case");
        }
    }

    function test_currentModeMarked() {
        const dark = Commands.commandItems(state({ dark: true }));
        compare(byKey(dark, "dark").subtitle, "On now");
        compare(byKey(dark, "light").subtitle, "Appearance");
        compare(byKey(Commands.commandItems(state({ profile: "low-power" })), "power-saver").subtitle, "On now");
    }

    function test_togglesSayWhatTheyDo() {
        compare(byKey(Commands.commandItems(state({ dnd: false })), "dnd").title, "Turn on Do Not Disturb");
        compare(byKey(Commands.commandItems(state({ dnd: true })), "dnd").title, "Turn off Do Not Disturb");
        compare(byKey(Commands.commandItems(state({ awake: true })), "awake").title, "Turn off Keep Awake");
        compare(byKey(Commands.commandItems(state()), "awake").subtitle, "No idle lock, screen off or suspend; no sleep on lid close");
    }

    function test_hiddenWhenUnavailable() {
        const k = keys(Commands.commandItems(state({ notifications: false, powerHelper: false, wallpaper: false })));
        verify(!k.includes("dnd") && !k.includes("notifications") && !k.includes("clear-notifications"), "notifications off");
        verify(!k.some(x => x.startsWith("power-")), "no power helper");
        verify(!k.includes("settings-wallpaper"), "wallpaper off");
        verify(!keys(Commands.commandItems(state({ onBattery: true }))).includes("power-performance"), "Performance only on AC");
    }

    function test_confirmOnlyForRestartAndShutdown() {
        compare(Commands.commandItems(state()).filter(i => i.confirm).map(i => i.key), ["restart", "shutdown"]);
    }

    function test_settingsPage() {
        compare(Commands.settingsPage("settings-wallpaper"), "wallpaper");
        compare(Commands.settingsPage("settings-idle"), "idle");
        compare(Commands.settingsPage("settings"), "");
        compare(Commands.settingsPage("lock"), "");
    }
}
