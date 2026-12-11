# Code map

The [Rust monitor backend](../../native/monitors/UPSTREAM.md) owns profile
matching and niri output plans. The Settings page combines the
[layout editor](../../modules/MonitorLayoutEditor.qml), its
[arrangement canvas](../../modules/MonitorLayoutCanvas.qml), and the
[profile list](../../modules/MonitorsSettings.qml).

Where things are. Each file starts with a comment that says what it does;
this page helps you find the file. Layer rules:
[Architecture](../explanation/architecture.md).

## Directories

| Path | Holds | May import |
|---|---|---|
| `shell.qml` | entry point: a `Bar` per selected screen, temporary monitor identifiers, optional surfaces behind `Features` | modules |
| `Bar.qml` | the bar on one screen; places the modules | modules, components |
| `Theme.qml` | every color, font, size, duration | `Appearance`, `Config` (glass opacity) |
| `Appearance.qml` | light/dark: mirrors and writes the system `color-scheme`; IPC `appearance` | `lib/` |
| `Features.qml` | on/off switches from `QSHELL_*` variables | — |
| `Config.qml` | user settings from `config.json`: merged values, `set()` | `lib/` |
| `lock.qml` | second entry point: the lock screen (`qshell-lock.service`) | modules, services |
| `services/` | data singletons: state and actions, no visuals | `lib/`, other services; `Theme` only for timings and defaults (OSD duration, popup timeouts, default wallpaper) and for the colors `NiriTheme` hands to niri |
| `modules/` | visuals of the bar, dropdowns and surfaces | services, components, Theme |
| `components/` | shared visual building blocks | Theme, `lib/`; services only in `NotificationCard`, `BluetoothDevices` and `FocusedPanelWindow` (Niri) |
| `lib/` | pure JS (`.pragma library`): parsers, formatters, state reducers | nothing |
| `tests/` | `tst_<lib>.qml` per `lib/` file | `lib/` |
| `scripts/lint.sh` | qmllint wrapper | — |
| `contrib/` | systemd unit, polkit rule and power helper | — |
| `spikes/` | experiments that answered a question; not loaded | — |
| `docs/` | project documentation | — |

QML import names: the repo root is the module `qs`, each directory is
`qs.<dir>` (`qs.services`, `qs.modules`, `qs.components`). Services are
imported as `import qs.services as Services`.

## Services

