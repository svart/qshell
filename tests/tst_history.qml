import QtQuick
import QtTest
import "../lib/history.js" as History

TestCase {
    name: "History"

    function entry(key, time, extra) {
        return Object.assign({ key: key, appName: "App", appIcon: "image://icon/app", summary: "S" + key, body: "B", image: "", urgency: 1, time: time, unread: false }, extra || {});
    }

    function test_roundTrip() {
        const text = History.serialize([entry("n1", 100)], true, 200);
        const back = History.parse(text);
        compare(back.dnd, true);
        compare(back.entries.length, 1);
        compare(back.entries[0].summary, "Sn1");
        compare(back.entries[0].time, 100);
    }

    function test_cap_keepsNewest() {
        const many = [];
        for (let i = 0; i < 5; i++)
            many.push(entry("n" + i, i * 10));
        const back = History.parse(History.serialize(many, false, 3));
        compare(back.entries.map(e => e.time), [40, 30, 20], "newest first, at most 3");
    }

    function test_parse_garbage() {
        compare(History.parse("").entries.length, 0);
        compare(History.parse("{not json").entries.length, 0);
        compare(History.parse(JSON.stringify({ version: 99, entries: [1] })).entries.length, 0, "unknown version ignored");
        compare(History.parse("null").dnd, false);
    }

    function test_parse_dropsBadEntries() {
        const text = JSON.stringify({ version: 1, dnd: false, entries: [entry("n1", 5), { summary: 3 }, null, "x"] });
        const back = History.parse(text);
        compare(back.entries.length, 1);
    }

    // In-memory images do not survive a restart; files and theme icons do.
    function test_persistableImage() {
        compare(History.persistableImage("file:///tmp/a.png"), "file:///tmp/a.png");
        compare(History.persistableImage("image://icon/telegram"), "image://icon/telegram");
        compare(History.persistableImage("image://qsimage/191/1"), "");
        compare(History.persistableImage(""), "");
    }

    function test_toEntry() {
        const view = { summary: "S", body: "B", appName: "Telegram", image: "image://qsimage/1/1", urgency: 2 };
        const e = History.toEntry("n7", view, "image://icon/telegram", 1234, true);
        compare(e.key, "n7");
        compare(e.image, "", "qsimage dropped");
        compare(e.appIcon, "image://icon/telegram");
        compare(e.urgency, 2);
        compare(e.unread, true);
    }

    function test_restore_rekeys() {
        const saved = [entry("n3", 300), entry("n1", 100)];
        const r = History.restore(saved);
        compare(r.map(e => e.key), ["a0", "a1"]);
        compare(r.map(e => e.origKey), ["n3", "n1"]);
    }

    // Hot reload: kept notifications come back as live ones; drop their
    // archived copies and hand back the saved times.
    function test_adopt() {
        const archived = History.restore([entry("n3", 300), entry("n2", 200), entry("n1", 100)]);
        const r = History.adopt(archived, [{ key: "n2", summary: "Sn2" }]);
        compare(r.archived.map(e => e.origKey), ["n3", "n1"]);
        compare(r.times["n2"], 200);
    }

    // After a real restart ids restart: a new "n1" with other content is not
    // the saved "n1".
    function test_adopt_differentContent() {
        const archived = History.restore([entry("n1", 100)]);
        const r = History.adopt(archived, [{ key: "n1", summary: "something else" }]);
        compare(r.archived.length, 1);
        compare(Object.keys(r.times).length, 0);
    }
}
