# Spec: qshell

What qshell must do and the rules it follows. The exact behavior of
every element is in [reference/ui.md](reference/ui.md); this page states
the requirements and constraints behind it.

## Objective

A personal desktop shell for niri, written in
[Quickshell](https://quickshell.org) (QML), that gives the session its
bar, notifications, polkit agent, OSD, wallpaper and launcher from one
process.

- One codebase and one theme for every surface.
- A full restyle is cheap: it changes the theme and the module visuals,
  never the data code.
- Native first: use Quickshell's native modules where this gives a real
  gain (fewer processes and scripts, event-driven updates). Keep an
  external tool where Quickshell has no native API or the native path
  needs a system change.

### Scope

In scope: the bar and its dropdowns, the control center, the notification
daemon with popups and a center, the polkit agent, the volume, brightness
and microphone OSD, the wallpaper with an overview backdrop, light and
dark mode, a settings window for the user config file, a lock screen, a
launcher (applications, files and folders now; projects later, as more
providers of the same search).

Out of scope: a Wi-Fi
picker for networks that need a passphrase (iwgtk; would need
NetworkManager) and configuring different bar layouts per screen.

### Target system

- Arch Linux, niri started through systemd, quickshell 0.3.2, Qt 6.12.
- Wi-Fi: iwd alone (no NetworkManager).
- Power: TLP for charge thresholds; ACPI `platform_profile` for the power
  mode (no power-profiles-daemon).
- Audio: PipeWire. Battery: UPower, `BAT0`.
- Full list and hardware paths: [reference/dependencies.md](reference/dependencies.md).

## Tech Stack

- Quickshell, QML + JavaScript (V4 engine). No build step: Quickshell
  loads QML at run time and reloads on save.
- Qt 6 tooling from `/usr/lib/qt6/bin`: `qmllint`, `qmlformat`,
  `qmltestrunner`.
- Commands: [reference/commands.md](reference/commands.md). Files:
  [reference/code-map.md](reference/code-map.md).

## Requirements

### Look

- One full-width frosted bar on every screen, 36 px, flush with the top
  and the sides, a hairline at the bottom, an exclusive zone.
- One palette for the bar, dropdowns, notifications, OSD and dialogs:
  translucent glass that niri blurs (non-xray, so windows below show
  through), a blue accent with white text on it, light and dark variants.
- Adwaita Sans with tabular figures; one stroke icon set drawn in QML;
  app and tray icons from the Adwaita icon theme.
- Every value in `Theme.qml`.

### Bar

- **Left:** workspaces as groups of their windows' app icons, in niri
  column order, floating windows last; only workspaces with windows; the
  active group and the focused window are marked. Click focuses, right
  click opens the window menu, scroll switches workspaces.
- **Center:** date and time; opens the calendar (scrollable Monday-first
  dates, ISO week numbers, extra time zones, and day-range marking).
  Dates with events have a dash. The agenda shows today or a single
  marked day and reads from the calendars visible in GNOME Calendar.
- **Right:** tray; keyboard layout (click = next layout); CPU, memory,
  temperature and disk values with warning colors, opening system
  activity (2-minute graphs, per-thread CPU, network and disk speed, disk usage); a status button
  for network, Bluetooth, volume and battery, opening the control center;
  a notification bell with the unread count.
- One dropdown or menu open at a time; a click outside, a click on the
  bar, or Escape closes it.

### Control center

Tiles for Wi-Fi and Bluetooth, then a row of three: DND, Awake (idle and
lid-suspend inhibitors, automatic on AC with an external monitor, with a
manual override) and Theme (dark/light); power mode
(Saver, Balanced, Performance on AC only); brightness and volume sliders;
output device; microphone switch; now playing (MPRIS); battery status
with a one-shot full charge to 100 % (TLP restores the limit when AC is
unplugged); Lock, Sleep, Restart, Shut down (the last two confirmed).
Privileged actions go through a fixed-command helper and a polkit rule,
with no password for local `wheel` users.

### Notifications

- qshell owns `org.freedesktop.Notifications`.
- Popups at the top right of the focused screen; normal ones time out,
  critical ones stay.
- A timed-out popup leaves its notification in the center: nothing is
  lost silently.
- Swipe a card sideways, or close it with ×: the notification is
  dismissed, popup or center card alike; it does not stay in the center.
- Action buttons, default action on click, inline reply where the app
  supports it.
- Center: opens from the bell, `Mod+N` and IPC; grouped by app; dismiss
  one, a group, or all; Do Not Disturb (critical ones still pop up).
- The center's list and Do Not Disturb survive restart and logout
  (`$XDG_STATE_HOME/qshell/notifications.json`, folder mode 700, newest
  200 entries). Restored entries are read-only because the sending app may
  be gone. In-memory images are not saved.

### Other surfaces

- **Polkit agent:** a modal password dialog; the password lives only in
  the field (not stored, logged, copied, or learned by input methods).
- **OSD:** volume, brightness, microphone mute; shown only when a niri key
  bind calls it over IPC; notification popups move down while it shows.
- **Wallpaper:** on every screen, cropped to fill; set and saved over IPC;
  a blurred, dimmed copy in niri's overview backdrop. An optional Earth
  mode uses a bundled world map and the system clock to show day and night
  offline. Configured coordinates mark a location and show sunrise and
  sunset. Optional satellite clouds use a bounded cache and disappear
  when it expires.
- **Light and dark:** the system color scheme
  (`org.gnome.desktop.interface color-scheme`) is the mode: the control
  center tile and IPC write it, so apps that follow the system (Firefox,
  GTK4/libadwaita, Qt through the portal) switch with the shell, and a
  change from elsewhere shows in the shell.
- **Settings window:** a normal window, opened from the control center,
  the launcher's Commands or IPC (on a given page); shell preferences save
  at once to `$XDG_CONFIG_HOME/qshell/config.json`, which can also be
  edited by hand. A Wallpaper page chooses from the default wallpaper's
  folder.
- **System monitor settings:** select visible tiles and GPU engines and
  set the folders whose filesystem usage appears in Disks. Select one
  of those folders for the disk percentage in the bar.
- **Monitors:** arrange connected outputs and edit resolution, refresh rate,
  scale, rotation, enablement, and VRR, including while an output is off.
  Save a draft as a named profile.
  Manual Apply uses a timed confirmation. Automatic matching is opt-in and
  runs through the independent `qshell-monitorsd.service` user unit.
- **Battery settings:** show UPower battery health and charge information.
  Apply start and stop limits through TLP on supported BAT0 hardware.
- **Widgets:** the settings page enables or disables Agents monitoring and
  Internet IP independently. Internet IP shows the country flag and opens the
  public IPv4 address and request timings. It polls only while enabled, every
  30 seconds by default. A failed address lookup shows a warning icon.
- **Window switcher:** niri's own (Alt+Tab, Mod+Tab: live previews),
  themed by qshell through a generated include: the highlight in the
  accent, following light/dark.
- **Window placement:** restore the last floating size, position and
  monitor and remember the tiled monitor and size for apps selected in
  Settings. Each app can also open floating through a generated niri rule.
  Use the window's current monitor when the saved one is unavailable, and
  scale the saved geometry to fit. On a first switch from floating to
  tiling with no saved tiled size, request 50% width and 70% height and
  center the active column horizontally. Niri controls vertical placement
  in the tiled layout.
- **Lock and idle:** lock, screen off and suspend after idle times, one
  set on battery and one on AC; lock before sleep. qshell writes a
  swayidle config; swayidle runs in its own unit (`qshell-idle.service`),
  so the timers keep running while the shell is down.
- **Lock screen:** its own Quickshell process (`lock.qml`,
  `qshell-lock.service`), not the bar's. The blurred wallpaper and a
  password field: `*` per character, a warning triangle while Caps Lock is
  on, the keyboard layout. After a wrong password the attempts left before
  pam_faillock locks the account; during that lock-out the wait, and no
  input. If the lock process dies, swaylock takes over (`OnFailure=`);
  niri keeps the session locked meanwhile.

### Launcher

- Opens on the focused screen from IPC (`launcher toggle`, bound to
  `Mod+D` in niri); a frosted card in the upper third, one search field,
  the results under it. The field never moves while the list changes.
- The launcher opens on All, the first tab. All mixes ranked results
  from Applications, Actions, and Commands. Files is the second tab.
  Tabs show the number
  of available results while searching. Alt+H / Alt+Left and
  Alt+L / Alt+Right switch tabs.
- A provider gives items (title, subtitle, icon, search terms, kind) and
  runs the chosen one; ranking, usage history and the look are shared, so
  a new provider needs no UI change beyond its tab.
- Commands provider: the control center's actions (light/dark, Do Not
  Disturb, Keep Awake, power mode, lock, sleep, restart, shut down) and
  the settings pages; Restart and Shut down need a second Enter.