| Service | Source | Updates | Actions | Logic in |
|---|---|---|---|---|
| `Audio` | PipeWire (native) | events | volume, mute, default sink (`pactl`), mic mute | `lib/audio.js` |
| `InternetIp` | [Qt plugin and Rust checker library](../../native/internet-ip) | once on enable, then on the configured interval | — | — |
| `Agents` | `ps -C claude,codex,opencode,kimi,kimi-code,node,node-MainThread` (dsh and qwen by their scripts), `/proc/<pid>/cwd` | every 5 s while enabled; on dropdown open | `kill(pids)`: SIGTERM | `lib/agents.js` |
| `Automation` | deskctl's `$XDG_RUNTIME_DIR/deskctl/stop` (exists) and `session.last` (Unix ms) via `FileView`; nested desktops from `Niri` (windows with app_id `niri`) | every second; niri events; nested window titles every 3 s while open | `closeDesktop(entry)`: close a matching nested host window | `lib/automation.js` |
| [`Backlight`](../../services/Backlight.qml) | backlight sysfs; ACPI lid state | `udevadm monitor` for brightness; lid read every 1 s and before a brightness write | set percent (`brightnessctl`) with the lid open | — |
| `Battery` | UPower, BAT0 sysfs, alert levels from `Config` | events | full charge, restore or set charging limits (power helper) | `lib/battery.js` |
| `Bluetooth` | BlueZ (native `Quickshell.Bluetooth`) | events | power, scan, connect, pair | `lib/bluetooth.js` |
| `Cpu` | `/proc/stat` | every 2 s, 2-min history | — | `lib/proc.js`, `lib/graph.js` |
| `Disk` | `df` for configured disk paths; thresholds from `Config` | on path changes and every 60 s | — | `lib/disk.js` |
| `DiskSpeed` | `/proc/diskstats`, whole physical disks | every 2 s, 2-min history | — | `lib/disk.js`, `lib/graph.js` |
| `Media` | MPRIS (native) | events | — (picks the player to show; keeps its track art while the player re-sends the same track without it) | `lib/media.js` |
| `Memory` | `/proc/meminfo` | every 2 s, 2-min history | — | `lib/proc.js`, `lib/graph.js` |
| `Network` | `/proc/net/*`, `iw dev <if> link` | `ip monitor` events | — | `lib/net.js` |
| `NetSpeed` | `/proc/net/dev` for `Network.iface` | every 2 s, 2-min history | — | `lib/net.js`, `lib/graph.js` |
| `Niri` | `$NIRI_SOCKET` event stream | events | `niri msg action …` | `lib/niri.js` |
| `WindowPlacement` | `Niri` windows and workspaces, Quickshell screens, `window-placement.json` | window events and config changes | move and resize tracked apps with niri IPC | `lib/windowplacement.js` |
| `Notifications` | `NotificationServer` (native) | events | dismiss, clear, DND, center; IPC `notifications` | `lib/notify.js`, `lib/history.js` |
| `Osd` | IPC calls | on call | IPC `osd` | `lib/osd.js` |
| `Polkit` | `PolkitAgent` (native) | events | — | — |
| `PowerProfile` | `/sys/firmware/acpi/platform_profile` | every 1 s; IPC `powerprofile` | set profile (power helper) | — |
| `Session` | — | — | lock (the lock command), suspend, reboot, poweroff (`systemctl`) | `lib/idle.js` |
| `KeepAwake` | battery power, external DRM connector status | power and DRM events | automatic on AC with an external monitor, manual override via IPC `keepawake` and the UI; while on, every bar holds an `IdleInhibitor` and `systemd-inhibit` blocks logind's lid switch | — |
| `Idle` | `Config`; `systemctl --user show` | on change; unit state at start, after a restart, when the settings window opens | writes `swayidle.conf`, restarts `qshell-idle.service`; created from `shell.qml` when `Features.idle` | `lib/idle.js` |
| `Auth` (lock screen) | PAM (`PamContext`, service `login`) | on Enter | check the password | — |
| `Faillock` (lock screen) | `/etc/security/faillock.conf`, `faillock --user` | at start, after a wrong password, each second during a lock-out | — | `lib/faillock.js` |
| `CapsLock` (lock screen) | `/sys/class/leds/*::capslock/brightness` | every 200 ms | — | — |
| `Temperature` | thermal zone `x86_pkg_temp`, found with `grep` at start; threshold from `Config` | every 2 s, 2-min history | — | `lib/proc.js`, `lib/graph.js` |
| `Time` | `SystemClock`; tzdata `zone.tab`, `iso3166.tab`; `date +%z` per zone; zones from `Config` | every minute (offsets of the added zones too); all offsets on `loadCatalogOffsets()` | — (bar zone and calendar zones) | `lib/tz.js` |
| `EarthClouds` | `wallpaper.clouds`, cache and Live Cloud Maps | hourly while enabled, five minutes after a failure | cached image URL and status | `scripts/earth-clouds.py` |
| `Solar` | wallpaper settings and `Time.now` | every minute for illumination, each civil day for sunrise and sunset | subsolar point and solar times | `lib/solar.js`, `scripts/earth-timezone.py` |
| `Wallpaper` | `Theme.wallpaper`, `wallpaper.json` | on IPC | IPC `wallpaper`; the folder to choose from, thumbnail sources | `lib/wallpaper.js` |
| `Settings` | — | — | settings window open, page; IPC `settings` | — |
| `BarDisplays` | `Quickshell.screens`, `Config` | on change | bar placement, monitor choices, five-second identification | `lib/displays.js` |
| `NiriTheme` | `Theme` (light/dark) and Window placement settings | on change | writes `niri.kdl` for niri's switcher and opening rules | `lib/niritheme.js`, `lib/windowplacement.js` |
| `LauncherCommands` (launcher provider) | Appearance, Notifications, KeepAwake, PowerProfile, Session, Settings, UPower | on their changes | run a command | `lib/commands.js` |
| `Wifi` | iwd over D-Bus (`busctl --json`) | only while the Wi-Fi page is open | power, scan, connect | `lib/iwd.js` |
| `Launcher` | its providers; `launcher.json` | on query, provider change | open, close, run a result (records the use); IPC `launcher` | `lib/launcher.js` |
| `LauncherApps` (launcher provider) | `DesktopEntries` (native) | on entry changes | start an app or action (`niri msg action spawn`) | `lib/apps.js` |
| `LauncherFiles` (launcher provider) | LocalSearch over D-Bus | on debounced Files query | open a file or folder (`xdg-open` via niri) | `scripts/launcher-files.py` |
| `CalendarEvents` | local cache of visible Evolution Data Server calendars, through a helper that reuses EDS connections | warms up on bar startup, then reads on open, when the visible dates change, and once a minute while open | — | [scripts/calendar-events.py](../../scripts/calendar-events.py) |
| `IconFiles` | `find` over the icon themes and `/usr/share/pixmaps` | at first use and on desktop-entry changes | icon sources for the bar, launcher, and Window placement | `lib/icons.js` |
| `Xkb` | `/usr/share/X11/xkb/rules/evdev.xml` | once | — | `lib/xkb.js` |

