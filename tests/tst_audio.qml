import QtQuick
import QtTest
import "../lib/audio.js" as Audio

TestCase {
    name: "Audio"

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