- Applications provider: desktop entries (`DesktopEntries`) in
  Applications, their actions (Firefox "New Private Window") in Actions,
  found by their own name or their app's.
- Files provider: searches indexed file and folder basenames in LocalSearch
  after a short pause in typing, with at least three characters in the
  Files tab. It matches a case-insensitive substring, shows the parent
  directory, and opens the selected result with `xdg-open`.
- Application, action and command matching: whole words, word starts, initials ("vc" → Volume Control),
  substrings and in-order letters, over the title and the search terms;
  every word of the query must match. Matched letters are bold. A query
  typed in the Russian layout also matches as if typed in the English
  one.
- Ranking: match quality first, then usage (decaying count, half-life
  14 days); an empty query lists the most used first outside the Files tab. Usage and the view
  are saved in `$XDG_STATE_HOME/qshell/launcher.json` (folder mode 700).
- Two views, switched in the footer (or Ctrl+1 / Ctrl+2) and saved with
  the usage: a list of rows, and icons (a grid of big icons with names,
  as macOS Launchpad). The card has one size in both views, every tab and
  any number of results.
- Icons at the best quality installed: an SVG, else the smallest PNG at
  least as big as shown (device pixels), scaled down, never up.
- Keys: type to search; Up/Down, Ctrl+J/K, Ctrl+N/P, Page Up/Down move
  the selection (a grid row in the icons view; Left/Right and Ctrl+H/L
  a cell there); Enter
  runs it; Escape clears the query, then closes.
  Mouse: moving over a row selects it, click runs it, a click outside
  the card closes.
