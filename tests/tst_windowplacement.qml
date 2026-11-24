import QtQuick
import QtTest
import "../lib/windowplacement.js" as Placement

TestCase {
    name: "WindowPlacement"

    readonly property var laptop: ({ name: "eDP-1", model: "Internal", serial: "", width: 1500, height: 1000 })
    readonly property var external: ({ name: "DP-1", model: "External", serial: "1234", width: 2400, height: 1600 })
    readonly property var floating: ({ monitor: external, size: [1000, 800], position: [900, 500] })
    readonly property var tiled: ({ monitor: external, size: [1400, 1000] })

    function test_appTrackingPolicy() {
        verify(!Placement.matchesApp([], "todoist"));
        verify(!Placement.matchesApp(["todoist"], null));
        verify(!Placement.matchesApp(["todoist"], ""));
        const selected = ["org.example.Client"];
        verify(Placement.matchesApp(selected, "org.example.Client"));
        verify(Placement.matchesApp(selected, "ExampleClient", "org.example.Client"));
        verify(!Placement.matchesApp(selected, "org.unrelated.client"));
    }

    function test_floatingRulesOnlyMatchLiteralAppIds() {
        compare(Placement.floatingRulesText([]), "");
        const rule = Placement.floatingRulesText([["org.example.Client", "Client+Beta", "Client+Beta"]]);
        const components = rule.split("\n");
        compare(components[2].trim(), "open-floating true");
        const pattern = new RegExp(JSON.parse(components[1].trim().slice("match app-id=".length)));
        verify(pattern.test("org.example.Client"));
        verify(pattern.test("Client+Beta"));
        verify(!pattern.test("orgXexampleXClient"));
        verify(!pattern.test("old-Client+Beta"));
    }

    function test_restoreOnSavedMonitor() {
        const plan = Placement.plan(floating, laptop, [laptop, external], "floating", false);
        compare(plan.output, "DP-1");
        compare(plan.size, ["1000", "800"]);
        compare(plan.position, [900, 500]);
        verify(!plan.fit);
    }

    function test_recognizeMonitorOnAnotherConnector() {
        const docked = Object.assign({}, external, { name: "DP-3" });
        compare(Placement.plan(tiled, laptop, [laptop, docked], "tiled", false).output, "DP-3");
    }

    function test_treatReplacementOnSameConnectorAsMissing() {
        const replacement = Object.assign({}, external, { serial: "other" });
        compare(Placement.plan(tiled, laptop, [laptop, replacement], "tiled", false).output, "eDP-1");
    }

    function test_missingMonitorScalesBothModes() {
        const plan = Placement.plan(floating, laptop, [laptop], "floating", false);
        compare(plan.output, "eDP-1");
        compare(plan.size, ["625", "500"]);
        compare(plan.position, [562.5, 312.5]);
        verify(plan.fit);
        compare(Placement.plan(tiled, laptop, [laptop], "tiled", false).size, ["875", "625"]);
    }

    function test_sameMonitorWithNewDimensionsFits() {
        const rotated = Object.assign({}, external, { width: 1600, height: 2400 });
        const plan = Placement.plan(floating, rotated, [rotated], "floating", false);
        verify(plan.fit);
        compare(plan.size, ["667", "1200"]);
        compare(plan.position, [600, 750]);
    }

    function test_firstTilingDefaultsAndSharedColumn() {
        const plan = Placement.plan(null, laptop, [laptop], "tiled", true);
        compare(plan.size, ["50%", "70%"]);
        verify(plan.center);
        compare(Placement.plan(null, laptop, [laptop], "tiled", false), null);
        compare(Placement.plan(null, laptop, [laptop], "floating", false), null);
        const tile = { id: 5, workspace_id: 2, is_floating: false, layout: { pos_in_scrolling_layout: [3, 1] } };
        const neighbor = { id: 6, workspace_id: 2, is_floating: false, layout: { pos_in_scrolling_layout: [3, 2] } };
        verify(!Placement.ownsColumn(tile, [tile, neighbor]));
        verify(Placement.ownsColumn(tile, [tile, Object.assign({}, neighbor, { workspace_id: 7 })]));
    }

    function test_relativeMovementUsesTilePositionAndFits() {
        const layout = { tile_pos_in_workspace_view: [100, 125], tile_size: [900, 800] };
        compare(Placement.moveDelta([-30, 400], layout, laptop, false), [-130, 275]);
        compare(Placement.moveDelta([-30, 400], layout, laptop, true), [-100, 75]);
        compare(Placement.moveDelta([100, 125], layout, laptop, false), null);
    }

    function test_persistValidRecords() {
        const input = new Map([["app", { floating, tiled }], ["other", { tiled: { monitor: external, size: [0, 0] } }]]);
        const result = Placement.readRecords(Placement.serialize(input));
        compare(result.get("app"), { floating, tiled });
        compare(result.size, 1);
        compare(Placement.readRecords("invalid JSON").size, 0);
    }
}
