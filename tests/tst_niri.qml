import QtQuick
import QtTest
import "../lib/niri.js" as Niri

TestCase {
    name: "Niri"

    // Event shapes as sent by `niri msg --json event-stream` (niri 26.04).
    function ws(id, idx, extra) {
        return Object.assign({ id: id, idx: idx, name: null, output: "eDP-1", is_urgent: false, is_active: false, is_focused: false, active_window_id: null }, extra || {});
    }

    function win(id, wsId, app, col, extra) {
        return Object.assign({ id: id, title: app + " title", app_id: app, pid: 100 + id, workspace_id: wsId, is_focused: false, is_floating: false, is_urgent: false, layout: { pos_in_scrolling_layout: [col, 1] } }, extra || {});
    }

    function sample() {
        let s = Niri.initialState();
        s = Niri.reduce(s, { WorkspacesChanged: { workspaces: [ws(1, 1, { is_active: true, is_focused: true }), ws(4, 2), ws(7, 3)] } });
        s = Niri.reduce(s, { WindowsChanged: { windows: [win(4, 1, "Alacritty", 2, { is_focused: true }), win(54, 1, "emacs", 1), win(47, 1, "firefox", 3), win(60, 4, "org.telegram.desktop", 1)] } });
        return s;
    }

    function test_initial() {
        const s = Niri.initialState();
        compare(s.layouts.length, 0);
        compare(Niri.groups(s, "").length, 0);
    }

    function test_layouts() {
        let s = Niri.reduce(Niri.initialState(), { KeyboardLayoutsChanged: { keyboard_layouts: { names: ["English (US)", "Russian"], current_idx: 0 } } });
        s = Niri.reduce(s, { KeyboardLayoutSwitched: { idx: 1 } });
        compare(Niri.currentLayout(s), "Russian");
    }

    function test_groups_orderAndEmpty() {
        const g = Niri.groups(sample(), "eDP-1");
        compare(g.length, 2, "workspace 7 has no windows: not shown");
        compare(g[0].windows.map(w => w.appId), ["emacs", "Alacritty", "firefox"], "column order");
        verify(g[0].active);
        verify(g[0].windows[1].focused);
        compare(g[1].windows[0].appId, "org.telegram.desktop");
    }

    function test_groups_otherOutput() {
        compare(Niri.groups(sample(), "HDMI-A-1").length, 0);
        compare(Niri.groups(sample(), "").length, 2, "empty output = all");
    }

    function test_floatingLast() {
        let s = sample();
        s = Niri.reduce(s, { WindowOpenedOrChanged: { window: win(70, 1, "pavucontrol", 0, { is_floating: true, layout: { pos_in_scrolling_layout: null } }) } });
        compare(Niri.groups(s, "").map(g => g.windows.map(w => w.appId))[0], ["emacs", "Alacritty", "firefox", "pavucontrol"]);
    }

    function test_openFocusedUnfocusesOthers() {
        const s = Niri.reduce(sample(), { WindowOpenedOrChanged: { window: win(80, 4, "foot", 2, { is_focused: true }) } });
        const g = Niri.groups(s, "");
        verify(!g[0].windows[1].focused, "Alacritty lost focus");
        verify(g[1].windows[1].focused);
    }

    function test_closeLastWindowHidesGroup() {
        const s = Niri.reduce(sample(), { WindowClosed: { id: 60 } });
        compare(Niri.groups(s, "").length, 1);
    }

    function test_focusChanged() {
        const s = Niri.reduce(sample(), { WindowFocusChanged: { id: 47 } });
        compare(Niri.groups(s, "")[0].windows.map(w => w.focused), [false, false, true]);
        const none = Niri.reduce(sample(), { WindowFocusChanged: { id: null } });
        compare(Niri.groups(none, "")[0].windows.filter(w => w.focused).length, 0);
    }

    function test_workspaceActivated() {
        const s = Niri.reduce(sample(), { WorkspaceActivated: { id: 4, focused: true } });
        const g = Niri.groups(s, "");
        verify(!g[0].active && !g[0].focused);
        verify(g[1].active && g[1].focused);
    }

    function test_focusedOutput() {
        compare(Niri.focusedOutput(Niri.initialState()), "", "no workspaces yet");
        compare(Niri.focusedOutput(sample()), "eDP-1");
        let s = Niri.reduce(sample(), { WorkspacesChanged: { workspaces: [ws(1, 1, { is_active: true }), ws(9, 1, { output: "HDMI-A-1", is_active: true, is_focused: true })] } });
        compare(Niri.focusedOutput(s), "HDMI-A-1");
        s = Niri.reduce(s, { WorkspaceActivated: { id: 1, focused: true } });
        compare(Niri.focusedOutput(s), "eDP-1", "focus moved back to the laptop");
    }

    function test_layoutsChangedReorders() {
        const s = Niri.reduce(sample(), { WindowLayoutsChanged: { changes: [[54, { pos_in_scrolling_layout: [4, 1] }]] } });
        compare(Niri.groups(s, "")[0].windows.map(w => w.appId), ["Alacritty", "firefox", "emacs"]);
    }

    function test_urgent() {
        const s = Niri.reduce(sample(), { WindowUrgencyChanged: { id: 60, urgent: true } });
        const g = Niri.groups(s, "");
        verify(g[1].urgent);
        verify(g[1].windows[0].urgent);
    }

    function test_focusTimestamp() {
        const ts = { secs: 42, nanos: 7 };
        const s = Niri.reduce(sample(), { WindowFocusTimestampChanged: { id: 54, focus_timestamp: ts } });
        compare(s.windows[54].focus_timestamp, ts);
        compare(s.windows[54].app_id, "emacs", "other fields kept");
        const s0 = sample();
        compare(Niri.reduce(s0, { WindowFocusTimestampChanged: { id: 999, focus_timestamp: ts } }), s0, "unknown window");
    }

    function test_unknownEventKeepsState() {
        const s0 = sample();
        compare(Niri.reduce(s0, { OverviewOpenedOrClosed: { is_open: true } }), s0);
        compare(Niri.reduce(s0, { WindowClosed: { id: 999 } }).windows[4].id, 4);
    }
}