- Apps start through `niri msg action spawn`: each gets its own systemd
  scope (`app-niri-*.scope`), so a restart of qshell does not kill them.
  Terminal apps run in `alacritty -e`.

### Optional features

Notifications, polkit, OSD, wallpaper, overview backdrop, Bluetooth and the
launcher can
each be turned off with a `QSHELL_*` variable, so a development instance
can run next to the installed one
([reference/configuration.md](reference/configuration.md)).

## Native vs external sources

| Function | Source | Why |
|---|---|---|
| Workspaces, windows, keyboard layout | niri event stream on `$NIRI_SOCKET` (one `Socket`); actions via `niri msg` | one connection for all niri state, no polling |
| App icons | `DesktopEntries` | native |
| Launcher icon files | `find` over the icon themes, the file picked in `lib/icons.js` | Qt's theme lookup takes the nearest installed size and scales it up |
| Launcher: applications | `DesktopEntries`; started with `niri msg action spawn` | native list; niri puts each app in its own systemd scope (`execDetached` would leave it in `qshell.service`) |
| Tray | `SystemTray`; menus drawn in QML (`QsMenuOpener` + grabbing `PopupWindow`) | menus follow `Theme` (Qt platform menus ignore it) |
| Audio | `Pipewire`; default sink set with `pactl` | native, event-driven |
| Battery | `UPower` | event-driven |
| Bluetooth | `Quickshell.Bluetooth`; blueman's agent for pairing | Quickshell has no pairing agent |
| Media | `Mpris` | native |
| Notifications | `NotificationServer` | native |
| Polkit | `PolkitAgent` | native |
| Power profile | `FileView` on sysfs every 1 s + `IpcHandler`; set through the helper | sysfs has no change event |
| CPU, memory, temperature | `FileView` on `/proc`, `/sys` | native |
| GPU engine load | optional [in-process sampler](../native/gpu-monitor/GpuCounter.cpp) for the Intel i915 engine busy counters | native |
| Backlight | read: `FileView` on sysfs, re-read on `udevadm monitor` events; write: `brightnessctl` | sysfs has no inotify; QML has no udev or logind API |
| Disk | `df` via `Process`, every 60 s | QML has no `statvfs` |
| Internet IP | Qt QML plugin linked to the `internet_ip_checker` Rust library | runs outside the QML thread |
| AI agents | [`services/Agents.qml`](../services/Agents.qml) runs `ps` and `readlink /proc/<pid>/cwd` via `Process`, every 5 s | QML cannot list `/proc` |
| Network | route, signal, counters: `FileView` on `/proc/net/*`; SSID: `iw dev <if> link`; changes: `ip monitor route link` | `Quickshell.Networking` needs NetworkManager |
| Wi-Fi control | iwd over D-Bus (`busctl --json`); iwgtk for networks that need a passphrase | same |
| Clock and time zones | `SystemClock`; cities from tzdata's `zone.tab`; each added zone's offset from `date +%z` every minute | QML's JS engine has no `Intl` and ignores `timeZone` |
| Light/dark | `gsettings get/monitor/set` on `color-scheme` | no native settings API |
| Wallpapers to choose | `FolderListModel` (Qt) on the folder; thumbnails from the freedesktop cache | native listing that follows changes; decoding the pictures themselves took 3.5 s for 61 |
| Window switcher look | a generated niri `include` | niri's switcher has the live previews; qshell cannot capture single windows on niri |

