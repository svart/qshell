import QtQuick
import QtTest
import "../lib/config.js" as Config

TestCase {
    name: "Config"

    function test_noFileGivesDefaults() {
        const r = Config.merge({});
        compare(r.problems.length, 0);
        compare(r.values.idle.battery.lockMinutes, 10);
        compare(r.values.idle.battery.screenOffMinutes, 10);
        compare(r.values.idle.battery.suspendMinutes, 40);
        compare(r.values.idle.ac.lockMinutes, 10);
        compare(r.values.idle.ac.suspendMinutes, 0);
        compare(r.values.idle.lockBeforeSleep, true);
        compare(r.values.clock.zones, ["Europe/Moscow", "Asia/Shanghai"]);
        compare(r.values.clock.barZone, "local");
        compare(r.values.thresholds.temperature.warning, 70);
        compare(r.values.thresholds.temperature.critical, 80);
        compare(r.values.thresholds.disk.warning, 80);
        compare(r.values.thresholds.disk.critical, 90);
        compare(r.values.thresholds.battery.warning, 20);
        compare(r.values.thresholds.battery.critical, 10);
        compare(r.values.appearance.opacity, 50);
        compare(r.values.appearance.scale, 100);
        compare(r.values.appearance.barMonitors, null);
        compare(r.values.widgets.agents.enabled, true);
        compare(r.values.widgets.internetIp.enabled, false);
        compare(r.values.widgets.internetIp.intervalSeconds, 30);
    }

    function test_barMonitorPreferences() {
        const monitors = [{ name: "eDP-1" }, { name: "DP-2", model: "Display", serial: "abc" }];
        const raw = Config.set({}, "appearance.barMonitors", monitors);
        compare(Config.merge(Config.parse(Config.serialize(raw))).values.appearance.barMonitors, monitors);
        compare(Config.merge(Config.set(raw, "appearance.barMonitors", [])).values.appearance.barMonitors, []);
        const invalid = Config.merge(Config.set(raw, "appearance.barMonitors", [{ name: "" }]));
        compare(invalid.values.appearance.barMonitors, null);
        compare(invalid.problems.length, 1);
    }

    function test_widgetPreferences() {
        const raw = { widgets: { agents: { enabled: false }, internetIp: { enabled: true } } };
        const settings = Config.set(raw, "widgets.internetIp.intervalSeconds", 15);
        const saved = Config.merge(Config.parse(Config.serialize(settings)));
        compare(saved.values.widgets.agents.enabled, false);
        compare(saved.values.widgets.internetIp.enabled, true);
        compare(saved.values.widgets.internetIp.intervalSeconds, 15);
        for (const invalid of [0, 2.5, 3601, "15"]) {
            const merged = Config.merge(Config.set(settings, "widgets.internetIp.intervalSeconds", invalid));
            compare(merged.values.widgets.internetIp.intervalSeconds, 30);
            compare(merged.problems.length, 1);
        }
    }

    function test_fileValuesWin() {
        const r = Config.merge({ version: 1, idle: { ac: { lockMinutes: 5 }, lockBeforeSleep: false } });
        compare(r.problems.length, 0);
        compare(r.values.idle.ac.lockMinutes, 5);
        compare(r.values.idle.ac.screenOffMinutes, 10, "missing key keeps its default");
        compare(r.values.idle.lockBeforeSleep, false);
    }

    function test_badValuesFallBack_data() {
        return [
            { tag: "negative", raw: { idle: { ac: { lockMinutes: -1 } } } },
            { tag: "fraction", raw: { idle: { ac: { lockMinutes: 2.5 } } } },
            { tag: "over a day", raw: { idle: { ac: { lockMinutes: 1441 } } } },
            { tag: "string number", raw: { idle: { ac: { lockMinutes: "5" } } } },
            { tag: "section not an object", raw: { idle: { ac: 5 } } }
        ];
    }

    function test_badValuesFallBack(data) {
        const r = Config.merge(data.raw);
        compare(r.values.idle.ac.lockMinutes, 10);
        verify(r.problems.length > 0, "the problem is reported");
    }

    function test_badBool() {
        const r = Config.merge({ idle: { lockBeforeSleep: "yes" } });
        compare(r.values.idle.lockBeforeSleep, true);
        compare(r.problems.length, 1);
    }

    function test_unknownVersion() {
        const r = Config.merge({ version: 2, idle: { ac: { lockMinutes: 5 } } });
        compare(r.values.idle.ac.lockMinutes, 10, "a newer file is not trusted");
        compare(r.problems.length, 1);
    }

    function test_unknownKeysAreNotProblems() {
        compare(Config.merge({ future: { x: 1 }, idle: { extra: true } }).problems.length, 0);
    }

    function test_get() {
        const values = Config.merge({}).values;
        compare(Config.get(values, "idle.battery.suspendMinutes"), 40);
        compare(Config.get(values, "idle.lockBeforeSleep"), true);
        compare(Config.get(values, "idle.nope.x"), undefined);
    }

    function test_parse() {
        compare(Config.parse('{"version":1}').version, 1);
        compare(Config.parse(""), null, "empty file");
        compare(Config.parse("{"), null, "broken JSON");
        compare(Config.parse("[1]"), null, "not an object");
        compare(Config.parse("null"), null);
    }

    function test_setKeepsUnknownKeysAndCopies() {
        const raw = { future: { x: 1 }, idle: { ac: { lockMinutes: 5 } } };
        const next = Config.set(raw, "idle.battery.suspendMinutes", 0);
        compare(next.idle.battery.suspendMinutes, 0);
        compare(next.idle.ac.lockMinutes, 5);
        compare(next.future.x, 1);
        compare(next.version, 1);
        verify(raw.idle.battery === undefined, "the input is not changed");
    }

    function test_setReplacesNonObjectSection() {
        compare(Config.set({ idle: 3 }, "idle.ac.lockMinutes", 1).idle.ac.lockMinutes, 1);
    }

    function test_serializeRoundTrip() {
        const raw = Config.set({}, "idle.battery.suspendMinutes", 60);
        const text = Config.serialize(raw);
        verify(text.endsWith("\n"));
        compare(Config.merge(Config.parse(text)).values.idle.battery.suspendMinutes, 60);
    }

    function test_windowPlacement() {
        compare(Config.merge({}).values.windowPlacement, { apps: [], floatingApps: [] });
        const apps = ["todoist", "app.drey.Dialect"];
        compare(Config.merge({ windowPlacement: { apps } }).values.windowPlacement, { apps, floatingApps: [] });
        const selected = Config.merge({ windowPlacement: { apps, floatingApps: ["todoist", "unselected"] } });
        compare(selected.values.windowPlacement, { apps, floatingApps: ["todoist"] });
        const invalid = Config.merge({ windowPlacement: { apps: ["todoist", " todoist "] } });
        compare(invalid.values.windowPlacement, { apps: [], floatingApps: [] });
        compare(invalid.problems.length, 1);
    }

    function test_clock() {
        const r = Config.merge({ clock: { zones: ["Asia/Tokyo", "Etc/UTC"], barZone: "Asia/Tokyo" } });
        compare(r.problems.length, 0);
        compare(r.values.clock.zones, ["Asia/Tokyo", "Etc/UTC"]);
        compare(r.values.clock.barZone, "Asia/Tokyo");
        compare(Config.merge({ clock: { zones: [] } }).values.clock.zones, [], "no extra zones");
        compare(Config.merge({ clock: { zones: ["America/Argentina/Buenos_Aires", "Etc/GMT+5", "America/Port-au-Prince"] } }).problems.length, 0, "deep, signed and dashed names");
    }

    function test_badClock_data() {
        return [
            { tag: "not a zone name", raw: { clock: { zones: ["Europe/Moscow", "moscow"] } }, key: "zones" },
            { tag: "path", raw: { clock: { zones: ["../../etc/passwd"] } }, key: "zones" },
            { tag: "absolute path", raw: { clock: { zones: ["/etc/localtime"] } }, key: "zones" },
            { tag: "zone twice", raw: { clock: { zones: ["Europe/Moscow", "Europe/Moscow"] } }, key: "zones" },
            { tag: "not a list", raw: { clock: { zones: "Europe/Moscow" } }, key: "zones" },
            { tag: "unknown bar zone", raw: { clock: { barZone: "mars" } }, key: "barZone" }
        ];
    }

    function test_badClock(data) {
        const r = Config.merge(data.raw);
        compare(r.values.clock[data.key], Config.merge({}).values.clock[data.key]);
        compare(r.problems.length, 1);
    }

    function test_thresholds() {
        const r = Config.merge({ thresholds: { temperature: { warning: 75, critical: 90 }, disk: { warning: 70, critical: 95 }, battery: { warning: 30, critical: 15 } } });
        compare(r.problems.length, 0);
        compare(r.values.thresholds.temperature.warning, 75);
        compare(r.values.thresholds.temperature.critical, 90);
        compare(r.values.thresholds.disk.warning, 70);
        compare(r.values.thresholds.disk.critical, 95);
        compare(r.values.thresholds.battery.warning, 30);
        compare(r.values.thresholds.battery.critical, 15);
    }

    function test_badThreshold_data() {
        return [
            { tag: "percent 0", raw: { thresholds: { disk: { warning: 0 } } } },
            { tag: "percent over 100", raw: { thresholds: { disk: { warning: 101 } } } },
            { tag: "temperature too low", raw: { thresholds: { temperature: { critical: 20 } } } },
            { tag: "fraction", raw: { thresholds: { battery: { critical: 9.5 } } } }
        ];
    }

    function test_badThreshold(data) {
        const r = Config.merge(data.raw);
        compare(JSON.stringify(r.values.thresholds), JSON.stringify(Config.merge({}).values.thresholds));
        compare(r.problems.length, 1);
    }

    // Temperature and disk warning must be below critical; battery critical
    // below warning.
    function test_brokenOrderGetsDefaults_data() {
        return [
            { tag: "temperature swapped", raw: { thresholds: { temperature: { warning: 85 } } }, section: "temperature" },
            { tag: "disk equal", raw: { thresholds: { disk: { warning: 90, critical: 90 } } }, section: "disk" },
            { tag: "disk swapped", raw: { thresholds: { disk: { warning: 95 } } }, section: "disk" },
            { tag: "battery swapped", raw: { thresholds: { battery: { critical: 30 } } }, section: "battery" }
        ];
    }

    function test_brokenOrderGetsDefaults(data) {
        const r = Config.merge(data.raw);
        const defaults = Config.merge({}).values.thresholds[data.section];
        compare(r.values.thresholds[data.section].warning, defaults.warning);
        compare(r.values.thresholds[data.section].critical, defaults.critical);
        compare(r.problems.length, 1);
    }

    function test_opacity() {
        compare(Config.merge({ appearance: { opacity: 0 } }).values.appearance.opacity, 0);
        compare(Config.merge({ appearance: { opacity: 100 } }).values.appearance.opacity, 100);
        compare(Config.merge({ appearance: { compactBar: true } }).values.appearance.scale, 80);
        compare(Config.merge({ appearance: { compactBar: true, scale: 100 } }).values.appearance.scale, 100);
        for (const scale of [60, 65, 125])
            compare(Config.merge({ appearance: { scale } }).values.appearance.scale, scale);
        for (const scale of [55, 62, 130, "80"])
            compare(Config.merge({ appearance: { scale } }).values.appearance.scale, 100);
    }

    function test_badOpacity_data() {
        return [
            { tag: "negative", raw: { appearance: { opacity: -1 } } },
            { tag: "over 100", raw: { appearance: { opacity: 101 } } },
            { tag: "fraction", raw: { appearance: { opacity: 40.5 } } },
            { tag: "string", raw: { appearance: { opacity: "50" } } }
        ];
    }

    function test_badOpacity(data) {
        const r = Config.merge(data.raw);
        compare(r.values.appearance.opacity, 50);
        compare(r.problems.length, 1);
    }

    function test_defaultsAreNotShared() {
        const a = Config.merge({ thresholds: { disk: { warning: 95 } } });
        compare(Config.merge({}).values.thresholds.disk.warning, 80, "fixing one merge leaves the defaults alone");
        verify(a.values.thresholds.disk !== Config.merge({}).values.thresholds.disk);
    }
}
