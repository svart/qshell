import QtQuick
import QtTest
import "../lib/xkb.js" as Xkb

TestCase {
    name: "Xkb"

    // Structure as in /usr/share/X11/xkb/rules/evdev.xml (xkeyboard-config).
    readonly property string registry: `
<xkbConfigRegistry version="1.1">
  <layoutList>
    <layout>
      <configItem>
        <name>us</name>
        <!-- Keyboard indicator for English layouts -->
        <shortDescription>en</shortDescription>
        <description>English (US)</description>
      </configItem>
      <variantList>
        <variant>
          <configItem>
            <name>intl</name>
            <description>English (US, intl., with dead keys)</description>
          </configItem>
        </variant>
        <variant>
          <configItem>
            <name>chr</name>
            <shortDescription>chr</shortDescription>
            <description>Cherokee</description>
          </configItem>
        </variant>
      </variantList>
    </layout>
    <layout>
      <configItem>
        <name>ru</name>
        <shortDescription>ru</shortDescription>
        <description>Russian</description>
      </configItem>
    </layout>
    <layout>
      <configItem>
        <name>xx</name>
        <description>Made &amp; Up</description>
      </configItem>
    </layout>
  </layoutList>
</xkbConfigRegistry>`

    function test_shortNames() {
        const names = Xkb.shortNames(registry);
        compare(names["English (US)"], "en");
        compare(names["Russian"], "ru");
        compare(names["English (US, intl., with dead keys)"], "en", "variant inherits the layout's");
        compare(names["Cherokee"], "chr", "variant's own wins");
        compare(names["Made & Up"], undefined, "no short name: not in the map");
    }

    function test_shortName_fallback() {
        const names = Xkb.shortNames(registry);
        compare(Xkb.shortName(names, "Russian"), "ru");
        compare(Xkb.shortName(names, "Made & Up"), "Made & Up");
    }
}
