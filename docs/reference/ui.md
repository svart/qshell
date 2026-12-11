# User interface

What each part of the shell shows and what each input does. The source
file of each part is in brackets. Look constants (sizes, colors,
durations) are in `Theme.qml`.

## Bar

One frosted strip along the top of each screen chosen in **Settings → Monitors**
(`Bar.qml`).

```text
┌──────────────────────────────────────────────────────────────────────────────┐
│ [▣ ▣] [▣]  workspaces    Tue 3 Nov 14:05    tray │ EN ✦2 │ cpu mem °C disk │ ⚙ 🔔 │
└──────────────────────────────────────────────────────────────────────────────┘
```

| Element | Shows | Left click | Other input |
|---|---|---|---|
| Workspaces [`modules/Workspaces.qml`] | one group per workspace that has windows, its app icons in niri column order, floating windows last; active group with accent outline; focused window with a light line under its icon | focus that window | right click: window menu; scroll: next / previous workspace |
| Clock [`modules/ClockButton.qml`] | `ddd d MMM` and `HH:mm` of the bar zone (settings, Clock page; local by default); the city after the time when it is not local; centered, or moved left on a narrow screen so the right part does not cover it | calendar dropdown | — |
| Tray [`modules/Tray.qml`] | tray items except passive ones (and blueman's while Bluetooth is on) | menu for menu-only items, else activate | right click: menu; middle click: secondary action; scroll: sent to the item |
| Layout pill [`modules/LayoutPill.qml`] | short keyboard layout name (`EN`) | next layout | — |
| Automation [`modules/AutomationIndicator.qml`] | a pointer while desktop automation (deskctl) runs: red while it drives this session (a `deskctl session` command in the last 60 s), purple while nested niri desktops run; a crossed-out pointer while automation is forbidden (`Mod+Shift+Escape` toggles it); nothing otherwise | Automation dropdown | tooltip says which, and how many nested desktops run |
| AI agents [`modules/AgentsButton.qml`] | sparkle and the number of running agents (Claude Code, Codex, OpenCode, DeepSeek Harness, Qwen Code, Kimi Code), daemons included (Codex app server, OpenCode server, dsh web, qwen serve) | AI agents dropdown | grey sparkle, no number, when none runs; tooltip names the daemons |
| Internet IP [`modules/InternetIpButton.qml`] | country flag for the public IPv4 address, a globe if the country is unavailable, or a red warning when the check fails | Internet IP dropdown | enabled from Settings → Widgets |
| System values [`modules/SystemValues.qml`] | CPU %, memory %, temperature, disk % (the filesystem selected under **Disk folders**); each number at least two digits wide, right-aligned, so 9 → 10 does not move the bar | system activity dropdown | temperature (CPU package) yellow at ≥ 70 °C, red at ≥ 80 °C; disk yellow at ≥ 80 %, red at ≥ 90 % (defaults; settings, Thresholds page) |
| Status button [`modules/StatusButton.qml`] | Wi-Fi or Ethernet state, Bluetooth (when on), volume, battery % | control center | on battery power, the battery icon and % blink on a white background at 20–11 % and on red at ≤ 10 % (defaults; settings, Thresholds page). The level fill spans the full height of the battery interior. On external power, a horizontal bolt sits over the fill. The bolt is filled green while charging and outlined while charging is paused or complete. |
| Bell [`modules/BellButton.qml`] | unread count; crossed out under Do Not Disturb | notification center | right click: toggle Do Not Disturb |

Buttons, the layout pill, app icons and tray icons take clicks over the
bar's full height, so a click at its very top or bottom edge still hits.

The workspace bar, launcher, and Window placement refresh app icons when
desktop entries change. [Icon lookup](../../services/IconFiles.qml)

Only one dropdown or menu is open at a time. A click outside, a click on
the bar, or Escape closes it.

A dropdown hangs from the bottom edge of the bar, centered under its
button and 4 px from the screen edges. The open button becomes a tab of
the dropdown: same fill, its sides turning out into the bar's bottom line
through concave curves. When the button is too close to a side of the
dropdown for that curve and a rounded corner, that side of the dropdown
lines up with the button instead. The window menu (right click on an app
icon) stays a floating card.

## Dropdowns and menus

### Calendar [`modules/CalendarPanel.qml`]

- Scroll through continuous Monday-first weeks with ISO week numbers.
  Six weeks are visible at a time. The header follows the month with the
  most visible dates. Dates outside that month are gray. Scrolling
  covers 1900 through 2199.
- The calendar icon to the right of the month and year opens GNOME Calendar.
- The Today button in the header returns to the current month and clears the
  selection.
- The times of the zones not in the bar: local, and the zones added in
  the settings (Moscow and Shanghai by default), with their day and offset
  relative to the zone the bar shows.
- Click or drag over days to mark a range for display. The range stays
  marked as you scroll. Reopen the calendar, click a heading or a week
  number, or click the single marked day again to clear it.
- A short dash under a date means there is an event in a calendar visible
  in GNOME Calendar. The agenda at the bottom shows today by default and
  follows a single selected date. For a range, the dropdown shows the number of
  selected days, including both endpoints, in place of the agenda.
  Event times use the laptop's local time zone.

### System activity [`modules/SystemPanel.qml`]

- Graphs for CPU, memory and temperature over the last 2 minutes. CPU
  has thin lines at 0 and 100 %.
- **GPU Engines** shows each available Intel i915 engine as a separate
  line on a shared 0–100 % scale. The chart covers the last 2 minutes,
  sampled every 2 seconds. The legend shows each engine's latest value.
  If a counter fails, the tile shows the reason alongside any remaining
  lines. See [GPU engine monitoring](dependencies.md#gpu-engine-monitoring).
- Network: download (blue) and upload (green) of the default-route
  interface over the last 2 minutes, on one scale. Rates are shown in
  bits per second (kbit/s, Mbit/s).
- Disk I/O: read (blue) and write (green) of the whole physical disks
  (partitions and mapped devices not counted twice), in kB/s and MB/s.
- Memory, temperature, network and disk I/O scale to their history: the
  highest value at 95 % of the graph height; the top of the scale is at
  least 20 %, 60 °C, 10 kbit/s and 1 MB/s.
- On those graphs, a dashed line marks the highest value of the last 2
  minutes (grey; for temperature yellow or red when it reached a
  threshold; for memory red at 100 %). Its value is written under the
  line, at the left or in the first spot to the right where the curve
  leaves room. With no such spot, the scale drops a little and the value
  goes above the line. No line when the graph is flat: it would lie on
  the curve.
- Temperature: the graph turns yellow above the warning threshold and red
  above the critical one. The thresholds have no line of their own.
- A bar per CPU thread, on a track.
- Usage of each configured folder’s filesystem. The defaults are `/` and `/home`.
- "Open Process Monitor": `alacritty -e htop`.

### Automation [`modules/AutomationPanel.qml`]

- Click the pointer indicator to list each nested desktop with its PID and
  a short description from the apps' window titles, when available. Titles
  refresh every 3 s while open; unavailable titles have an explicit fallback.
- × is muted at rest and turns red over a circular highlight on hover,
  matching the agents dropdown. It asks before closing that specific desktop. Confirming closes its niri
  window and the apps inside; unsaved work may be lost. Cancel or Escape
  cancels the confirmation. A vanished/replaced desktop is not closed.
- The hint reads "Disable desktop automation — Super+Shift+Esc" when allowed,
  and "Enable desktop automation — Super+Shift+Esc" when forbidden. This is
  the configured host shortcut; it blocks deskctl input on the real desktop,
  leaving nested desktops running.
- Recent input on the real desktop is activity within 60 s, not a separately
  tracked job. Block further input with the shortcut; there is no per-job
  close action for that activity.
- Nested niri windows use a niri flame with a nested-window badge in the
  workspace bar, from [`icons/niri-nested.svg`](../../icons/niri-nested.svg).

### AI agents [`modules/AgentsPanel.qml`]

- A card per agent with its mark (Claude Code: Anthropic, Codex: OpenAI,
  OpenCode, DeepSeek Harness: DeepSeek, Qwen Code: Qwen, Kimi Code: Kimi)
  and one row per session: its working directory, the full path and the terminal
  (`pts/N`, or "no terminal" for a session started by a script or an
  editor), how long it runs.
- An agent's own child processes count as its session, not as new ones.
- "Background daemons": Codex app server (`codex app-server` and its
  helper, one row per directory), OpenCode server (`opencode serve`,
  `opencode web`), DeepSeek Harness web server (`dsh web`) and Qwen Code
  server (`qwen serve`), with their provider's mark and process count.
- × at the end of each row (red on hover): a card over the dimmed sheet
  asks "Are you sure you want to kill <agent> in <directory>?", with the
  path and pids. "Yes, kill" sends SIGTERM to every process of the row
  (the session or daemon and its own child processes) and reads the list
  again; "Cancel" or Escape closes the card, a second Escape the dropdown.
- Updated every 5 s and on open. Refreshing values keeps the row controls
  in place, so the × stays highlighted under a stationary pointer.

### Internet IP [`modules/InternetIpButton.qml`]

Hover over the flag to see the detected country. The dropdown shows the
country flag and name below the public IPv4 address when GeoIP data is
available. It also shows the responding host and
its DNS, TCP, TLS, HTTP, and total timings. The local completion time
appears next to the responding host. A dash marks an unavailable phase.
A failed check shows an error message and the completion time.
Click the refresh icon at the right end of the divider to start a check immediately.
The button is disabled during a check and the previous result stays visible
until the new check completes.

### Window menu [`modules/WindowMenu.qml`]

Right click on an app icon. Actions on that window, each with the user's
niri shortcut: Maximize column, Fullscreen, Float, Center column, Tabbed
column, Move to workspace above, Move to workspace below, Close window.

### Tray menus [`components/Menu.qml`]

The item's own D-Bus menu, drawn as a frosted card. Submenus open on hover
or click, to the right, or to the left when there is no room.

### Control center [`modules/ControlCenter.qml`]

The brightness and volume sliders match the height of the on/off switches.

| Section | Content | Notes |
|---|---|---|
| Tiles | Wi-Fi and Bluetooth; under them, three narrower ones of the same height: DND (Do Not Disturb), Awake ([Keep Awake](configuration.md#automatic-keep-awake)), Theme (dark/light; sets the system color scheme) | click the round icon to toggle; click the rest to open the page (Wi-Fi, Bluetooth) |
| Performance | Saver (green leaf), Balanced (blue gauge) and Performance (amber bolt) in one row. Hover for the profile name. | The active profile has an outline. Switching needs the [power helper](../how-to/troubleshoot.md#the-power-mode-buttons-are-dimmed), and the Performance profile needs AC power. |
| Display | [internal display brightness slider](../../modules/ControlCenter.qml) | Dimmed and disabled while the laptop lid is closed. Reopening the lid enables it again. |
| Sound | volume slider, output device page, microphone switch | sliders: 2 % per wheel step |
| Now playing | track and controls of the active MPRIS player | only while a player has a track |
| Battery | level, the same external-power bolt as the status bar, and a status line (state, time left, charge limit); "Charge to 100%" / "Keep limit" | full charge lasts until AC is unplugged; needs the helper and AC |
| Session | gear (settings window), Lock, Sleep, Restart, Shut down | Sleep [suspends, then hibernates according to system policy](configuration.md#sleep-and-hibernation). Restart and Shut down ask for confirmation. |

Pages:

- **Wi-Fi**: radio switch, nearby networks. Known and open networks
  connect on click; others open iwgtk. "Wi-Fi Settings…" opens iwgtk.
- **Bluetooth**: adapter switch, paired devices (click connects or
  disconnects), Scan for nearby devices (click pairs and connects).
  "Bluetooth Settings…" opens `blueman-manager`.
- **Output device**: pick the default sink. "Sound Settings…" opens
  `pavucontrol`.

## Notifications

### Popups [`modules/NotificationPopups.qml`, `components/NotificationCard.qml`]

- Top right of the focused screen, under the bar; they move down while
  the OSD shows. They stay on that screen until the last one goes.
- Cards appear immediately. The stack adjusts immediately when a
  card grows or leaves, keeping a gap between cards. Dismissal and timeout
  remove the card immediately; swipes animate it out first.
- Time out after the app's timeout, or 5 s (low) / 8 s (normal).
  Critical ones stay. A timed-out popup stays in the center.
- No popups while the center is open or Do Not Disturb is on; critical
  ones still pop up under Do Not Disturb.
- Hover pauses the timeout and shows close, action buttons and the reply
  field.

| Input on a card | Popup | Card in the center |
|---|---|---|
| click | focus the app's window, if it has one; default action, if any | same, and the center closes |
| middle click or × | dismiss | dismiss |
| right click | hide (stays in the center) | — |
| swipe sideways (touchpad, tilt wheel, mouse drag) | dismiss | dismiss |

### Center [`modules/NotificationCenter.qml`]

- A sheet from the right edge, below the bar. Opens from the bell,
  `Mod+N`, or IPC. Opening marks all as read.
- Header: Do Not Disturb, Clear all.
- Grouped by app, newest group first; × on a group clears it.
- Entries restored after a restart are read-only: no actions, no reply.
  A click still focuses the app's window.
- Closes on Escape, the bell, or a click outside.

## Other surfaces

| Surface | Behavior |
|---|---|
| OSD [`modules/Osd.qml`] | volume, brightness or microphone mute, top right of the focused screen, for 1.5 s; only when called over IPC (key binds); never takes input |
| Polkit dialog [`modules/PolkitDialog.qml`] | centered over a dimmed screen; Enter authenticates, Escape cancels; clicks outside do nothing |
| Wallpaper [`modules/Wallpaper.qml`] | on every screen, cropped to fill; a blurred, dimmed copy in niri's overview backdrop; a press closes an open menu or dropdown |
| Settings window [`modules/SettingsWindow.qml`](../../modules/SettingsWindow.qml) | a normal window (niri floats it by title); pages appear alphabetically on the left; shell preferences save to `config.json` as you change them; charging limits have an Apply button; Escape closes; opens from the control center's gear, the launcher's Commands, IPC `settings` |

### Settings pages

- **Lock and idle**: on battery and on AC, lock the screen, turn it off,
  and suspend after a number of minutes since the last input, each a
  dropdown (Never, presets, or a value set by hand in `config.json`; a
  click outside or Escape closes the list); the suspend row
  shows its time after the lock. Lock before sleep. A warning shows when
  `qshell-idle.service` is not running.
- **Clock**: Local, then the added zones in the order added, then "Add a
  time zone". A round button picks the zone whose date and time the bar
  shows (the system time does not change); the trash button removes a
  zone (removing the bar zone puts Local back in the bar). A zone that is
  not in the system's tzdata shows a yellow note and cannot go in the bar.
  "Add a time zone" opens a dialog over the window: a search field (city,
  country, zone name or `UTC+3`; Up and Down move the pick) over a list
  of every tzdata city with its country and current offset. Click a city
  and Add, double-click it, or press Enter (the pick, else the first
  match). Cancel, Escape or a click outside closes it.
- **Battery** shows charge, state, time remaining when available, power
  source, battery health, stored and full energy, and battery model from
  UPower. **Apply charging limits** sets both the start and stop levels on
  a supported TLP-managed BAT0. Charging starts below the start level and
  stops at the stop level. The page shows the current hardware limits,
  including when Full charge temporarily raises them.
- **System monitor** controls which tiles and GPU engines appear. New GPU
  engines are shown by default. Add or remove absolute paths under
  **Disk folders**. Use a folder's radio button to show its filesystem
  usage in the bar. The first folder is selected by default. The Disks
  tile in the system activity dropdown shows all configured folders.
- **Thresholds**: dropdowns for the warning and critical values for
  temperature, disk use, and battery charge. Each dropdown includes presets
  and any current value set by hand in `config.json`. Choices that would
  break the warning and critical order are disabled.
- **Appearance**: **Interface scale** changes the size of the bar, dropdowns,
  launcher, settings and other QShell controls. The scale applies when you
  release the slider, and Settings reopens on the Appearance page at the new
  size. **Reset** sets it to 100%. **Opacity** changes the glass immediately.
  Use 0% for clear, 100% for solid, or 50% for the default look.
- **Widgets** — toggle **Agents monitoring** and **Internet IP** independently.
  Agents are on by default. Internet IP is off by default and checks on
  enable, then every 30 seconds by default. Enter 1–3600 seconds to change
  the interval. Disabling a widget stops polling. Internet IP lets any
  request already underway finish and discards its result.
- **Window placement**: **Add app** opens a bordered **Add applications**
  panel to search installed and open apps by name and see their icons.
  Each selected app remembers placement.
  **Open floating** controls how its new windows open. The trash button
  removes an app from the list.
- **Wallpaper** (with the wallpaper feature on) shows an Earth preview the
  same size as the photo thumbnails. Its day–night boundary updates every
  minute. The **Earth wallpaper** switch to its right applies the map to
  the desktop. While it is off, the settings below the switch are dimmed
  and disabled. Enter **Latitude** and **Longitude** to mark a place on the
  desktop map with a blue pin and show its sunrise and sunset. The time zone
  defaults to system time. Choose another zone from those added on the
  **Clock** page. **Satellite clouds** adds clouds to both the preview and
  the desktop and shows when QShell cached the image. After a failed
  download, a fresh cached image stays visible until it expires. The feed
  blends infrared and visible satellite observations. It updates every three hours, allows
  gaps, and QShell fades it out toward the poles. Contains modified
  EUMETSAT data, via [Live Cloud Maps](https://github.com/matteason/live-cloud-maps).
  The image picker shows every picture (jpg,
  png, webp) in the default wallpaper's folder (`~/Pictures/walls`) as a
  16:9 thumbnail, 3 per row, by name; new files show up by themselves.
  The scrollbar appears while scrolling and fades after scrolling stops.
  The picture in use has an accent border and a check. A click sets it on every
  screen, switches back to the picture, and saves it (as IPC
  `wallpaper set`). Thumbnails come from the
  file manager's cache (`~/.cache/thumbnails/x-large`, `large`) when there,
  else from the picture. [Settings code](../../modules/SettingsWindow.qml).

### Settings → Monitors

**Identify monitors** shows each active monitor's connector in its top-left
corner for five seconds.

**Show bar on** controls which monitors have a top bar. Choose **All monitors**
(the default) or check individual monitors under **Selected monitors**. If none
of your selections are available, QShell temporarily shows the bar on one
available monitor.

An enabled monitor tile shows a top strip when its monitor displays the bar,
including when QShell uses a fallback monitor.

**Apply profiles automatically** enables and starts the monitor service.
Turning it off stops and disables the service and leaves the current layout
in place. **Apply** still works for a matching saved profile.
Applying a saved profile pins it until it stops matching or you choose
**Resume automatic switching**. Applying an edited layout also pauses
switching until you resume it.

Select or drag a monitor in **Current layout** or in a saved profile.
You can move a monitor and edit its settings while it is off.
Dashed guides show where a dragged monitor snaps to another monitor's edges or
center. Use the arrow keys to move a focused monitor one logical pixel, or hold
Shift to move it ten. The canvas holds its scale during a drag and fits the
arrangement when you release the mouse. Position edits also fit the arrangement
automatically. Overlapping enabled displays are outlined in red. The inspector
shows the selected monitor's mode, scale, rotation, position,
enablement, and VRR. On narrower windows it sits below the canvas.
**Preview** shows the planned output changes. **Apply layout** starts a
15-second trial. Use **Keep changes** or **Revert** in the confirmation dialog.
VRR changes and settings for monitors that will stay off are sent to niri
after **Keep changes**. Those monitor settings take effect the next time the
monitor is enabled. Use a saved profile to keep them across niri restarts.
**Save profile** opens a name field for a new profile and saves edits to an
existing profile. Use **Edit** in **Saved profiles** to change, rename, or
delete a profile. Unsaved edits stay in the editor when you close Settings
or switch pages during the QShell session.
**Current layout** returns to the connected displays.
It shows off displays using the applied profile's settings when available,
with their positions aligned to the enabled displays.

## Lock screen [`lock.qml`, `modules/LockView.qml`]

On every screen: the selected static wallpaper, blurred and dimmed; a lock icon; the
password field.

| Element | Behavior |
|---|---|
| Password field | `*` per typed character; Enter checks it (an empty field does nothing); Escape clears it; read-only while checking and during a lock-out |
| ⚠ in the field | Caps Lock is on (keyboard LED) |
| Layout in the field | the current keyboard layout (`EN`, `RU`), as the bar's pill |
| Line under the field | "Checking…"; "Wrong password. N attempts left"; "N attempts left" when earlier failures still count; "Too many attempts. Try again in m:ss" during a lock-out |

A correct password unlocks and ends the lock process.

## Launcher [`modules/Launcher.qml`]

A frosted card in the upper third of the focused screen: the search
field, the tabs, the results as a list or as icons, a footer with the
view switch and key hints. The card has one size in both views, every
tab and any number of results: switching or typing never resizes it.
Opens from `Mod+D` (niri) or IPC `launcher toggle`, always with an empty
query on the All tab, in the view chosen last (saved across
restarts).

| Part | Shows |
|---|---|
| Tabs | All, Files, Applications, Actions (an app's extra entries like Firefox's "New Private Window"), and Commands. All combines application, action, and command results in one list. The selected tab is filled. |
| Commands | Light mode, Dark mode ("On now" for the current), Do Not Disturb and Keep Awake (the title says what Enter does: "Turn on …"), Notification center, Clear notifications, Power saver, Balanced power, Performance (on AC only; with the power helper), Lock screen, Sleep, Restart, Shut down, Settings and one command per settings page (Wallpaper opens the Wallpaper page); each with a stroke icon on a tile |
| Confirm | Restart and Shut down run on the second Enter or click; the first one turns their subtitle into "Press Enter again to confirm" and the footer verb into Confirm; another selection, typing or closing cancels |
| List view: row | icon, title (matched letters bold), subtitle (an app's generic name or comment; an action's app); 9 rows, more scroll |
| Icons view: cell | big icon, title under it (matched letters bold); for anything but an app also the subtitle (an action's app); 6 per row, 4 rows, more scroll (macOS Launchpad) |
| Icons | the best installed file for the size shown on that screen: an SVG, else the smallest PNG at least that big (scaled down, never up); the theme's lookup only when no file is found |
| Files | The Files tab searches indexed file and folder names after at least three characters. Matching is case-insensitive. The subtitle shows the parent directory, and Enter opens the result. |
| Empty query | All mixes applications, actions, and commands by how often and recently they were used. Each dedicated tab shows its own results, and Files waits for a query. |
| No match | "No matches in Applications", and the count of another tab that has matches ("· 6 in Actions") |
| Footer | left: the List / Icons switch; right: `↵` and the verb for the selection (Open, Run), the select keys, `alt ←→` Tab, `esc` Clear or Close |

Matching: every word of the query must match the title or a search term
(keywords, generic name, id). In the title: whole title, its start, a
word start, initials ("vc" → Volume Control), from 3 letters a substring,
and letters in order from a word start (only when nothing matches
better). Search terms: only the whole term or its word starts. A query
typed in the Russian layout also matches as if typed in the English one
("ашку" → Firefox). An action's search terms are its app's name:
"firefox" in Actions lists every Firefox action.

With a query, match quality and usage determine the order, with shorter
titles first when scores tie. All uses the same usage history as the
dedicated tabs. Usage counts decay with a 14-day half-life.
See [launcher ranking](../../lib/launcher.js).

| Input | Does |
|---|---|
| typing | search |
| Down, Ctrl+J, Ctrl+N / Up, Ctrl+K, Ctrl+P | next / previous row (in the icons view: the cell below / above) |
| Right, Ctrl+L / Left, Ctrl+H (icons view only) | next / previous cell; in the list view Right and Left move the text cursor |
| Page Down / Page Up | one screen of results on / back (9 rows, or 4 rows of icons) |
| Alt+L, Alt+Right / Alt+H, Alt+Left | next / previous tab (stops at the ends) |
| click on a tab | that tab |
| Ctrl+1 / Ctrl+2 | list view / icons view |
| click on the switch | list view / icons view |
| Enter | run the selected row and close |
| Escape | clear the query; on an empty query, close |
| pointer move over a result | select it (not when the card opens under a resting pointer) |
| click on a result | run it and close |
| press outside the card | close |

Apps start in their own systemd scope (they outlive a shell restart);
`Terminal=true` apps run in `alacritty -e`.

## Accessibility

Every clickable element of the bar, the settings window, the launcher,
the notification center and the polkit dialog has an accessibility role,
a name and a press action (AT-SPI; screen readers and
`deskctl nested a11y` use them). Examples: buttons `Clock`, `AI agents`,
`System`, `Status`, `Notifications`, `Keyboard layout`; a workspace icon
named by its window title; settings page tabs, check boxes for switches,
combo boxes for the timing lists, radio buttons for choices; the
launcher's `Search` field, tabs and rows.

- With a focus grab, dropdowns and menus use `Qt::Popup`, which Qt omits
  from the application's accessibility tree ([QT-3](third-party-bugs.md#qt-3)).
  Non-grabbing Quickshell popups use `Qt::ToolTip` and can be exposed;
  qshell's custom dropdown controls still need roles, names and actions.
- Pressing a bar button through AT-SPI opens its dropdown without a
  focus grab. In a fresh process without prior input, Qt Wayland rejects
  a grabbing popup before sending a grab request to the compositor.
  The non-grabbing dropdown takes no keys and stays open until its button
  is pressed again or another menu opens. See the
  [investigation](../explanation/dropdown-accessibility/README.md) for
  the separate tree, activation and keyboard-routing problems.
- Sliders show their value (0–100) and step 5 % with the increase and
  decrease actions; their value cannot be written over AT-SPI.

## Light and dark

The system color scheme (`org.gnome.desktop.interface color-scheme`):
the Theme tile and IPC switch it between dark and light, and apps that
follow the system switch with the shell. A change made elsewhere shows in
the shell too.
