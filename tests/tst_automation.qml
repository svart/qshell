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

    function test_state() {
        compare(Automation.state(false, false, 0), "");
        compare(Automation.state(false, false, 2), "nested");
        compare(Automation.state(false, true, 2), "session");
        compare(Automation.state(true, true, 2), "forbidden");
        compare(Automation.state(true, false, 0), "forbidden");
    }
}
