import QtQuick
import QtTest
import "../lib/monitors.js" as Monitors

TestCase {
    name: "Monitors"

    readonly property var output: ({
            connector: "DP-1",
            description: "Test Panel 123",
            make: "Test",
            model: "Panel",
            serial: "123",
            modes: [
                {
                    width: 3840,
                    height: 2160,
                    refresh_millihz: 60000
                }
            ],
            current_mode: 0,
            logical: {
                x: 0,
                y: 0,
                width: 2560,
                height: 1440,
                scale: 1.5,
                transform: "normal"
            },
            vrr_supported: true,
            vrr_enabled: false
        })

    function test_displayRetainsReportedGeometryWithoutAMode() {
        const unknownMode = Object.assign({}, output, {
            current_mode: null
        });
        const rect = Monitors.display({
            match: {
                connector: "DP-1"
            }
        }, unknownMode, 0);
        compare(rect.width, 2560);
        compare(rect.height, 1440);
    }

    function test_displayProjectsStagedRotationAndScale() {
        const config = Monitors.fromOutputs([output], []);
        const rect = Monitors.display(Object.assign({}, config.outputs[0], {
            scale: 2,
            transform: "flipped-90"
        }), output, 0);
        compare(rect.width, 1080);
        compare(rect.height, 1920);
    }

    function test_layoutComparisonIgnoresActiveVrr() {
        verify(Monitors.sameLayout([output], [Object.assign({}, output, {
                vrr_enabled: true
            })]));
        verify(!Monitors.sameLayout([output], []));
        verify(!Monitors.sameLayout([output], [Object.assign({}, output, {
                logical: null
            })]));
    }

    function test_draftCannotTurnOffEveryConnectedDisplay() {
        const disabling = {
            match: {
                connector: "DP-1"
            },
            enabled: false
        };
        const second = Object.assign({}, output, {
            connector: "HDMI-A-1"
        });
        verify(!Monitors.leavesOutputEnabled([disabling], [output]));
        verify(Monitors.leavesOutputEnabled([disabling], [output, second]));
        verify(Monitors.leavesOutputEnabled([disabling,
            {
                match: {
                    connector: "HDMI-A-1"
                },
                enabled: true
            }
        ], [output, Object.assign({}, second, {
                logical: null
            })]));
        verify(!Monitors.leavesOutputEnabled([disabling,
            {
                match: {
                    connector: "HDMI-A-1"
                },
                enabled: true
            }
        ], [output]));
    }

    function test_geometryWarnsAboutOverlapButAllowsTouchingEdges() {
        const first = {
            x: 0,
            y: 0,
            width: 100,
            height: 100,
            enabled: true,
            connected: true
        };
        const touching = Object.assign({}, first, {
            x: 100
        });
        const overlapping = Object.assign({}, first, {
            x: 99
        });
        compare(Monitors.overlappingDisplays([first, touching]), [false, false]);
        compare(Monitors.overlappingDisplays([first, overlapping]), [true, true]);
        compare(Monitors.overlappingDisplays([first, Object.assign({}, overlapping, {
                enabled: false
            })]), [false, false]);
    }

    function test_snapReturnsMatchingEdgeAndCenterGuides() {
        const other = {
            x: 100,
            width: 60,
            enabled: true,
            connected: true
        };
        compare(Monitors.snap(158, 40, [other], "x", "width", 8), {
            position: 160,
            guide: 160
        });
        compare(Monitors.snap(62, 40, [other], "x", "width", 8), {
            position: 60,
            guide: 100
        });
        compare(Monitors.snap(108, 40, [other], "x", "width", 8), {
            position: 110,
            guide: 130
        });
        compare(Monitors.snap(158, 40, [Object.assign({}, other, {
                connected: false
            })], "x", "width", 8), {
            position: 158,
            guide: null
        });
    }

    function test_layoutBoundsFollowDisplaysPastCanvasEdges() {
        const external = {x: 0, y: 0, width: 3840, height: 2560};
        const panel = {x: 800, y: 2560, width: 2240, height: 1400};
        compare(Monitors.layoutBounds([external, panel]), {x: 0, y: 0, width: 3840, height: 3960});
        const above = Object.assign({}, panel, {y: -1400});
        compare(Monitors.layoutBounds([external, above]), {x: 0, y: -1400, width: 3840, height: 3960});
        const farther = Object.assign({}, panel, {x: 15000, y: -7000});
        compare(Monitors.layoutBounds([external, farther]), {x: 0, y: -7000, width: 17240, height: 9560});
        compare(Monitors.layoutBounds([farther]), farther);
    }

    function test_enabledDraftUsesPreferredGeometryForAnOutputThatIsOff() {
        const disabled = Object.assign({}, output, {
            logical: null,
            current_mode: null,
            modes: [
                {
                    width: 1024,
                    height: 768,
                    refresh_millihz: 60000,
                    is_preferred: false
                },
                {
                    width: 2240,
                    height: 1400,
                    refresh_millihz: 60021,
                    is_preferred: true
                }
            ]
        });
        const rect = Monitors.display({
            match: {
                connector: "DP-1"
            },
            enabled: true,
            position: {
                x: 800,
                y: 2560
            }
        }, disabled, 0);
        verify(rect.enabled);
        compare(rect.width, 2240);
        compare(rect.height, 1400);
        compare(rect.x, 800);
        compare(rect.y, 2560);
    }
}
