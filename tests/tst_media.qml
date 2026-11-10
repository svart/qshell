import QtQuick
import QtTest
import "../lib/media.js" as Media

TestCase {
    name: "Media"

    function test_trackKey() {
        compare(Media.trackKey("org.mpris.MediaPlayer2.firefox.instance_1_1775", "Poison", "TROE", "Live at the Red-Wave"), "org.mpris.MediaPlayer2.firefox.instance_1_1775\nPoison\nTROE\nLive at the Red-Wave");
        compare(Media.trackKey("p", "", "a", "b"), "", "no title, no key");
        verify(Media.trackKey("p", "T", "A", "") !== Media.trackKey("q", "T", "A", ""), "other player");
    }

    function test_artUrl_data() {
        return [
            { tag: "own art wins", live: "file:///new.png", key: "k", keptKey: "k", kept: "file:///old.png", expected: "file:///new.png" },
            { tag: "dropped art, same track", live: "", key: "k", keptKey: "k", kept: "file:///old.png", expected: "file:///old.png" },
            { tag: "dropped art, other track", live: "", key: "k2", keptKey: "k", kept: "file:///old.png", expected: "" },
            { tag: "no track", live: "", key: "", keptKey: "", kept: "file:///old.png", expected: "" },
        ];
    }

    function test_artUrl(data) {
        compare(Media.artUrl(data.live, data.key, data.keptKey, data.kept), data.expected);
    }
}
