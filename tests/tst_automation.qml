import QtQuick
import QtTest
import "../lib/automation.js" as Automation

TestCase {
    name: "Automation"

    function test_parseMs() {
        compare(Automation.parseMs("1794253488321\n"), 1794253488321);
        compare(Automation.parseMs(""), 0);
        compare(Automation.parseMs(undefined), 0);
        compare(Automation.parseMs("12x"), 0);
        compare(Automation.parseMs("-5"), 0);
    }

    function test_sessionActive() {
        const now = 1000000;
        verify(Automation.sessionActive(now - 1000, now, 60000));
        verify(Automation.sessionActive(now - 60000, now, 60000));
        verify(!Automation.sessionActive(now - 60001, now, 60000));
        verify(!Automation.sessionActive(0, now, 60000));
        verify(Automation.sessionActive(now + 5000, now, 60000), "a mark from the future counts");
    }

    function test_nestedCount() {
        compare(Automation.nestedCount({}), 0);
        compare(Automation.nestedCount(undefined), 0);
        compare(Automation.nestedCount({
            "2": { id: 2, app_id: "Alacritty" },
            "358": { id: 358, app_id: "niri" },
            "360": { id: 360, app_id: "niri" },
            "7": { id: 7, app_id: "niri-settings" }
        }), 2);
    }

    function test_desktops() {
        compare(Automation.desktops(undefined), []);
        const windows = {
            "4": { id: 4, pid: 42, app_id: "niri", title: "niri" },
            "8": { id: 8, pid: 84, app_id: "niri", title: "UI checks" },
            "9": { id: 9, app_id: "niri-settings" }
        };
        const entries = Automation.desktops(windows);
        compare(entries.length, 2);
        compare(entries[0].id, 4);
        compare(entries[0].title, "Nested desktop");
        compare(entries[1].title, "UI checks");
        verify(Automation.canClose(windows, entries[0]));
        verify(!Automation.canClose({ "4": { id: 4, pid: 99, app_id: "niri" } }, entries[0]));
        verify(!Automation.canClose({}, entries[0]));
        verify(!Automation.canClose(windows, null));
        verify(!Automation.canClose({"1": {id: 1, app_id: "niri"}}, {id: 1}));
    }

    function test_description() {
        compare(Automation.description([]), "No app description available");
        compare(Automation.description([
            {title: "Settings", app_id: "qshell"},
            {title: "Settings", app_id: "qshell"},
            {title: "", app_id: "foot"}
        ]), "Settings · foot");
        compare(Automation.description([{title: "x".repeat(200)}]).length, 120);
    }

    function test_state() {
        compare(Automation.state(false, false, 0), "");
        compare(Automation.state(false, false, 2), "nested");
        compare(Automation.state(false, true, 2), "session");
        compare(Automation.state(true, true, 2), "forbidden");
        compare(Automation.state(true, false, 0), "forbidden");
    }
}