## Modules

| Module | Where | Uses |
|---|---|---|
| `Workspaces`, `WindowMenu` | bar left, right click menu | Niri, IconFiles (Workspaces) |
| `ClockButton`, `CalendarPanel` | bar center, dropdown | Time, CalendarEvents |
| `Tray` | bar right | SystemTray (native), `components/Menu.qml` |
| `LayoutPill` | bar right | Niri, Xkb |
| `AutomationIndicator`, `AutomationPanel` | bar right; dropdown with per-desktop close confirmation and shortcut hint | Automation |
| `InternetIpButton` | bar right, dropdown | InternetIp |
| `AgentsButton`, `AgentsPanel` | bar right, dropdown | Agents |
| `SystemValues`, `SystemPanel` | bar right, dropdown | Cpu, Memory, Temperature, Disk; panel also [Gpu](../../services/Gpu.qml), Network, NetSpeed, DiskSpeed |
| `StatusButton`, `ControlCenter` | bar right, dropdown | Network, Wifi, Bluetooth, Audio, Backlight, Battery, PowerProfile, Media, Session, Notifications |
| `BellButton` | bar right | Notifications |
| `NotificationPopups`, `NotificationCenter` | own layers | Notifications, Osd |
| `Osd` | own layer | Osd, Audio, Backlight |
| `PolkitDialog` | own layer | Polkit |
| `Wallpaper`, `EarthWallpaper` | background layer, overview backdrop | Wallpaper, Solar, EarthClouds |
| `LockView` | each screen of the lock screen (in `lock.qml`) | Auth, Faillock, CapsLock, Niri, Xkb, Wallpaper |
| `SettingsWindow` (singleton) | own window; open and page from `Services.Settings` | Settings, Config, Idle, Time, Wallpaper, IconFiles |
| `Launcher`, `LauncherCard` | own layer on the focused screen (the window); the card in it is a plain Item, so a preview can render it | Launcher, IconFiles |

## Components

| Group | Files |
|---|---|
| text and icons | `UiText`, `Icon`, `BatteryIcon`, `Tooltip`, `TooltipText` |
| bar | `BarButton` |
| popups | `Dropdown`, `DropdownTab` (the open button's tab, drawn on the bar), `Menu`, `Menus` (the one-open-popup tracker) |
| control center | `Tile`, `Slider`, `Switch`, `Segmented`, `PageHeader`, `BluetoothDevices` |
| other | `Graph`, `NotificationCard` |

## lib

Shared helpers not tied to one service: `format.js` (templates,
thresholds), `scroll.js` (wheel deltas to steps), `menu.js` (tray menu
layout), `dropdown.js` (dropdown placement and outlines), `calendar.js` (date keys, ISO weeks, visible month), `iconpaths.js` (stroke
icons), `appearance.js` (light/dark parsing, glass opacity), `icons.js` (app icon files
picked for quality).
