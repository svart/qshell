// Every look constant lives here; modules must not hard-code colors, fonts or sizes.
pragma Singleton
import QtQuick
import Quickshell

Singleton {
    // Bar
    readonly property int barHeight: 36
    readonly property color barBackground: Qt.rgba(43 / 255, 48 / 255, 59 / 255, 0.6)

    // Text
    readonly property color foreground: "white"
    readonly property string fontFamily: "JetBrainsMono NF"
    readonly property int fontPixelSize: 18

    // Module spacing: waybar uses padding 0 5px + margin 0 5px per module.
    readonly property int modulePadding: 5
    readonly property int moduleMargin: 5

    // Audio: waybar "pulseaudio" formats, verbatim (Nerd Font glyphs).
    readonly property var audioFormats: ({
            format: "{icon} {volume}%",
            bluetooth: "\uf294 {icon} {volume}%",
            muted: "\u{f0581}",
            icons: {
                headphone: ["\uf025 \uf026", "\uf025 \uf027", "\uf025 \uf028"],
                default: ["\uf026", "\uf027", "\uf028"]
            }
        })

    // Backlight: waybar "backlight" format and 10 level icons.
    readonly property string backlightFormat: "{icon} {percent}%"
    readonly property var backlightIcons: ["\u{f1a4e}", "\u{f1a4f}", "\u{f1a50}", "\u{f1a51}", "\u{f1a52}", "\u{f1a53}", "\u{f1a54}", "\u{f1a55}", "\u{f1a56}", "\u{f06e8}"]

    // Battery: waybar "battery" formats, verbatim (keys as in the config).
    readonly property var batteryFormats: ({
            "format": "{icon}  {capacity}% - {time}",
            "format-charging": "{icon}  \uf0e7 {capacity}% - {time}",
            "format-full": "{icon}  \uf0e7 full",
            "format-time": "{H}h{M}m",
            "icons": ["\uf244", "\uf243", "\uf242", "\uf241", "\uf240"]
        })
    // style.css blink-white / blink-red keyframes, 0.5s linear, alternate.
    readonly property color batteryWarningBackground: "#ffffff"
    readonly property color batteryWarningText: "black"
    readonly property color batteryCriticalBackground: "#ff0000"
    readonly property color batteryCriticalText: "white"
    readonly property int batteryBlinkDuration: 500

    // Power profile: icons from powerprofile.sh, colors from style.css.
    readonly property var powerProfileIcons: ({
            "performance": "\u{f14de}",
            "balanced": "\u{f05d1}",
            "low-power": "\u{f032a}"
        })
    readonly property var powerProfileColors: ({
            "performance": "#ff5555",
            "low-power": "#50fa7b"
        })

    // CPU, memory, temperature: waybar formats (memory "{}" is the percentage).
    readonly property string cpuFormat: "\uf2db {usage}%"
    readonly property string memoryFormat: "\uf0c9 {percentage}%"
    readonly property string memoryTooltipFormat: "{used}/{total}GiB used"
    readonly property string temperatureFormat: "\uf2c9 {temperatureC}\u00b0C"
    // style.css #temperature.critical { color: red }
    readonly property color temperatureCriticalColor: "red"

    // Disk: waybar formats; style.css #disk.warning yellow, .critical red.
    readonly property string diskFormat: "\uf0a0 {percentage_used}%"
    readonly property string diskTooltipFormat: "{used}/{total} used"
    readonly property var diskStateColors: ({
            "warning": "yellow",
            "critical": "red"
        })

    // Network: waybar formats per state (wifi, ethernet, disconnected).
    readonly property var networkFormats: ({
            "wifi": "\uf1eb {essid}",
            "ethernet": "\uf0c1 eth",
            "disconnected": "\uf072"
        })
    readonly property var networkTooltipFormats: ({
            "wifi": "\uf1eb {essid} ({signalStrength}%) \ueaa1 {bandwidthUpBits} \uea9a {bandwidthDownBits}",
            "ethernet": "\uf0c1 {ifname} \ueaa1 {bandwidthUpBits} \uea9a {bandwidthDownBits}",
            "disconnected": "Disconnected"
        })

    // Language module: waybar style.css #language { min-width: 35px }
    readonly property int languageMinWidth: 35

    // Taskbar (waybar wlr/taskbar: "icon-size": 28, "spacing": 3; GTK button
    // padding ~9px each side; hover is a light GTK-like button highlight)
    readonly property int taskbarIconSize: 28
    readonly property int taskbarSpacing: 3
    readonly property int taskbarButtonPadding: 9
    readonly property color taskbarHover: Qt.rgba(1, 1, 1, 0.15)

    // Tray (waybar: icon-size default 16, "spacing": 10)
    readonly property int trayIconSize: 16
    readonly property int traySpacing: 10

    // Menus (tray): GTK3 Adwaita light menu, in the bar font as in waybar
    // (its `*` CSS rule also styles menus), square corners, no border.
    readonly property color menuBackground: "#ffffff"
    readonly property color menuForeground: "#2e3436"
    readonly property color menuDisabled: "#929595"
    readonly property color menuHighlight: "#3584e4"
    readonly property color menuHighlightText: "#ffffff"
    readonly property color menuSeparator: Qt.rgba(0, 0, 0, 0.1)
    readonly property int menuPaddingY: 4
    readonly property int menuItemPaddingX: 6
    readonly property int menuItemPaddingY: 4
    readonly property int menuSeparatorMargin: 3
    readonly property int menuIconSize: 16
    readonly property int menuSpacing: 8

    // Tooltips: GTK3 Adwaita's dark translucent box, square because waybar's
    // style.css sets `* { border-radius: 0 }`. GTK shows tooltips after 500 ms.
    readonly property color tooltipBackground: Qt.rgba(0, 0, 0, 0.8)
    readonly property int tooltipPaddingX: 10
    readonly property int tooltipPaddingY: 6
    readonly property int tooltipDelay: 500

    // Notifications: macOS-style banners on a blurred background (niri
    // supports ext-background-effect), light or dark per Appearance.
    readonly property bool dark: Appearance.dark
    readonly property string uiFontFamily: "Adwaita Sans"

    // Palette (v3 redesign): one look for the bar, dropdowns, notifications,
    // OSD and dialogs. Accent: a darker blue than Apple's, white text on it.
    readonly property color accent: dark ? "#2b78e4" : "#0062cc"
    readonly property color accentText: "#ffffff"
    readonly property color accentSoft: dark ? Qt.rgba(43 / 255, 120 / 255, 228 / 255, 0.24) : Qt.rgba(0, 98 / 255, 204 / 255, 0.14)
    readonly property color accentOutline: dark ? Qt.rgba(43 / 255, 120 / 255, 228 / 255, 0.65) : Qt.rgba(0, 98 / 255, 204 / 255, 0.45)
    // Translucent glass: the compositor blurs what is behind.
    readonly property color glassBar: dark ? Qt.rgba(30 / 255, 30 / 255, 34 / 255, 0.55) : Qt.rgba(248 / 255, 248 / 255, 250 / 255, 0.66)
    readonly property color glassPanel: dark ? Qt.rgba(30 / 255, 30 / 255, 34 / 255, 0.62) : Qt.rgba(248 / 255, 248 / 255, 250 / 255, 0.70)
    readonly property color glassBorder: dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.08)
    readonly property color tile: dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(1, 1, 1, 0.55)
    readonly property color text: dark ? "#ffffff" : "#1d1d1f"
    readonly property color textSecondary: dark ? Qt.rgba(1, 1, 1, 0.62) : Qt.rgba(0, 0, 0, 0.55)
    readonly property color textFaint: dark ? Qt.rgba(1, 1, 1, 0.36) : Qt.rgba(0, 0, 0, 0.36)
    readonly property color divider: dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.14)
    readonly property color hover: dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.06)
    readonly property color pressed: dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.10)
    readonly property color groupFill: dark ? Qt.rgba(1, 1, 1, 0.06) : Qt.rgba(0, 0, 0, 0.04)
    readonly property color groupBorder: dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.12)
    readonly property color warning: dark ? "#ffd60a" : "#a15c00"
    readonly property color critical: dark ? "#ff453a" : "#d70015"

    // New bar (v3): full width, flush with the top edge, frosted. Text as
    // large as the old bar's (18 px).
    readonly property int bar2Height: 36
    readonly property int bar2ButtonHeight: 30
    readonly property int bar2ButtonRadius: 8
    readonly property int bar2FontSize: 18
    readonly property int bar2SmallFontSize: 14
    readonly property int bar2IconSize: 20
    readonly property int bar2ValueIconSize: 19
    readonly property int bar2AppIconSize: 24

    // Dropdowns from the bar: frosted cards under their button.
    readonly property int panelRadius: 16
    readonly property int panelPadding: 16
    readonly property int panelGap: 6
    readonly property int panelTitleSize: 18
    readonly property int panelTextSize: 15
    readonly property int panelSmallSize: 13
    readonly property int calendarWidth: 380
    readonly property int controlCenterWidth: 420
    readonly property int systemPanelWidth: 400
    readonly property int windowMenuWidth: 340
    readonly property int notificationWidth: 360
    readonly property int notificationMargin: 10
    readonly property int notificationSpacing: 8
    readonly property int notificationPadding: 12
    readonly property int notificationRadius: 18
    readonly property int notificationIconSize: 40
    readonly property int notificationBadgeSize: 18
    readonly property int notificationSummarySize: 14
    readonly property int notificationBodySize: 13
    readonly property int notificationSmallSize: 12
    readonly property int notificationBodyLines: 4
    readonly property int notificationMaxPopups: 5
    readonly property int notificationAnimation: 220
    // Translucent: the compositor blurs what is behind (macOS "material").
    readonly property color notificationBackground: glassPanel
    readonly property color notificationBorder: glassBorder
    readonly property color notificationText: text
    readonly property color notificationSecondary: textSecondary
    readonly property color notificationButton: dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.06)
    readonly property color notificationButtonHover: dark ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(0, 0, 0, 0.12)
    readonly property color notificationField: dark ? Qt.rgba(0, 0, 0, 0.25) : Qt.rgba(1, 1, 1, 0.75)
    // Apple system red and blue.
    readonly property color notificationCritical: critical
    readonly property color notificationLink: accent
    // Notification center: one frosted sheet with lighter cards on it.
    readonly property int notificationCenterWidth: 380
    readonly property int notificationCenterTitleSize: 17
    readonly property color notificationCenterCard: tile
    // Bar button: bell, bell with a slash for Do Not Disturb (Nerd Font).
    readonly property string notificationBell: "\u{f009a}"
    readonly property string notificationBellOff: "\u{f009b}"
    readonly property color notificationBellIdle: Qt.rgba(1, 1, 1, 0.55)
    // Polkit dialog: a centered sheet in the notification palette over a
    // dimmed screen.
    readonly property int polkitWidth: 420
    readonly property int polkitIconSize: 48
    readonly property color polkitBackdrop: Qt.rgba(0, 0, 0, 0.35)
    // On-screen display: a frosted pill in the top right corner; the
    // notification popups move down below it while it shows.
    readonly property int osdWidth: 300
    readonly property int osdHeight: 52
    readonly property int osdIconSize: 22
    readonly property int osdDuration: 1500
    readonly property int osdFade: 150
    // Bluetooth: bar glyphs (Nerd Font: off, on, connected) and the popup.
    readonly property string bluetoothOff: "\u{f00b2}"
    readonly property string bluetoothOn: "\u{f00af}"
    readonly property string bluetoothConnected: "\u{f00b1}"
    readonly property color bluetoothIdle: Qt.rgba(1, 1, 1, 0.55)
    readonly property int bluetoothPopupWidth: 330
    readonly property int bluetoothPopupRadius: 14
    readonly property int bluetoothIconSize: 20
    // Wallpaper: default image (as swaybg had it); `qs ipc call wallpaper
    // set <path>` replaces it. The overview backdrop is a blurred, dimmed
    // copy (niri layer-rule place-within-backdrop on "qshell-backdrop").
    readonly property string wallpaper: "~/Pictures/walls/vladstudio_plants_4096x2160.jpg"
    readonly property real wallpaperBackdropBlur: 1.0
    readonly property real wallpaperBackdropDim: 0.25
    // Popup time when the app gives none; critical stays until dismissed.
    readonly property var notificationTimeouts: ({
            low: 5000,
            normal: 8000
        })

    // Pango <big> scales text by 1.2; waybar's clock tooltip wraps the calendar in it.
    readonly property real bigScale: 1.2

    // Calendar colors from waybar's clock "calendar.format".
    readonly property color calendarToday: "#ff6699"
    readonly property color calendarWeekdays: "#cccc66"
    readonly property color calendarWeeks: "#444444"
}
