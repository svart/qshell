import QtQuick
import QtTest
import "../lib/menu.js" as Menu

TestCase {
    name: "Menu"

    function shape(entries) {
        return entries.map(e => e.isSeparator ? "-" : e.text).join(",");
    }

    function entries(spec) {
        return spec.split(",").map(t => t === "-" ? { isSeparator: true, text: "" } : { isSeparator: false, text: t });
    }

    function test_collapseSeparators_data() {
        return [
            { tag: "unchanged", input: "a,-,b", expected: "a,-,b" },
            { tag: "double collapses (blueman)", input: "a,-,-,b", expected: "a,-,b" },
            { tag: "leading dropped", input: "-,a,b", expected: "a,b" },
            { tag: "trailing dropped", input: "a,b,-,-", expected: "a,b" },
            { tag: "only separators", input: "-,-", expected: "" },
        ];
    }

    function test_collapseSeparators(data) {
        compare(shape(Menu.collapseSeparators(entries(data.input))), data.expected);
    }

    function test_collapseSeparators_empty() {
        compare(Menu.collapseSeparators([]).length, 0);
    }
}
