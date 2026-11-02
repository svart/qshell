# Spec: qshell

Status: **approved 2026-11-02**. Implementation in progress (see tasks/todo.md).

## Objective

Replace waybar (and later mako) on the user's laptop with a personal
desktop shell written in [Quickshell](https://quickshell.org) (QML).

- **v1 (parity):** a top bar that behaves like the current waybar config in
  `~/work/dots/.config/waybar/` and looks close to it. This is a starting
  point, not the goal.
- **v2 (notifications):** a notification daemon, popups, and a notification
  center with history, replacing mako.
- **Later:** a different look and new features. The architecture must make a
  full restyle cheap: change the theme and module visuals without touching
  data code.

Principle: implement with Quickshell's native modules where this gives a
real gain (fewer processes and scripts, event-driven updates, one codebase,
one theme). Keep an external tool where Quickshell has no native API or
where the native path needs a system change.

Out of scope for v1: workspaces widget, OSD, launcher, lock screen,
wallpaper, multi-monitor customization beyond "one bar per screen".

### Target machine

- ThinkPad X1 Carbon (21CB), eDP-1 2240x1400, scale 1
- Arch Linux, niri 26.04, quickshell 0.3.2, Qt 6.12
- Wi-Fi: iwd (NetworkManager is not running), wlan0
- Power: TLP, `/sys/firmware/acpi/platform_profile` (no power-profiles-daemon)
- Audio: PipeWire

## Tech Stack

- Quickshell 0.3.2 (Arch `quickshell`), QML + JavaScript (V4 engine)
- Qt 6.12 tooling: `qmllint`, `qmlformat`, `qmltestrunner`
  (`/usr/lib/qt6/bin/qmltestrunner`)
- External tools kept at runtime: `df`, `iw`, `ip`, `brightnessctl`, `udevadm`, and the
  apps opened on click (`pavucontrol`, `iwgtk`, `gnome-calendar`)
- No build step. Quickshell loads QML at runtime and hot-reloads on save.

## Commands

```sh
qs -p .                        # run from the repo with hot reload (dev)
qs -c qshell                   # run the installed config
make run                       # same as qs -p .
make test                      # qmltestrunner -input tests (offscreen)
make lint                      # scripts/lint.sh: qmllint with generated qmldirs
make fmt                       # qmlformat -i over all .qml files
make check                     # test + lint
make install                   # link repo to ~/.config/quickshell/qshell, install
                               # contrib/systemd/qshell.service to ~/.local/share/systemd/user
qs -c qshell ipc call <target> <fn>   # poke a running shell (IpcHandler)
journalctl --user -u qshell -f        # logs when run as a service
```

Tooling notes (found in Task 1):

- `/usr/bin/qmllint` and `/usr/bin/qmlformat` belong to Qt 5
  (`qt5-declarative`) and silently pass everything. The Makefile uses the
  Qt 6 tools in `/usr/lib/qt6/bin`.
- Qt 6 `qmllint` exits 0 on warnings unless given `--max-warnings 0`.
- Quickshell's `qs` / `qs.<dir>` modules exist only as generated qmldir
  files in its runtime VFS, so `scripts/lint.sh` lints a temporary copy with
  the same generated qmldir files. Files must be passed by absolute path, or
  qmllint ignores their own qmldir.
- `.qmlls.ini` (git-ignored) is created by Quickshell on run and gives
  `qmlls` the import paths for editor support.

## Project Structure

```text
shell.qml            # ShellRoot: one Bar per screen; notifications, OSD, polkit, wallpaper (Features.qml)
Bar.qml              # PanelWindow for one screen; places modules
Theme.qml            # singleton: every color, font, size, spacing, duration
Appearance.qml       # singleton: light/dark mode (system color scheme or IPC)
Features.qml         # singleton: optional features, switched off by QSHELL_* env vars
services/            # singletons: data and actions only, no visuals
  Niri.qml           #   niri IPC event stream over $NIRI_SOCKET
  Cpu.qml Memory.qml Temperature.qml Disk.qml Backlight.qml Battery.qml
  Network.qml Wifi.qml Bluetooth.qml Audio.qml Media.qml PowerProfile.qml
  Session.qml Time.qml Xkb.qml Notifications.qml Polkit.qml Osd.qml Wallpaper.qml
modules/             # visuals only, read services
  Workspaces.qml WindowMenu.qml ClockButton.qml CalendarPanel.qml Tray.qml
  LayoutPill.qml SystemValues.qml SystemPanel.qml StatusButton.qml
  ControlCenter.qml BellButton.qml NotificationPopups.qml
  NotificationCenter.qml Osd.qml PolkitDialog.qml Wallpaper.qml
components/          # shared visuals: UiText, Icon, BarButton, Dropdown, Menu, Menus,
                     # Tooltip, Tile, Slider, Switch, Segmented, Graph, ...
lib/                 # pure JS (.pragma library): parsers and formatters
tests/               # qmltestrunner tests for lib/ (tst_*.qml)
scripts/lint.sh      # qmllint wrapper (see tooling notes)
spikes/              # throwaway experiments that answered a question; not loaded by the shell
contrib/systemd/qshell.service
Makefile
docs/                # SPEC.md, architecture notes
tasks/               # plan.md, todo.md
```

The split matters: `services/` hold state, `modules/` + `Theme.qml` hold
the look. A later restyle rewrites `modules/` and `Theme.qml` only.

## Code Style

```qml
// services/Memory.qml
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/meminfo.js" as Meminfo

Singleton {
    id: root

    readonly property real usedGiB: stats.usedGiB
    readonly property real totalGiB: stats.totalGiB
    readonly property int percent: stats.percent

    property var stats: Meminfo.parse("")

    // reload() is asynchronous: read the new text in onLoaded, never right after reload().
    FileView {
        id: meminfo
        path: "/proc/meminfo"
        onLoaded: root.stats = Meminfo.parse(text())
    }

    Timer {
        interval: 30000; running: true; repeat: true
        onTriggered: meminfo.reload()
    }
}
```

- Services expose `readonly` properties and plain functions; no visuals.
  Modules import them namespaced (`import qs.services as Services`,
  `Services.Audio.volume`), since a module and its service may share a name.
- Parsing and formatting live in `lib/*.js` so they are unit-testable
  without a running compositor.
- No literal colors, fonts, or sizes outside `Theme.qml`.
- 4-space indent, `qmlformat` output is the reference.
- Conventional commits (`feat(clock): ...`), like the sibling projects.

## Testing Strategy

- **Unit:** `lib/*.js` via `qmltestrunner` (`tests/tst_*.qml`, `QtTest`
  `TestCase`). Covers parsers (`/proc/stat`, `/proc/meminfo`, `df`, `iw`
  output, niri events), formatters (battery time, bits/s, percent icons),
  calendar math (week numbers, month grid), time-zone offsets.
- **Static:** `make lint` clean. Only `uncreatable-type` is disabled (false
  positive on `PanelWindow`), in `scripts/lint.sh` with a comment.
- **Runtime:** each module is checked side by side with the running waybar
  on the real laptop: same values, same click and scroll behavior.
- Visual details are checked by eye. No screenshot tests.

## Boundaries

- **Always:** keep `services/` free of visuals; put parsing in `lib/` with a
  test; run `make test` and `make lint` before a commit; verify each module
  against waybar before marking it done.
- **Ask first:** any change in `~/work/dots` (niri config, fish, systemd
  wants links); system changes (NetworkManager, packages); adding a dependency.
- **Never:** route niri keybind actions (volume, brightness, lock) through
  the shell, because they must keep working when the shell crashes; commit
  secrets or notification contents; delete waybar/mako config before
  qshell has run as the daily driver for a while.

## Success Criteria

### v1: waybar parity

Replaced by the v3 bar on 2026-11-02 (Task 24); kept as the record of
what v1 matched.

Bar: top edge, every output, height 36, layer top, exclusive zone;
background `rgba(43,48,59,0.6)`, white text, JetBrainsMono NF 18px;
modules padded 5px and spaced 5px; `|` separators between right modules.

| Module | Shows | Interaction / state |
|---|---|---|
| Taskbar (left) | one 28px app icon per open window, spacing 3 | tooltip = title; left click focuses; middle click closes |
| Tray | item icons, spacing 10 | left click activate; right click menu |
| Language | layout short name (`en`, `ru`), min width 35px | updates on switch |
| Audio | volume icon (3 levels) + `%`; headphone icons on headphone port; ` ` prefix for Bluetooth; `󰖁` when muted | click opens `pavucontrol`; scroll changes volume |
| Backlight | 10-step icon + `%` | scroll changes brightness |
| Network | ` ssid` / ` eth` / `` | tooltip: ssid, signal %, up/down bits/s; click opens `iwgtk`; refresh 20s |
| Power profile | icon per `platform_profile` | performance `#ff5555`, low-power `#50fa7b`; tooltip `Power profile: X`; refresh 1s and on IPC call |
| Temperature | ` N°C` (thermal_zone0, acpitz) | red at ≥75°C |
| CPU | ` N%` | refresh 10s |
| Memory | ` N%` | tooltip `used/total GiB used` (1 decimal); refresh 30s |
| Disk (`/home`) | ` N%` | tooltip `used/total used`; yellow ≥80%, red ≥90%; refresh 60s |
| Battery (BAT0) | level icon (5 steps) + `N% - XhYm`; charging and full variants | not charging: blink white at ≤20%, blink red at ≤10% (0.5s, alternate) |
| Clock | `Mon 2026-11-02 04:31 CET` | tooltip: month calendar with week numbers on the left (today pink bold underlined, weekdays yellow, weeks dark gray) and a time list for local, Moscow, Shanghai; click opens `gnome-calendar` |

Waybar defaults that the config does not set (scroll steps, CPU and
temperature intervals, tray middle click) are checked on the running
waybar and copied, not guessed.

Done when: all rows match, the bar runs as a systemd user service for
3 days as the daily driver, and `power.fish` refreshes the profile through
IPC instead of `pkill -SIGRTMIN+8 waybar`.

Accepted differences from waybar (parity pass, Task 10, 2026-11-02):

| Area | qshell | waybar | Why |
|---|---|---|---|
| Taskbar order | niri's announce order when qshell starts after windows exist | same after a restart | foreign-toplevel has no ids; fix via niri window ids if it matters |
| Tray order | Quickshell's watcher order; may change when items re-register | registration order | does not matter to the user (2026-11-02); not tracked |
| Tray menus | QML menus as frosted cards in the v3 palette | GTK menus | Qt menus ignore the theme font; QML menus follow `Theme` |
| Battery time | UPower's smoothed estimate (±1 min) | energy / power now | UPower gives instant plug/unplug updates |
| Backlight minimum | scroll stops at 1 (`brightnessctl -n`) | can reach 0 (panel off) | safety |
| Network tooltip rates | real b/s | 1000x too small | waybar bug |
| Network routes | IPv4 default route only | IPv4 and IPv6 | `/proc/net/route` is IPv4 |
| Unknown keyboard layout | full layout name | empty label | more useful; both current layouts are known |
| Power profile | read every 1 s, instant via IPC | instant via `power.fish` signal, else 10 s | sysfs has no change event |
| Taskbar hover | light highlight | GTK button hover | close look |

### v2: notifications

- qshell owns `org.freedesktop.Notifications`; mako is off.
- Popups at top right; normal ones time out, critical ones stay.
- macOS-style banners on a blurred background (non-xray niri blur, so the
  windows below show through; README "niri config"), in a light and a dark
  palette; dark by default, "auto" follows the system color scheme
  (`org.gnome.desktop.interface color-scheme`); IPC switches it.
- A timed-out notification moves to the center; it is never lost silently.
- Swipe a card sideways (two-finger touchpad scroll, tilt wheel or mouse
  drag): a popup hides to the center, a card in the center is dismissed.
- Action buttons, click runs the default action, inline reply where the
  app supports it (Telegram).
- Notification center: open from the bar and `Mod+N`; grouped by app;
  dismiss one, dismiss a group, clear all; Do Not Disturb toggle.
- Bar shows an unread count and DND state.
- History survives a shell restart and logout
  (`$XDG_STATE_HOME/qshell/notifications.json`, folder mode 700, newest
  200 entries, with Do Not Disturb); restored entries are read-only because
  the sending app may be gone. Quickshell's in-memory images are not saved.

### v3: bar redesign (approved 2026-11-02, live since Task 24)

Design: canvas https://claude.ai/artifact/V8TaQLRvX8tFeTEYJREDbT (private;
the mockup's accent is teal, the approved accent is the darker blue below).
Not waybar parity any more: a modern, easy bar with dropdowns.

- **Shape**: one full-width frosted bar, 36 px (as the old bar), flush with
  the top and the sides, hairline at the bottom; text 18 px, icons 20 px,
  app icons 24 px; blur of the windows below (niri layer-rule, non-xray).
- **Palette** (whole shell: bar, dropdowns, notifications, OSD, dialogs):
  accent `#2b78e4` dark / `#0062cc` light (white text on it); glass alpha
  bar 0.55 dark / 0.66 light, panels 0.62 / 0.70; light tiles 0.55.
  Adwaita Sans (UI), tabular figures; one stroke icon set drawn in QML.
- **Left: workspaces** as groups of their windows' app icons, in niri column
  order, floating last. No numbers; only workspaces with windows. Active
  group tinted with an accent outline; focused window has a dot. Click an
  icon focuses it; right click opens the window menu (maximize column,
  fullscreen, float, center, tabbed, move to workspace above/below, close,
  with the user's niri shortcuts); scroll switches workspaces.
- **Center: date and time**; click opens the calendar: month grid, ISO
  weeks, Monday first, previous/next/Today, local/Moscow/Shanghai times.
  Click or drag over days marks a range for planning (display only).
- **Right**: tray icons; keyboard layout pill (click = next layout); CPU,
  memory, temperature, disk values (disk = the fuller of `/` and `/home`;
  temperature red ≥ 75 °C, disk yellow ≥ 80 % and red ≥ 90 %), click opens
  system activity (history graphs for CPU, memory, temperature; per-thread
  CPU bars; `/` and `/home` usage; open a process monitor); one status
  button (Wi-Fi, Bluetooth, volume, battery %) opening the control center
  (tiles Wi-Fi via `iwctl` with iwgtk for new networks, Bluetooth, Do Not
  Disturb, light/dark; power mode Saver/Balanced/Performance through a
  polkit rule (no password); brightness and volume sliders, output device
  picker, microphone switch; now playing (MPRIS) when a player is active;
  battery line with a one-shot full charge to 100 % (TLP restores the
  limit on unplug) through the same rule; Lock, Sleep, Restart and Shut
  down, the last two
  confirmed); notification bell with the unread count.
- Dropdowns: grabbing popups through `Menus` (one at a time; click
  outside or Escape closes). Tray menus and tooltips are frosted cards in
  the same palette.

## Native vs external decisions

| Function | Today | qshell | Gain |
|---|---|---|---|
| Taskbar | waybar `wlr/taskbar` | `ToplevelManager` + `DesktopEntries` | native |
| Tray | waybar | `SystemTray`; menus drawn in QML (`QsMenuOpener` + grabbing `PopupWindow`) | native; menus follow Theme (Qt platform menus ignore it) |
| Audio | waybar pulseaudio | `Pipewire` (read and set volume) | native; enables an OSD later |
| Battery | waybar, 60s poll | `UPower` | event-driven, no poll |
| Language | waybar `niri/language` | `Socket` on `$NIRI_SOCKET` event stream | no process; the same stream gives workspaces later |
| Power profile | `powerprofile.sh` + `SIGRTMIN+8` | `FileView` on sysfs + `IpcHandler` | script and signal hack removed |
| CPU, memory, temperature | waybar | `FileView` on `/proc`, `/sys` | native |
| Backlight | waybar | read: `FileView` on sysfs, re-read on udev change events (`udevadm monitor`, long-lived); write: `brightnessctl` | sysfs has no inotify; QML has no udev or logind API |
| Disk | waybar | `df` via `Process`, 60s | no native statvfs; stays external |
| Network | waybar (nl80211) | route, signal, counters: `FileView` on `/proc/net/*`; SSID: `iw dev <if> link`; changes: `ip monitor route link` (long-lived) | `Quickshell.Networking` is NetworkManager-only (iwd here, see Decisions) |
| Clock and time zones | waybar | `SystemClock`; fixed UTC offsets (MSK +3, CST +8, no DST in either) | QML's JS engine has no `Intl` and ignores `timeZone` (verified 2026-11-02) |
| Notifications (v2) | mako | `NotificationServer` + own popups and center | the original goal |

Later candidates (not in v1/v2), with honest gain:

- **Polkit agent** (`Services.Polkit`): done (Task 16). No agent ran
  before, so GUI apps could not ask for a password. Dialog in the
  notification palette; password only in the field.
- **Volume/brightness OSD:** done (Task 17), with microphone mute. niri's
  key binds run `pactl`/`brightnessctl` (keys work without the shell), then
  `qs ipc call osd volume|brightness|mic`: the OSD shows for keys only, not
  for control-center or app changes. Top right, notification popups move
  down while it shows.
- **Bluetooth popup** (`Quickshell.Bluetooth`): done (Task 18). Replaces
  blueman's tray icon; blueman keeps running as the BlueZ pairing agent,
  since Quickshell has none.
- **Wi-Fi picker** replacing iwgtk: only with NetworkManager.
- **Wallpaper** replacing `swaybg.service`: done (Task 19), with a blurred
  copy in niri's overview backdrop and `ipc call wallpaper set <path>`.
  Costs about 225 MB of RAM (35 MB private + 189 MB GPU buffers, most of
  it the backdrop's blur) versus swaybg's 10 MB; see tasks/todo.md Task 19.
- **Lock screen** (`Pam` + session lock) replacing swaylock: possible, but
  a shell crash while locked leaves no unlock UI. Low priority; keep
  swaylock as fallback.
- **Launcher** replacing wofi: large; only if wanted.

## Decisions (2026-11-02)

1. **Name:** `qshell`.
2. **Network backend:** stay on iwd. The Network module uses `iw` for SSID
   and signal; no Wi-Fi picker in the shell. Revisit NetworkManager (with
   the iwd backend) only if a native Wi-Fi picker becomes a goal.
3. **Parity strictness:** same behavior, close look. Small differences from
   Qt vs GTK font rendering are accepted.
4. **Git remote:** none for now.

## Open Questions

None.
