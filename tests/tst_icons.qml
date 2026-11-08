import QtQuick
import QtTest
import "../lib/icons.js" as Icons

TestCase {
    name: "Icons"

    function test_parseIconPath() {
        compare(Icons.parseIconPath("/usr/share/icons/hicolor/64x64/apps/chromium.png"), { name: "chromium", theme: "hicolor", size: 64, scalable: false, path: "/usr/share/icons/hicolor/64x64/apps/chromium.png" });
        compare(Icons.parseIconPath("/usr/share/icons/hicolor/32x32@2/apps/a.png").size, 64, "@2 doubles the pixels");
        const svg = Icons.parseIconPath("/usr/share/icons/hicolor/scalable/apps/org.gnome.Calculator.svg");
        compare(svg.name, "org.gnome.Calculator", "dots in the name stay");
        compare(svg.scalable, true);
        const pix = Icons.parseIconPath("/usr/share/pixmaps/anki.png");
        compare(pix.theme, "pixmaps");
        compare(pix.size, 0, "size unknown");
        compare(Icons.parseIconPath("/usr/share/pixmaps/Alacritty.svg").scalable, true);
        compare(Icons.parseIconPath("/usr/share/icons/hicolor/scalable/devices/blueman-device.svg").name, "blueman-device", "apps use icons of other contexts too");
        compare(Icons.parseIconPath("/usr/share/icons/hicolor/16x16/stock/chart/c.png").size, 16, "nested context");
        compare(Icons.parseIconPath("/usr/share/icons/hicolor/symbolic/apps/x.svg"), null, "symbolic folder");
        compare(Icons.parseIconPath("/usr/share/icons/hicolor/symbolic/apps/x-symbolic.svg"), null, "symbolic icons are not app icons");
        compare(Icons.parseIconPath("/usr/share/icons/Adwaita/scalable/apps/x-symbolic.svg"), null);
        compare(Icons.parseIconPath(""), null);
        compare(Icons.parseIconPath("/random/file.png"), null);
    }

    function index(paths) {
        return Icons.indexIcons(paths.join("\n") + "\n");
    }

    function test_best_svgFirst() {
        const idx = index(["/usr/share/icons/hicolor/256x256/apps/f.png", "/usr/share/icons/hicolor/scalable/apps/f.svg"]);
        compare(Icons.bestIcon(idx.f, 72, ["Adwaita", "hicolor"]), "/usr/share/icons/hicolor/scalable/apps/f.svg");
    }

    function test_best_smallestRasterAtLeastTarget() {
        // Qt's loader would take 64 (nearest) and scale it up.
        const idx = index(["/i/hicolor/64x64/apps/c.png", "/i/hicolor/128x128/apps/c.png", "/i/hicolor/256x256/apps/c.png"].map(p => p.replace("/i/", "/usr/share/icons/")));
        compare(Icons.bestIcon(idx.c, 72, ["hicolor"]), "/usr/share/icons/hicolor/128x128/apps/c.png");
        compare(Icons.bestIcon(idx.c, 64, ["hicolor"]), "/usr/share/icons/hicolor/64x64/apps/c.png", "an exact size");
    }

    function test_best_largestWhenAllSmaller() {
        const idx = index(["/usr/share/icons/hicolor/32x32/apps/s.png", "/usr/share/icons/hicolor/48x48/apps/s.png"]);
        compare(Icons.bestIcon(idx.s, 72, ["hicolor"]), "/usr/share/icons/hicolor/48x48/apps/s.png");
    }

    function test_best_themeOrder() {
        const idx = index(["/usr/share/icons/hicolor/scalable/apps/t.svg", "/usr/share/icons/Adwaita/48x48/apps/t.png", "/usr/share/pixmaps/t.svg"]);
        compare(Icons.bestIcon(idx.t, 72, ["Adwaita", "hicolor"]), "/usr/share/icons/Adwaita/48x48/apps/t.png", "the user's theme wins over a better hicolor file");
        compare(Icons.bestIcon(idx.t, 72, ["hicolor"]), "/usr/share/icons/hicolor/scalable/apps/t.svg");
    }

    function test_best_pixmapsLast() {
        const idx = index(["/usr/share/pixmaps/p.png", "/usr/share/pixmaps/q.png", "/usr/share/icons/hicolor/16x16/apps/q.png"]);
        compare(Icons.bestIcon(idx.p, 72, ["hicolor"]), "/usr/share/pixmaps/p.png");
        compare(Icons.bestIcon(idx.q, 72, ["hicolor"]), "/usr/share/icons/hicolor/16x16/apps/q.png", "a theme's file before pixmaps");
        compare(Icons.bestIcon(undefined, 72, ["hicolor"]), "");
    }

    function test_best_userDirFirstWithinTheme() {
        const idx = index(["/home/u/.local/share/icons/hicolor/scalable/apps/u.svg", "/usr/share/icons/hicolor/scalable/apps/u.svg"]);
        compare(Icons.bestIcon(idx.u, 72, ["hicolor"]), "/home/u/.local/share/icons/hicolor/scalable/apps/u.svg", "scan order: the user's data dir first");
    }

    function test_bestFiles() {
        const idx = index(["/usr/share/icons/hicolor/scalable/apps/a.svg", "/usr/share/icons/hicolor/48x48/apps/b.png"]);
        compare(Icons.bestFiles(idx, 72, ["hicolor"]), { a: "/usr/share/icons/hicolor/scalable/apps/a.svg", b: "/usr/share/icons/hicolor/48x48/apps/b.png" });
    }

    function test_fileUrl() {
        compare(Icons.fileUrl("/usr/share/icons/hicolor/scalable/apps/a.svg"), "file:///usr/share/icons/hicolor/scalable/apps/a.svg");
        compare(Icons.fileUrl("/opt/My App/#1.png"), "file:///opt/My%20App/%231.png");
    }

    function test_themeDirs() {
        compare(Icons.themeDirs("/home/u/.local/share", "/usr/local/share:/usr/share", ["Adwaita", "hicolor"]), ["/home/u/.local/share/icons/Adwaita", "/home/u/.local/share/icons/hicolor", "/usr/local/share/icons/Adwaita", "/usr/local/share/icons/hicolor", "/usr/share/icons/Adwaita", "/usr/share/icons/hicolor"]);
        compare(Icons.themeDirs("/h", "", ["hicolor"]), ["/h/icons/hicolor", "/usr/local/share/icons/hicolor", "/usr/share/icons/hicolor"], "spec default for an empty XDG_DATA_DIRS");
    }
}
