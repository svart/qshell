// Every look constant lives here; modules must not hard-code colors, fonts or sizes.
pragma Singleton
import QtQuick
import Quickshell
import "lib/appearance.js" as AppearanceLib

Singleton {
    readonly property real uiScale: Config.values.appearance.scale / 100
    readonly property int uiTextSize: px(18)

    // Tray.
    readonly property int trayIconSize: px(18)
    readonly property int traySpacing: px(10)
    readonly property int trayMargin: px(10)

    // Tray menus: frosted cards like the window menu.
    readonly property int menuMinWidth: px(200)
    readonly property int menuRadius: px(12)
    readonly property int menuPadding: px(6)
    readonly property int menuItemHeight: px(32)
    readonly property int menuItemRadius: px(7)
    readonly property int menuItemPaddingX: px(10)
    readonly property int menuSeparatorMargin: px(4)
    readonly property int menuIconSize: px(16)
    readonly property int menuSpacing: px(8)

    // Tooltips: small frosted cards; shown after 500 ms, as in GTK.
    readonly property int tooltipRadius: px(8)
    readonly property int tooltipPaddingX: px(10)
    readonly property int tooltipPaddingY: px(6)
    readonly property int tooltipDelay: 500

    // Light or dark per Appearance; one UI font for the whole shell.
    readonly property bool dark: Appearance.dark
    readonly property string uiFontFamily: "Adwaita Sans"

    // Palette (v3 redesign): one look for the bar, dropdowns, notifications,
    // OSD and dialogs. Accent: a darker blue than Apple's, white text on it.
    readonly property color accent: dark ? "#2b78e4" : "#0062cc"
    readonly property color accentText: "#ffffff"
    readonly property color accentSoft: dark ? Qt.rgba(43 / 255, 120 / 255, 228 / 255, 0.24) : Qt.rgba(0, 98 / 255, 204 / 255, 0.14)
    readonly property color accentOutline: dark ? Qt.rgba(43 / 255, 120 / 255, 228 / 255, 0.65) : Qt.rgba(0, 98 / 255, 204 / 255, 0.45)
    // Translucent glass: the compositor blurs what is behind. These alphas
    // are the default; the Appearance setting (config.json) moves them
    // toward clear or solid.
    readonly property int glassLevel: Config.values.appearance.opacity
    readonly property color glassBar: glass(dark ? Qt.rgba(30 / 255, 30 / 255, 34 / 255, 0.55) : Qt.rgba(248 / 255, 248 / 255, 250 / 255, 0.42), glassLevel)
    readonly property color glassPanel: glass(dark ? Qt.rgba(30 / 255, 30 / 255, 34 / 255, 0.62) : Qt.rgba(248 / 255, 248 / 255, 250 / 255, 0.48), glassLevel)
    readonly property color glassBorder: dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.08)
    readonly property color tile: dark ? Qt.rgba(1, 1, 1, 0.07) : Qt.rgba(1, 1, 1, 0.55)
    readonly property color text: dark ? "#ffffff" : "#1d1d1f"
    readonly property color textSecondary: dark ? Qt.rgba(1, 1, 1, 0.62) : Qt.rgba(0, 0, 0, 0.62)
    readonly property color textFaint: dark ? Qt.rgba(1, 1, 1, 0.36) : Qt.rgba(0, 0, 0, 0.36)
    readonly property color divider: dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.14)
    readonly property color hover: dark ? Qt.rgba(1, 1, 1, 0.10) : Qt.rgba(0, 0, 0, 0.06)
    readonly property color pressed: dark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(0, 0, 0, 0.10)
    readonly property color groupFill: dark ? Qt.rgba(1, 1, 1, 0.06) : Qt.rgba(0, 0, 0, 0.04)
    readonly property color groupBorder: dark ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(0, 0, 0, 0.12)
    readonly property color warning: dark ? "#ffd60a" : "#a15c00"
    readonly property color critical: dark ? "#ff453a" : "#d70015"
    // Second line of a two-series graph (network upload; the first is accent).
    readonly property color graphSecondary: dark ? "#30d158" : "#248a3d"
    readonly property var gpuGraphColors: [accent, graphSecondary, dark ? "#c799fb" : "#7938ae", dark ? "#43d7d0" : "#007d76", dark ? "#ffac63" : "#a64c00"]
    readonly property int graphLegendSwatch: px(7)
    // Thin solid lines at the ends of a fixed graph scale (0 and 100 %).
    readonly property color graphGuide: divider

    // Bar: full width, flush with the top edge, frosted; 18 px text.
    readonly property int barHeight: px(36)
    readonly property int barButtonHeight: px(30)
    readonly property int barButtonRadius: px(8)
    readonly property int barFontSize: uiTextSize
    readonly property int barSmallFontSize: px(14)
    readonly property int barIconSize: px(20)
    readonly property int barValueIconSize: px(19)
    readonly property int barAppIconSize: px(24)
    readonly property int barAppSpacing: px(11)
    // Least space between the clock and its neighbours when a narrow
    // screen moves it off center.
    readonly property int barClockGap: px(12)
    // Focused window: a short light line under its app icon (dark on the
    // light theme, where a white line would not show).
    readonly property color barFocusLine: dark ? Qt.rgba(1, 1, 1, 0.85) : Qt.rgba(0, 0, 0, 0.65)
    // Automation indicator (deskctl): red while the session is driven,
    // purple while only nested desktops run (Apple system red and purple),
    // the normal text color for "forbidden". The session counts as driven
    // this long after deskctl's last command on it.
    readonly property color automationSession: critical
    readonly property color automationNested: dark ? "#bf5af2" : "#8944ab"
    readonly property color automationForbidden: text
    readonly property int automationActiveMs: 60000
    readonly property int barFocusLineWidth: px(16)
    readonly property int barFocusLineHeight: px(2)
    // Low battery on battery power: the bar's battery icon and percent
    // blink on a white (20-11 %) or red (10 % and below) background.
    readonly property color batteryWarningBackground: "#ffffff"
    readonly property color batteryWarningText: "#1d1d1f"
    readonly property color batteryCriticalBackground: critical
    readonly property color batteryChargingColor: dark ? "#30d158" : "#21783a"
    readonly property color batteryBoltOnFill: dark ? "#1d1d1f" : "#ffffff"
    readonly property color batteryCriticalText: "#ffffff"
    readonly property int batteryBlinkInterval: 500

    // Dropdowns from the bar: a frosted sheet hanging from the bottom of
    // the bar; the open button becomes a tab of that sheet, joined to it by
    // concave fillets (lib/dropdown.js). The window menu floats as a card
    // panelGap below its icon.
    readonly property int panelRadius: px(16)
    readonly property int panelPadding: px(16)
    readonly property int panelGap: px(6)
    readonly property int panelTabFillet: px(8)
    // A hanging dropdown keeps this far from the screen edges (the bar's
    // own side margin).
    readonly property int panelEdgeMargin: px(4)
    // The tab is drawn on the bar, over glassBar: this fill adds up to
    // glassPanel there, so tab and panel read as one sheet.
    // A solid bar needs no extra fill (and would divide by zero).
    readonly property color panelTab: Qt.rgba(glassPanel.r, glassPanel.g, glassPanel.b, glassBar.a >= 1 ? 0 : (glassPanel.a - glassBar.a) / (1 - glassBar.a))
    readonly property int panelTitleBase: 18
    readonly property int panelTextBase: 15
    readonly property int panelSmallBase: 13
    readonly property int panelTitleSize: px(panelTitleBase)
    readonly property int panelTextSize: px(panelTextBase)
    readonly property int panelSmallSize: px(panelSmallBase)
    readonly property int calendarWidth: px(380)
    readonly property int calendarButtonSize: px(30)
    readonly property int calendarButtonPadding: px(10)
    readonly property int calendarButtonRadius: px(8)
    readonly property int calendarButtonIconSize: px(16)
    readonly property int calendarWeekHeight: px(36)
    readonly property int calendarDayMarkerSize: px(32)
    readonly property int calendarMarkedTodaySize: px(26)
    readonly property int calendarEventDashWidth: px(8)
    readonly property int calendarEventDashHeight: px(2)
    readonly property int calendarEventDashInset: px(6)
    readonly property int calendarAgendaSpacing: px(8)
    readonly property int calendarAgendaRowHeight: px(22)
    readonly property int calendarAgendaTimeWidth: px(67)
    readonly property int calendarAgendaVisibleRows: 4
    readonly property int controlCenterWidth: px(420)
    readonly property int pillControlHeight: px(24)
    readonly property int powerProfileButtonSize: px(36)
    readonly property int powerProfileButtonRadius: px(8)
    readonly property int powerProfileIconSize: px(18)
    readonly property color powerSaverColor: dark ? "#30d158" : "#21783a"
    readonly property color powerBalancedColor: dark ? "#73b3ff" : accent
    readonly property color powerPerformanceColor: warning
    readonly property int systemPanelWidth: px(400)
    readonly property int agentsPanelWidth: px(400)
    readonly property int internetIpPanelWidth: px(240)
    readonly property int internetIpRefreshGap: px(6)
    readonly property int internetIpRefreshSize: px(24)
    readonly property int agentsRowIconSize: px(16)
    // Kill button at the end of an agent row; its confirmation is a card
    // over the dimmed dropdown sheet.
    readonly property int agentsKillButtonSize: px(26)
    readonly property int agentsKillIconSize: px(14)
    readonly property color agentsConfirmScrim: dark ? Qt.rgba(0, 0, 0, 0.45) : Qt.rgba(0, 0, 0, 0.22)
    readonly property color agentsConfirmCard: dark ? Qt.rgba(44 / 255, 44 / 255, 50 / 255, 0.97) : Qt.rgba(250 / 255, 250 / 255, 252 / 255, 0.97)
    // An auto-scaled graph puts its highest value at this part of its height.
    readonly property real graphPeak: 0.95
    readonly property int graphHeight: px(48)
    // Value above a graph's dashed line (the highest value seen), in a
    // strip this high that the scale keeps free.
    readonly property int graphLabelSize: px(11)
    readonly property int graphLabelRoom: px(16)
    // A highest-value line over a curve this flat is not drawn
    // (lib/graph.js peakLine).
    readonly property int graphLineGap: px(5)
    readonly property int windowMenuWidth: px(340)
    readonly property int notificationWidth: px(360)
    readonly property int notificationMargin: px(10)
    readonly property real monitorIdentifierWidthFraction: 0.25
    readonly property int monitorIdentifierMeasurementSize: 100
    readonly property int notificationSpacing: px(8)
    readonly property int notificationPadding: px(12)
    readonly property int notificationRadius: px(18)
    readonly property int notificationIconSize: px(40)
    readonly property int notificationBadgeSize: px(18)
    readonly property int notificationSummarySize: px(14)
    readonly property int notificationBodySize: px(13)
    readonly property int notificationSmallSize: px(12)
    readonly property int notificationBodyLines: 4
    readonly property int notificationMaxPopups: 5
    readonly property int notificationAnimation: 220
    // Swipe: a card leaves once moved this share of its width; a touchpad
    // scroll counts as finished after this pause, ms.
    readonly property real notificationSwipeFraction: 0.35
    readonly property int notificationSwipeIdle: 150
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
    readonly property int notificationCenterWidth: px(380)
    readonly property int notificationCenterTitleSize: px(17)
    readonly property color notificationCenterCard: tile
    // Polkit dialog: a centered sheet in the notification palette over a
    // dimmed screen.
    readonly property int polkitWidth: px(420)
    readonly property int polkitIconSize: px(48)
    readonly property color polkitBackdrop: Qt.rgba(0, 0, 0, 0.35)
    // On-screen display: a frosted pill in the top right corner; the
    // notification popups move down below it while it shows.
    readonly property int osdWidth: px(300)
    readonly property int osdHeight: px(52)
    readonly property int osdIconSize: px(22)
    readonly property int osdDuration: 1500
    readonly property int osdFade: 150
    // Launcher: a frosted card in the upper third of the focused screen
    // (its top edge fixed, so the field never moves while the list grows);
    // search field, results, a footer with key hints. Selection in
    // accentSoft, matched letters bold. Every size is a base value times
    // launcherScale: change the scale to resize the whole card.
    readonly property real launcherScale: 1.5 * uiScale
    readonly property int launcherWidth: Math.round(680 * launcherScale)
    readonly property real launcherTop: 0.22
    readonly property int launcherRadius: Math.round(18 * launcherScale)
    readonly property int launcherPadding: Math.round(8 * launcherScale)
    // Left and right inset of the field and the footer.
    readonly property int launcherSideMargin: Math.round(18 * launcherScale)
    readonly property int launcherFieldHeight: Math.round(58 * launcherScale)
    readonly property int launcherFieldFontSize: Math.round(20 * launcherScale)
    readonly property int launcherFieldIconSize: Math.round(20 * launcherScale)
    readonly property int launcherFieldSpacing: Math.round(12 * launcherScale)
    readonly property int launcherRowHeight: Math.round(46 * launcherScale)
    readonly property int launcherRowRadius: Math.round(10 * launcherScale)
    readonly property int launcherRowIconSize: Math.round(30 * launcherScale)
    readonly property int launcherRowPadding: Math.round(10 * launcherScale)
    readonly property int launcherRowSpacing: Math.round(12 * launcherScale)
    readonly property int launcherTitleSize: Math.round(15 * launcherScale)
    readonly property int launcherSubtitleSize: Math.round(13 * launcherScale)
    readonly property int launcherKindSize: Math.round(12 * launcherScale)
    // The results area has one height in both views and for any number of
    // results, so the card never changes size (switching views, typing).
    readonly property int launcherResultsHeight: Math.round(414 * launcherScale)
    readonly property int launcherFooterHeight: Math.round(34 * launcherScale)
    readonly property int launcherHintSpacing: Math.round(16 * launcherScale)
    readonly property int launcherKeySize: Math.round(11 * launcherScale)
    readonly property int launcherKeyGap: Math.round(6 * launcherScale)
    readonly property int launcherKeyRadius: Math.round(4 * launcherScale)
    readonly property int launcherKeyPaddingX: Math.round(5 * launcherScale)
    readonly property int launcherKeyPaddingY: Math.round(2 * launcherScale)
    readonly property int launcherAppear: 120
    // Icons view: a grid of big icons with the name under each
    // (macOS Launchpad), launcherGridRows rows filling the results area,
    // more scroll.
    readonly property int launcherGridColumns: 6
    readonly property int launcherGridRows: 4
    readonly property int launcherGridCellHeight: Math.floor(launcherResultsHeight / launcherGridRows)
    readonly property int launcherGridIconSize: Math.round(48 * launcherScale)
    readonly property int launcherGridLabelSize: Math.round(13 * launcherScale)
    readonly property int launcherGridCellPadding: Math.round(8 * launcherScale)
    readonly property int launcherGridGap: Math.round(6 * launcherScale)
    // Tabs under the search field (Applications, Actions): pills like the
    // view switch, a match count while searching.
    readonly property int launcherTabHeight: Math.round(28 * launcherScale)
    readonly property int launcherTabPaddingX: Math.round(12 * launcherScale)
    readonly property int launcherTabSpacing: Math.round(4 * launcherScale)
    readonly property int launcherTabLabelSize: Math.round(13 * launcherScale)
    // List / Icons switch at the left of the footer, drawn like
    // components/Segmented.qml.
    readonly property int launcherSwitchHeight: Math.round(24 * launcherScale)
    readonly property int launcherSwitchButtonWidth: Math.round(30 * launcherScale)
    readonly property int launcherSwitchIconSize: Math.round(15 * launcherScale)
    readonly property int launcherSwitchRadius: Math.round(7 * launcherScale)
    readonly property int launcherSwitchInset: Math.round(2 * launcherScale)
    readonly property color launcherSwitchFill: hover
    readonly property color launcherSwitchCurrent: dark ? Qt.rgba(1, 1, 1, 0.22) : "#ffffff"
    readonly property color launcherBackground: glassPanel
    readonly property color launcherBorder: glassBorder
    readonly property color launcherSelection: accentSoft
    // A command's glyph (stroke icon) sits on this tile.
    readonly property color launcherGlyphTile: tile
    readonly property color launcherGlyphBorder: groupBorder
    readonly property color launcherKeyFill: groupFill
    readonly property color launcherKeyBorder: groupBorder
    // niri's recent-windows switcher (Alt+Tab, Mod+Tab), themed through a
    // generated include (services/NiriTheme.qml): the highlight behind the
    // chosen window's preview in the accent, corners like the launcher.
    readonly property color niriSwitcherHighlight: accentOutline
    readonly property color niriSwitcherUrgent: Qt.rgba(critical.r, critical.g, critical.b, 0.65)
    readonly property int niriSwitcherRadius: 27
    readonly property int niriSwitcherPadding: 18
    // Wallpaper: default image (as swaybg had it); `qs ipc call wallpaper
    // set <path>` replaces it. The overview backdrop is a blurred, dimmed
    // copy (niri layer-rule place-within-backdrop on "qshell-backdrop").
    readonly property string wallpaper: "~/Pictures/walls/vladstudio_plants_4096x2160.jpg"
    readonly property color earthBackground: "#080f19"
    readonly property color earthShade: "#020817"
    readonly property color earthLabel: "#ecf4ff"
    readonly property color earthLabelFill: "#dd0d1624"
    readonly property color earthPin: "#2582f2"
    readonly property color earthPinEdge: "#cce8ff"
    readonly property color earthPinCenter: "#f4faff"
    readonly property int earthLabelMargin: 16
    readonly property int earthPinWidth: 24
    readonly property int earthPinHeight: 34
    readonly property real earthCloudOpacity: 0.82
    readonly property real wallpaperBackdropBlur: 1.0
    readonly property real wallpaperBackdropDim: 0.25
    // Popup time when the app gives none; critical stays until dismissed.
    readonly property var notificationTimeouts: ({
            low: 5000,
            normal: 8000
        })

    // Settings window: a normal (opaque) window; niri floats it by title.
    readonly property string settingsTitle: "qshell settings"
    readonly property int settingsWidth: px(1140)
    readonly property int settingsHeight: px(900)
    readonly property int settingsScreenMargin: px(16)
    readonly property int settingsSidebarWidth: px(260)
    readonly property int settingsPadding: px(24)
    // Text in the settings window is the panels' text times this scale;
    // rows and buttons that hold text grow with it.
    readonly property real settingsFontScale: 1.3
    readonly property int settingsPageTitleSize: px(Math.round((panelTitleBase + 4) * settingsFontScale))
    readonly property int settingsTitleSize: px(Math.round(panelTitleBase * settingsFontScale))
    readonly property int settingsTextSize: px(Math.round(panelTextBase * settingsFontScale))
    readonly property int settingsSmallSize: px(Math.round(panelSmallBase * settingsFontScale))
    readonly property int settingsButtonTextSize: px(Math.round((panelSmallBase + 1) * settingsFontScale))
    readonly property int settingsIntervalWidth: px(84)
    readonly property int settingsRowHeight: px(Math.round(36 * settingsFontScale))
    // A dropdown choice (Lock and idle): the button's width; the list
    // under it is as wide.
    readonly property int settingsChoiceWidth: px(220)
    readonly property color settingsBackground: dark ? "#1e1e22" : "#f5f5f7"
    readonly property color settingsSidebar: dark ? "#26262b" : "#ebebef"
    readonly property color settingsPickerBorder: dark ? "#797984" : "#858590"
    readonly property int settingsMonitorBarInset: px(6)
    readonly property int settingsMonitorBarHeight: px(5)
    // Wallpaper page: thumbnails in columns, 16:9, the one in use with an
    // accent border this wide.
    readonly property int settingsThumbColumns: 3
    readonly property int settingsThumbGap: px(10)
    readonly property int settingsThumbRadius: px(10)
    readonly property int settingsThumbInset: px(3)
    readonly property real settingsDisabledOpacity: 0.45
    // Thumbnails are decoded this wide (about twice a cell, for dense
    // screens); JPEGs decode at a reduced size directly.
    readonly property int settingsThumbDecodeWidth: 360
    // Minute presets for idle times; a hand-set value is shown too.
    readonly property var settingsLockPresets: [0, 5, 10, 15, 30, 60]
    readonly property var settingsSuspendPresets: [0, 20, 30, 40, 60, 120]
    // The Add a time zone dialog over the settings window.
    readonly property int settingsDialogWidth: px(440)
    readonly property int settingsDialogHeight: px(520)
    readonly property color settingsScrim: Qt.rgba(0, 0, 0, 0.45)
    // Threshold presets (°C, %); a hand-set value is shown too.
    readonly property var settingsTemperatureWarningPresets: [60, 65, 70, 75, 80, 85]
    readonly property var settingsTemperaturePresets: [70, 75, 80, 85, 90, 95]
    readonly property var settingsDiskWarningPresets: [60, 70, 75, 80, 85]
    readonly property var settingsDiskCriticalPresets: [85, 90, 95, 98]
    readonly property var settingsBatteryWarningPresets: [15, 20, 25, 30, 40]
    readonly property var settingsBatteryCriticalPresets: [5, 10, 15, 20]

    // Lock screen (lock.qml): blurred, dimmed wallpaper; a password field
    // with "*" per character, Caps Lock and layout at its right.
    readonly property real lockBlur: 1.0
    readonly property real lockDim: 0.35
    readonly property int lockFieldWidth: px(380)
    readonly property int lockFieldHeight: px(52)
    readonly property int lockFontSize: px(22)
    readonly property color lockField: dark ? Qt.rgba(30 / 255, 30 / 255, 34 / 255, 0.72) : Qt.rgba(248 / 255, 248 / 255, 250 / 255, 0.82)

    // Convert a design size to integral logical pixels.
    function px(size: real): int {
        return Math.round(size * uiScale);
    }

    function glass(c: color, level: int): color {
        return Qt.rgba(c.r, c.g, c.b, AppearanceLib.glassAlpha(c.a, level));
    }
}
