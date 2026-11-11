import QtQuick
import QtTest
import "../lib/notify.js" as Notify

TestCase {
    name: "Notify"

    function test_sanitizeBody_data() {
        return [
            { tag: "plain", input: "hello", expected: "hello" },
            { tag: "newlines to br", input: "a\nb", expected: "a<br>b" },
            { tag: "basic tags kept", input: "<b>bold</b> <i>it</i> <u>u</u>", expected: "<b>bold</b> <i>it</i> <u>u</u>" },
            { tag: "attributes on basic tags dropped", input: "<b style=\"color:red\">x</b>", expected: "<b>x</b>" },
            { tag: "img removed (no remote fetch)", input: "hi<img src=\"http://tracker.example/p.png\"/>there", expected: "hithere" },
            { tag: "unknown tags removed, text kept", input: "<span foo=1>x</span><font color=red>y</font>", expected: "xy" },
            { tag: "http link kept", input: "<a href=\"https://example.org/x?a=1&amp;b=2\">site</a>", expected: "<a href=\"https://example.org/x?a=1&amp;b=2\">site</a>" },
            { tag: "mailto link kept", input: "<a href=\"mailto:a@b.c\">mail</a>", expected: "<a href=\"mailto:a@b.c\">mail</a>" },
            { tag: "file link dropped", input: "<a href=\"file:///etc/passwd\">x</a>", expected: "x" },
            { tag: "javascript link dropped", input: "<a href='javascript:alert(1)'>x</a>", expected: "x" },
            { tag: "entities kept", input: "a &lt; b &amp; c", expected: "a &lt; b &amp; c" },
            { tag: "uppercase tags", input: "<B>x</B><IMG SRC=x>", expected: "<b>x</b>" },
        ];
    }

    function test_sanitizeBody(data) {
        compare(Notify.sanitizeBody(data.input), data.expected);
    }

    // urgency: 0 low, 1 normal, 2 critical (NotificationUrgency order).
    function test_popupTimeout_data() {
        const d = { low: 5000, normal: 8000 };
        return [
            { tag: "app timeout wins (ms, notify-send -t 3000)", expire: 3000, urgency: 1, expected: 3000 },
            { tag: "unset -> normal default", expire: -1, urgency: 1, expected: 8000 },
            { tag: "zero -> default (kept in the center anyway)", expire: 0, urgency: 1, expected: 8000 },
            { tag: "low default", expire: -1, urgency: 0, expected: 5000 },
            { tag: "critical stays", expire: 3000, urgency: 2, expected: 0 },
        ];
    }

    function test_popupTimeout(data) {
        compare(Notify.popupTimeout(data.expire, data.urgency, { low: 5000, normal: 8000 }), data.expected);
    }

    function test_buttonActions() {
        const actions = [{ identifier: "default", text: "Open" }, { identifier: "mail-mark-read", text: "Mark as read" }];
        compare(Notify.buttonActions(actions).map(a => a.identifier), ["mail-mark-read"]);
        compare(Notify.defaultAction(actions).text, "Open");
        compare(Notify.defaultAction([]), null);
    }

    function test_iconUrl() {
        compare(Notify.iconUrl("/tmp/avatar.png"), "file:///tmp/avatar.png");
        compare(Notify.iconUrl("file:///tmp/a.png"), "file:///tmp/a.png");
        compare(Notify.iconUrl("image://qsimage/191/1"), "image://qsimage/191/1");
        compare(Notify.iconUrl(""), "");
        compare(Notify.iconUrl("telegram"), "", "icon names are resolved elsewhere");
    }

    // macOS-style ages.
    function test_relativeTime_data() {
        const now = new Date(2026, 10, 2, 12, 0, 0).getTime();
        const m = 60000;
        return [
            { tag: "now", t: now - 30 * 1000, now: now, expected: "now" },
            { tag: "future clock skew", t: now + 5000, now: now, expected: "now" },
            { tag: "minutes", t: now - 2 * m, now: now, expected: "2m ago" },
            { tag: "59 minutes", t: now - 59 * m, now: now, expected: "59m ago" },
            { tag: "hours", t: now - 3 * 60 * m, now: now, expected: "3h ago" },
            { tag: "days", t: now - 2 * 24 * 60 * m, now: now, expected: "2d ago" },
        ];
    }

    function test_relativeTime(data) {
        compare(Notify.relativeTime(data.t, data.now), data.expected);
    }


    // Center: groups by app, newest group first, newest first inside.
    function test_groupByApp() {
        const items = [
            { app: "Telegram", time: 100, n: "t1" },
            { app: "Firefox", time: 300, n: "f1" },
            { app: "Telegram", time: 200, n: "t2" },
            { app: "", time: 50, n: "x1" },
        ];
        const groups = Notify.groupByApp(items);
        compare(groups.map(g => g.app), ["Firefox", "Telegram", ""]);
        compare(groups[1].items.map(i => i.n), ["t2", "t1"]);
        compare(groups[0].latest, 300);
        compare(Notify.groupByApp([]).length, 0);
    }

    // Cards show a snapshot: the object can vanish while a card is on screen.
    function test_snapshot() {
        const action = { identifier: "default", text: "Open" };
        const n = { summary: "S", body: "B", appName: "A", image: "/i.png", urgency: 2, expireTimeout: 3000, hasInlineReply: true, inlineReplyPlaceholder: "Say", actions: [action] };
        const v = Notify.snapshot(n);
        compare(v.summary, "S");
        compare(v.urgency, 2);
        compare(v.actions.length, 1);
        compare(v.actions[0].text, "Open");
        verify(v.actions[0].action === action, "keeps the live action for invoking");
        n.summary = "changed";
        compare(v.summary, "S", "a copy, not a view");
    }

    function test_snapshot_null() {
        const v = Notify.snapshot(null);
        compare(v.summary, "");
        compare(v.actions.length, 0);
        compare(v.urgency, 1);
        compare(v.desktopEntry, "");
        compare(v.appIcon, "");
    }

    function test_snapshot_app() {
        const v = Notify.snapshot({ summary: "", body: "", appName: "Telegram Desktop", appIcon: "org.telegram.desktop", desktopEntry: "org.telegram.desktop", image: "", urgency: 1, expireTimeout: -1, hasInlineReply: false, inlineReplyPlaceholder: "", actions: [] });
        compare(v.desktopEntry, "org.telegram.desktop");
        compare(v.appIcon, "org.telegram.desktop");
    }

    // Windows as niri sends them (only the fields appWindow reads).
    function windows() {
        const t = (secs, nanos) => ({ secs: secs, nanos: nanos });
        return [
            { id: 2, app_id: "Alacritty", is_focused: true, focus_timestamp: t(300, 0) },
            { id: 5, app_id: "org.telegram.desktop", is_focused: false, focus_timestamp: t(100, 0) },
            { id: 9, app_id: "firefox", is_focused: false, focus_timestamp: t(200, 0) },
            { id: 11, app_id: "firefox", is_focused: false, focus_timestamp: t(200, 5) },
            { id: 13, app_id: "foot", is_focused: false },
            { id: 12, app_id: "foot", is_focused: false, focus_timestamp: null },
            { id: 14, app_id: null, is_focused: false }
        ];
    }

    function test_appWindow_data() {
        const n = (desktopEntry, appIcon, appName) => ({ desktopEntry: desktopEntry, appIcon: appIcon, appName: appName });
        return [
            { tag: "desktop-entry hint", n: n("org.telegram.desktop", "", "Telegram Desktop"), expected: 5 },
            { tag: "hint ignores case and .desktop", n: n("Org.Telegram.Desktop.desktop", "", ""), expected: 5 },
            { tag: "icon name when no hint", n: n("", "org.telegram.desktop", "Telegram Desktop"), expected: 5 },
            { tag: "icon from an image://icon URL (archived)", n: n("", "image://icon/org.telegram.desktop", "Telegram Desktop"), expected: 5 },
            { tag: "icon path is not a name", n: n("", "/usr/share/icons/foot.png", "nothing"), expected: -1 },
            { tag: "app name last", n: n("", "", "Firefox"), expected: 11 },
            { tag: "hint without a window falls back", n: n("org.mozilla.firefox", "", "firefox"), expected: 11 },
            { tag: "focused last wins", n: n("firefox", "", ""), expected: 11 },
            { tag: "no timestamps: lowest id", n: n("foot", "", ""), expected: 12 },
            { tag: "focused window wins", n: n("alacritty", "", ""), expected: 2 },
            { tag: "no match", n: n("nope", "nope", "Nope"), expected: -1 },
            { tag: "nothing given never matches a window without app_id", n: n("", "", ""), expected: -1 },
        ];
    }

    function test_appWindow(data) {
        compare(Notify.appWindow(data.n, windows()), data.expected);
    }

    function test_appWindow_focusedAmongSeveral() {
        const w = windows();
        w[2].is_focused = true; // firefox 9, older timestamp
        compare(Notify.appWindow({ desktopEntry: "firefox", appIcon: "", appName: "" }, w), 9);
    }

    // Swipe end: past the fraction of the width the card leaves that way.
    function test_swipeOutcome_data() {
        return [
            { tag: "in place", offset: 0, width: 360, out: 0 },
            { tag: "short right", offset: 100, width: 360, out: 0 },
            { tag: "short left", offset: -100, width: 360, out: 0 },
            { tag: "far right", offset: 200, width: 360, out: 1 },
            { tag: "far left", offset: -200, width: 360, out: -1 },
            { tag: "exactly the threshold", offset: 126, width: 360, out: 1 },
            { tag: "no width", offset: 50, width: 0, out: 0 },
        ];
    }

    function test_swipeOutcome(data) {
        compare(Notify.swipeOutcome(data.offset, data.width, 0.35), data.out);
    }

    // Touchpads send pixel deltas; a mouse tilt wheel only angle deltas.
    function test_swipeDelta_data() {
        return [
            { tag: "pixels win", pixel: 12, angle: 96, out: 12 },
            { tag: "angle only", pixel: 0, angle: 120, out: 15 },
            { tag: "left", pixel: -7, angle: -56, out: -7 },
            { tag: "nothing", pixel: 0, angle: 0, out: 0 },
        ];
    }

    function test_swipeDelta(data) {
        compare(Notify.swipeDelta(data.pixel, data.angle), data.out);
    }
}
