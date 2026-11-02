import QtQuick
import QtTest
import "../lib/audio.js" as Audio

TestCase {
    name: "Audio"

    readonly property var formats: ({
        format: "{icon} {volume}%",
        bluetooth: "B {icon} {volume}%",
        muted: "M",
        icons: { headphone: ["h0", "h1", "h2"], default: ["d0", "d1", "d2"] },
    })

    // Port keys in waybar's order (pulseaudio.cpp); first substring match wins.
    function test_portKey_data() {
        return [
            { tag: "UCM speaker sink", text: "alsa_output.pci-0000_00_1f.3-platform-skl_hda_dsp_generic.HiFi__Speaker__sink", expected: "speaker" },
            { tag: "UCM headphones sink", text: "alsa_output.pci-0000_00_1f.3-platform-skl_hda_dsp_generic.HiFi__Headphones__sink", expected: "headphone" },
            { tag: "UCM hdmi before hifi", text: "alsa_output.pci-0000_00_1f.3-platform-skl_hda_dsp_generic.HiFi__HDMI1__sink", expected: "hdmi" },
            { tag: "bluetooth form factor", text: "headphone bluez_output.00_11_22_33_44_55.1", expected: "headphone" },
            { tag: "nothing", text: "foo", expected: "" },
        ];
    }

    function test_portKey(data) {
        compare(Audio.portKey(data.text), data.expected);
    }

    function test_isBluetooth() {
        verify(Audio.isBluetooth("bluez_output.00_11_22_33_44_55.1"));
        verify(Audio.isBluetooth("bluez_output.00_11.a2dp-sink"));
        verify(!Audio.isBluetooth("alsa_output.pci-0000_00_1f.3-platform-skl_hda_dsp_generic.HiFi__Speaker__sink"));
    }

    function test_label_data() {
        return [
            { tag: "speaker", s: { volume: 50, muted: false, bluetooth: false, port: "speaker" }, expected: "d1 50%" },
            { tag: "headphone icons", s: { volume: 100, muted: false, bluetooth: false, port: "headphone" }, expected: "h2 100%" },
            { tag: "muted", s: { volume: 50, muted: true, bluetooth: false, port: "speaker" }, expected: "M" },
            { tag: "bluetooth", s: { volume: 10, muted: false, bluetooth: true, port: "headphone" }, expected: "B h0 10%" },
            { tag: "bluetooth muted uses format-muted", s: { volume: 10, muted: true, bluetooth: true, port: "" }, expected: "M" },
        ];
    }

    function test_label(data) {
        compare(Audio.label(data.s, formats), data.expected);
    }

    function test_stepVolume_data() {
        return [
            { tag: "up 1%", volume: 0.43, steps: -1, expected: 0.44 },
            { tag: "down 1%", volume: 0.43, steps: 1, expected: 0.42 },
            { tag: "two notches up", volume: 0.43, steps: -2, expected: 0.45 },
            { tag: "max 100%", volume: 0.995, steps: -1, expected: 1.0 },
            { tag: "min 0%", volume: 0.004, steps: 1, expected: 0 },
            { tag: "float noise rounded", volume: 0.07 + 0.0000001, steps: -1, expected: 0.08 },
        ];
    }

    function test_stepVolume(data) {
        fuzzyCompare(Audio.stepVolume(data.volume, data.steps), data.expected, 1e-9);
    }

    // `pactl -f json list sinks` shapes (this laptop's names, 2026-11-02).
    function test_parseSinks() {
        const json = JSON.stringify([
            { name: "alsa_output.pci-0000_00_1f.3-platform-skl_hda_dsp_generic.HiFi__HDMI1__sink", description: "Alder Lake PCH-P High Definition Audio Controller HDMI / DisplayPort 1 Output (Stereo)", active_port: "[Out] HDMI1", ports: [{ name: "[Out] HDMI1", description: "HDMI / DisplayPort 1 Output", availability: "not available" }] },
            { name: "alsa_output.pci-0000_00_1f.3-platform-skl_hda_dsp_generic.HiFi__Speaker__sink", description: "Alder Lake PCH-P High Definition Audio Controller Speaker", active_port: "[Out] Speaker", ports: [{ name: "[Out] Speaker", description: "Speaker", availability: "availability unknown" }] },
            { name: "bluez_output.2C_FD_B4_04_EB_60.1", description: "JBL Flip Essential", active_port: "speaker-output", ports: [{ name: "speaker-output", description: "Speaker", availability: "available" }] }
        ]);
        const list = Audio.parseSinks(json, "bluez_output.2C_FD_B4_04_EB_60.1");
        compare(list.map(s => s.label), ["Speaker", "JBL Flip Essential"], "unplugged HDMI hidden");
        verify(list[1].isDefault && !list[0].isDefault);
        compare(Audio.parseSinks("broken", "").length, 0);
    }
}
