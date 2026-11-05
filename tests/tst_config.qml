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
        compare(r.values.lock.background, "wallpaper");
        compare(r.values.lock.showKeyboardLayout, true);
    }

    function test_fileValuesWin() {
        const r = Config.merge({ version: 1, idle: { ac: { lockMinutes: 5 } }, lock: { background: "color", color: "1e1e22" } });
        compare(r.problems.length, 0);
        compare(r.values.idle.ac.lockMinutes, 5);
        compare(r.values.idle.ac.screenOffMinutes, 10, "missing key keeps its default");
        compare(r.values.lock.background, "color");
        compare(r.values.lock.color, "1e1e22");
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

    function test_badStrings() {
        const r = Config.merge({ lock: { background: "image", color: "#000", showCapsLock: "yes" } });
        compare(r.values.lock.background, "wallpaper");
        compare(r.values.lock.color, "000000");
        compare(r.values.lock.showCapsLock, true);
        compare(r.problems.length, 3);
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
        compare(Config.get(values, "lock.background"), "wallpaper");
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
        const raw = Config.set({}, "lock.color", "112233");
        const text = Config.serialize(raw);
        verify(text.endsWith("\n"));
        compare(Config.merge(Config.parse(text)).values.lock.color, "112233");
    }
}
