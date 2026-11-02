import QtQuick
import QtTest
import "../lib/scroll.js" as Scroll

TestCase {
    name: "Scroll"

    // Qt wheel angleDelta: +120 per notch up. Steps follow waybar: up = -1.
    function test_steps_data() {
        return [
            { tag: "one notch up", acc: 0, delta: 120, steps: -1, rest: 0 },
            { tag: "one notch down", acc: 0, delta: -120, steps: 1, rest: 0 },
            { tag: "two notches", acc: 0, delta: 240, steps: -2, rest: 0 },
            { tag: "partial accumulates", acc: 0, delta: 50, steps: 0, rest: 50 },
            { tag: "partial completes", acc: 80, delta: 50, steps: -1, rest: 10 },
            { tag: "direction change keeps sign", acc: 80, delta: -100, steps: 0, rest: -20 },
            { tag: "down with remainder", acc: -100, delta: -150, steps: 2, rest: -10 },
        ];
    }

    function test_steps(data) {
        const r = Scroll.steps(data.acc, data.delta);
        compare(r.steps, data.steps);
        compare(r.rest, data.rest);
    }
}