Reasons in prose: [explanation/decisions.md](explanation/decisions.md).

## Known limits

| Area | Behavior | Reason |
|---|---|---|
| Network | IPv4 default route only | `/proc/net/route` is IPv4 |
| Power profile | changes from outside show within 1 s; `ipc call powerprofile refresh` shows them at once | sysfs has no change event |
| Battery time | UPower's smoothed estimate | UPower gives instant plug/unplug updates |
| Brightness | never below 1 % (`brightnessctl -n`); the [control center slider](reference/ui.md#control-center-modulescontrolcenterqml) is disabled while the laptop lid is closed | 0 turns the panel off; the slider controls the internal panel |
| Tray order | may change when items re-register | Quickshell's watcher order |
| Unknown keyboard layout | full layout name instead of a short code | no short name in the XKB registry |
| OSD | only for key binds, not for changes from the control center or apps | the keys run their tools in niri |
| Time zones | a DST change in an added zone shows within a minute | offsets are read once a minute |
| Launcher | apps start without file arguments (`%f`, `%u` are dropped); the terminal for `Terminal=true` apps is fixed (`alacritty`) | `DesktopEntry.command` has no field codes; one terminal on this system |

## Code Style

A small service to copy from: `services/Memory.qml`.

- Services expose raw values as `readonly` properties and actions as plain
  functions; no visuals, no display strings. Modules import them
  namespaced (`import qs.services as Services`, `Services.Audio.volume`),
  since a module and its service may share a name.
- Parsing and formatting live in `lib/*.js`, so they are unit-testable
  without a running compositor.
- No literal colors, fonts, or sizes outside `Theme.qml`.
- 4-space indent; `qmlformat` output is the reference.
- Conventional commits (`feat(clock): ...`).

## Testing Strategy

- **Unit:** `lib/*.js` via `qmltestrunner` (`tests/tst_*.qml`, `QtTest`
  `TestCase`): parsers (`/proc`, `df`, `iw`, iwd, niri events),
  formatters, calendar math, time-zone offsets, notification history.
- **Static:** `make lint` clean with zero warnings. Only `uncreatable-type`
  is disabled (false positive on `PanelWindow`), in `scripts/lint.sh`.
- **Runtime:** each module is checked in a running shell against its data
  source: same values, same click and scroll behavior.
- Visual details are checked by eye. No screenshot tests.

## Boundaries

- **Always:** keep `services/` free of visuals; put parsing in `lib/` with
  a test; run `make check` before a commit; check behavior in a running
  shell.
- **Ask first:** changes outside the repo (niri config, systemd units,
  system services, packages); adding a dependency.
- **Never:** route niri key bind actions (volume, brightness, lock) or
  idle timers through the shell, because they must keep working when the
  shell crashes; put setting text into a generated command line (the
  swayidle commands are fixed strings); commit secrets or notification contents.
