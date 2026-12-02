import QtQuick
import QtTest
import "../lib/launcher.js" as Launcher

TestCase {
    name: "Launcher"

    readonly property real day: 24 * 3600 * 1000

    function item(key, title, extra) {
        return Object.assign({ key: key, title: title, subtitle: "", icon: "", terms: [], kind: "app" }, extra || {});
    }

    function titles(results) {
        return results.map(r => r.item.title);
    }

    // --- matchText: one query word against one text ---

    function test_match_tiers() {
        const exact = Launcher.matchText("files", "Files");
        const prefix = Launcher.matchText("fi", "Files");
        const word = Launcher.matchText("con", "Volume Control");
        const initials = Launcher.matchText("vc", "Volume Control");
        const sub = Launcher.matchText("lum", "Volume Control");
        const fuzzy = Launcher.matchText("vlct", "Volume Control");
        verify(exact.score > prefix.score, "exact over prefix");
        verify(prefix.score > word.score, "prefix over word start");
        verify(word.score > initials.score, "word start over initials");
        verify(initials.score > sub.score, "initials over substring");
        verify(sub.score > fuzzy.score, "substring over in-order letters");
        verify(fuzzy.score > 0);
    }

    function test_match_none() {
        compare(Launcher.matchText("xyz", "Files"), null);
        compare(Launcher.matchText("sf", "Files"), null, "letters out of order");
        compare(Launcher.matchText("", "Files"), null);
    }

    function test_file_basename_substring_ranking() {
        const files = [
            item("1", "Manifest.md", { kind: "file" }),
            item("2", "Nifest", { kind: "folder" }),
            item("3", "A directory", { kind: "folder", subtitle: "/home/nifest" }),
            item("4", "Nineties", { kind: "file" })
        ];
        const providers = [{ id: "files", items: files }];
        compare(titles(Launcher.rank(providers, "nifest", {}, 0)), ["Nifest", "Manifest.md"]);
        const matches = Launcher.rank(providers, "if", {}, 0);
        compare(titles(matches), ["Nifest", "Manifest.md"]);
        compare(matches[1].positions, [3, 4]);
    }

    function test_match_caseInsensitive() {
        verify(Launcher.matchText("FIRE", "firefox") !== null);
        verify(Launcher.matchText("fire", "FireFox") !== null);
    }

    function test_match_positions() {
        compare(Launcher.matchText("fi", "Files").positions, [0, 1]);
        compare(Launcher.matchText("con", "Volume Control").positions, [7, 8, 9]);
        compare(Launcher.matchText("vc", "Volume Control").positions, [0, 7]);
        compare(Launcher.matchText("lum", "Volume Control").positions, [2, 3, 4]);
        compare(Launcher.matchText("vlct", "Volume Control").positions, [0, 2, 7, 10]);
    }

    function test_match_wordStarts() {
        // Separators and camelCase start words.
        verify(Launcher.matchText("calc", "gnome-calculator").score >= Launcher.matchText("con", "Volume Control").score);
        compare(Launcher.matchText("ws", "WezTerm Shell").positions, [0, 8]);
        compare(Launcher.matchText("pc", "pavuControl").positions, [0, 4], "camelCase");
    }

    function test_match_fuzzyPrefersCompact() {
        const tight = Launcher.matchText("frx", "firefox");
        const loose = Launcher.matchText("frx", "fabcdrabcdefghx");
        verify(tight.score > loose.score);
    }

    // Short queries and stray letters: no noise.
    function test_match_looseNeedsThreeLetters() {
        compare(Launcher.matchText("lu", "Volume Control"), null, "no 2-letter substring");
        compare(Launcher.matchText("fx", "Firefox"), null, "no 2-letter in-order match");
        verify(Launcher.matchText("lum", "Volume Control") !== null);
    }

    function test_match_fuzzyStartsAtWord() {
        compare(Launcher.matchText("fgr", "Configure"), null, "first letter mid-word");
        verify(Launcher.matchText("cfg", "Configure") !== null);
    }

    function test_match_strict() {
        // Search terms: only whole words and word starts.
        verify(Launcher.matchText("brow", "web browser", true) !== null);
        compare(Launcher.matchText("rows", "web browser", true), null, "no substring");
        compare(Launcher.matchText("wb", "web browser", true), null, "no initials");
        compare(Launcher.matchText("wbbr", "web browser", true), null, "no in-order letters");
    }

    // --- scoreItem: every query word must match the title or a term ---

    function test_scoreItem_allWordsMustMatch() {
        const it = item("a", "New Private Window", { terms: ["firefox"] });
        verify(Launcher.scoreItem(["priv"], it) !== null);
        verify(Launcher.scoreItem(["firefox", "priv"], it) !== null, "one word in a term");
        compare(Launcher.scoreItem(["firefox", "zzz"], it), null);
    }

    function test_scoreItem_titleOverTerms() {
        const byTitle = Launcher.scoreItem(["files"], item("a", "Files"));
        const byTerm = Launcher.scoreItem(["files"], item("b", "Nautilus", { terms: ["files"] }));
        verify(byTitle.score > byTerm.score);
        compare(byTerm.positions, [], "no bold letters for a term match");
    }

    // --- swapLayout: Russian layout keys → English letters ---

    function test_swapLayout() {
        compare(Launcher.swapLayout("ашкуащч"), "firefox");
        compare(Launcher.swapLayout("АШКУ"), "fire", "upper case");
        compare(Launcher.swapLayout("abc"), "abc", "latin unchanged");
        compare(Launcher.swapLayout("ЖЭХЪБЮ"), ";'[],.");
    }

    // --- usage ---

    function test_frecency_decays() {
        const u0 = Launcher.recordUse({}, "apps:a", 0);
        compare(Launcher.frecency(u0["apps:a"], 0), 1);
        fuzzyCompare(Launcher.frecency(u0["apps:a"], 14 * day), 0.5, 1e-9, "half-life 14 days");
        const u1 = Launcher.recordUse(u0, "apps:a", 14 * day);
        fuzzyCompare(Launcher.frecency(u1["apps:a"], 14 * day), 1.5, 1e-9);
        compare(Launcher.frecency(undefined, 0), 0);
    }

    function test_recordUse_doesNotMutate() {
        const u0 = {};
        Launcher.recordUse(u0, "k", 0);
        compare(Object.keys(u0).length, 0);
    }

    function test_usage_roundTripAndCap() {
        let u = {};
        for (let i = 0; i < 5; i++)
            u = Launcher.recordUse(u, "k" + i, i * day);
        const back = Launcher.parseState(Launcher.serializeState({ usage: u, view: "grid" }, 5 * day, 3));
        compare(Object.keys(back.usage).sort(), ["k2", "k3", "k4"], "keeps the highest");
        compare(back.usage.k4.t, 4 * day);
        compare(back.view, "grid");
    }

    function test_parseState_garbage() {
        const empty = { usage: {}, view: "list" };
        compare(Launcher.parseState(""), empty);
        compare(Launcher.parseState("{broken"), empty);
        compare(Launcher.parseState(JSON.stringify({ version: 2, items: {} })), empty);
        const mixed = Launcher.parseState(JSON.stringify({ version: 1, items: { ok: { s: 2, t: 5 }, bad: { s: "x", t: 1 }, neg: { s: -1, t: 1 } } }));
        compare(Object.keys(mixed.usage), ["ok"]);
    }

    function test_parseState_view() {
        compare(Launcher.parseState(JSON.stringify({ version: 1, items: {} })).view, "list", "files from before the switch");
        compare(Launcher.parseState(JSON.stringify({ version: 1, items: {}, view: "tiles" })).view, "list", "unknown view");
        compare(Launcher.parseState(JSON.stringify({ version: 1, view: "grid" })).view, "grid", "view without usage");
        verify(Launcher.isView("list") && Launcher.isView("grid"));
        verify(!Launcher.isView("icons") && !Launcher.isView(""));
    }

    // --- rank ---

    function test_rank_emptyQuery_usageThenName() {
        const items = [item("b", "Beta"), item("a", "Alpha"), item("c", "Gamma")];
        const usage = Launcher.recordUse({}, "apps:c", 0);
        compare(titles(Launcher.rank([{ id: "apps", items: items }], "", usage, 0)), ["Gamma", "Alpha", "Beta"]);
    }

    function test_rank_emptyQuery_byGroup() {
        // An empty Actions tab lists each app's actions together.
        const items = [item("1", "New Window", { group: "Firefox" }), item("2", "Configure", { group: "Flameshot" }), item("3", "Private Window", { group: "Firefox" })];
        compare(titles(Launcher.rank([{ id: "apps", items: items }], "", {}, 0)), ["New Window", "Private Window", "Configure"]);
    }

    function test_rank_kinds() {
        // One tab: only its kinds; "firefox" finds all Firefox actions by
        // their app's name.
        const items = [item("ff", "Firefox"), item("ff#p", "New Private Window", { kind: "action", terms: ["firefox"] }), item("ff#w", "New Window", { kind: "action", terms: ["firefox"] })];
        const p = [{ id: "apps", items: items }];
        compare(titles(Launcher.rank(p, "firefox", {}, 0, undefined, ["app"])), ["Firefox"]);
        compare(titles(Launcher.rank(p, "firefox", {}, 0, undefined, ["action"])), ["New Window", "New Private Window"]);
        compare(Launcher.rank(p, "", {}, 0, undefined, ["action"]).length, 2, "an empty query lists the tab's items");
        compare(Launcher.rank(p, "firefox", {}, 0).length, 3, "no kinds: everything");
    }

    function test_rank_scatteredFallbackPerTab() {
        // Strong app matches do not hide the only (scattered) action match.
        const items = [item("t", "Terminal"), item("a#x", "Toggle Remote", { kind: "action" })];
        const p = [{ id: "apps", items: items }];
        compare(titles(Launcher.rank(p, "term", {}, 0, undefined, ["action"])), ["Toggle Remote"]);
    }

    function test_sortResults_combinesTabRankings() {
        const apps = { id: "apps", items: [
                item("t", "Terminal"),
                item("a#x", "Toggle Remote", { kind: "action" })
            ] };
        const commands = { id: "commands", items: [item("t", "Terminal Settings", { kind: "command" })] };
        const files = { id: "files", items: [item("t", "Terminal.txt", { kind: "file" })] };
        const sources = [apps, commands, files];
        const usage = Launcher.recordUse(
            Launcher.recordUse({}, "commands:t", 0), "files:t", 0);
        const results = ["app", "action", "command", "file"].map(
            kind => Launcher.rank(sources, "term", usage, 0, undefined, [kind])[0]);

        compare(titles(Launcher.sortResults(results, true)),
            ["Terminal.txt", "Terminal Settings", "Terminal", "Toggle Remote"]);

        const emptyResults = ["app", "action", "command"].map(
            kind => Launcher.rank(sources, "", usage, 0, undefined, [kind])[0]);
        compare(titles(Launcher.sortResults(emptyResults, false)),
            ["Terminal Settings", "Terminal", "Toggle Remote"]);
    }

    function test_rank_matchQualityThenUsage() {
        const items = [item("files", "Files"), item("firefox", "Firefox"), item("fx", "Effects Fixer")];
        let usage = {};
        for (let i = 0; i < 20; i++)
            usage = Launcher.recordUse(usage, "apps:firefox", 0);
        const r = Launcher.rank([{ id: "apps", items: items }], "fi", usage, 0);
        compare(titles(r), ["Firefox", "Files", "Effects Fixer"], "usage reorders equal prefixes");
        const exact = Launcher.rank([{ id: "apps", items: items }], "files", usage, 0);
        compare(exact[0].item.title, "Files", "an exact title beats heavy usage of a prefix match");
    }

    function test_rank_tieBreakShorterThenName() {
        const items = [item("b", "Calculator Pro"), item("a", "Calculator")];
        compare(titles(Launcher.rank([{ id: "apps", items: items }], "calc", {}, 0)), ["Calculator", "Calculator Pro"]);
    }

    function test_rank_scatteredOnlyAsFallback() {
        const items = [item("a", "Alacritty", { terms: ["terminal"] }), item("t", "Telegram")];
        compare(titles(Launcher.rank([{ id: "apps", items: items }], "term", {}, 0)), ["Alacritty"], "a real match hides letters-in-order ones");
        compare(titles(Launcher.rank([{ id: "apps", items: items }], "tlgm", {}, 0)), ["Telegram"], "alone, they show");
    }

    function test_rank_wrongLayout() {
        const items = [item("firefox", "Firefox"), item("files", "Files")];
        compare(titles(Launcher.rank([{ id: "apps", items: items }], "ашку", {}, 0)), ["Firefox"]);
    }

    function test_rank_resultShape() {
        const r = Launcher.rank([{ id: "apps", items: [item("f", "Files")] }], "fi", {}, 0);
        compare(r[0].provider, "apps");
        compare(r[0].usageKey, "apps:f");
        compare(r[0].positions, [0, 1]);
    }

    function test_rank_severalProvidersAndLimit() {
        const a = { id: "apps", items: [item("1", "Foo app")] };
        const f = { id: "files", items: [item("1", "foo.txt", { kind: "file" })] };
        const r = Launcher.rank([a, f], "foo", {}, 0);
        compare(r.length, 2);
        compare(Launcher.rank([a, f], "foo", {}, 0, 1).length, 1);
        compare(r.map(x => x.usageKey).sort(), ["apps:1", "files:1"], "keys are per provider");
    }

    // --- highlight ---

    function test_highlight() {
        compare(Launcher.highlight("Files", [0, 1]), "<b>Fi</b>les");
        compare(Launcher.highlight("Volume Control", [0, 7]), "<b>V</b>olume <b>C</b>ontrol");
        compare(Launcher.highlight("A & <B>", [0]), "<b>A</b> &amp; &lt;B&gt;", "escaped");
        compare(Launcher.highlight("Files", []), "Files");
    }
}
