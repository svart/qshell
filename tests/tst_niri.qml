import QtQuick
import QtTest
import "../lib/niri.js" as Niri

TestCase {
    name: "Niri"

    // Event shapes as sent by `niri msg --json event-stream` (niri 26.04).
    function test_initial() {
        const s = Niri.initialState();
        compare(s.layouts.length, 0);
        compare(s.layoutIdx, 0);
    }

    function test_layoutsChanged() {
        const s = Niri.reduce(Niri.initialState(), { KeyboardLayoutsChanged: { keyboard_layouts: { names: ["English (US)", "Russian"], current_idx: 1 } } });
        compare(s.layouts, ["English (US)", "Russian"]);
        compare(s.layoutIdx, 1);
    }

    function test_layoutSwitched() {
        let s = Niri.reduce(Niri.initialState(), { KeyboardLayoutsChanged: { keyboard_layouts: { names: ["English (US)", "Russian"], current_idx: 0 } } });
        s = Niri.reduce(s, { KeyboardLayoutSwitched: { idx: 1 } });
        compare(s.layoutIdx, 1);
        compare(Niri.currentLayout(s), "Russian");
    }

    function test_unknownEventKeepsState() {
        const s0 = Niri.reduce(Niri.initialState(), { KeyboardLayoutSwitched: { idx: 1 } });
        const s1 = Niri.reduce(s0, { WorkspaceActivated: { id: 3, focused: true } });
        compare(s1, s0);
    }

    function test_reply_ignored() {
        const s0 = Niri.initialState();
        compare(Niri.reduce(s0, { Ok: "Handled" }), s0);
    }

    function test_currentLayout_empty() {
        compare(Niri.currentLayout(Niri.initialState()), "");
    }
}
