# Architecture

This page explains how qshell is put together and why. It is inferred
from the code and the spec; when they disagree, the code wins and this
page needs a fix.

## The big picture

qshell is one Quickshell process. Quickshell loads `shell.qml` and the
files it imports at run time. There is no build step, and a saved file
reloads the running shell.

```text
                       shell.qml  (ShellRoot)
          ┌───────────────┼─────────────────────────────┐
     Variants: one   LazyLoader per optional feature (Features.qml)
     Bar per screen   notifications · OSD · polkit · wallpaper · launcher
          │                     │
          ▼                     ▼
   ┌────────────── modules/ (visuals) ──────────────┐   components/
   │ Workspaces Clock Tray SystemValues StatusButton │◄─ (shared visuals)
   │ ControlCenter NotificationCenter Osd PolkitDialog│
   └───────────────────────┬─────────────────────────┘
          reads properties │ calls functions        Theme.qml ◄─ Appearance.qml
                           ▼                         (look)       (light/dark)
   ┌────────────── services/ (data singletons) ─────┐
   │ Niri Audio Battery Network Wifi Notifications … │──► lib/*.js (pure logic)
   └───────────────────────┬─────────────────────────┘        ▲
                           ▼                                   │
   niri socket · PipeWire · UPower · BlueZ · D-Bus      tests/tst_*.qml
   /proc · /sys · iw · ip · df · brightnessctl · busctl
```

## Three layers, one direction

**Services** know the system. Each is a singleton that owns one data
source, turns it into properties, and offers actions as functions. A
service has no visuals. **Modules** know the look. They bind to service
properties, call service functions on input, and take every constant from
`Theme.qml`. **`lib/`** knows the formats: plain JavaScript functions that
parse tool output and format values.

Data flows one way: system → service → module. Input flows back as a
function call: module → service → system.

The split exists for three reasons:

- **A restyle is cheap.** With all look in `modules/` and `Theme.qml`,
  a new look does not touch data code. This only holds while services
  return raw values (numbers, states), never display strings: formatting
  for display belongs in modules or `lib/`.
- **One source per fact.** The bar's status button and the control center
  both show volume. They read the same `Services.Audio`, so they can
  never disagree, and PipeWire is watched once.
- **Testable logic.** QML that needs a compositor is hard to test. Parsers
  and formatters in `lib/` run in `qmltestrunner` with no display. Bugs
  in `/proc` maths, `iw` output or niri events are caught by `make test`.

[Internet IP](../../services/InternetIp.qml) loads an optional Qt plugin
when the widget is enabled. The plugin runs the shared Rust lookup on a
worker thread and hands structured results back to QML. All screens use
the same service and poller.

## Singletons and the `qs` module

Quickshell turns the config folder into a QML module named `qs`, and each
subfolder into `qs.<folder>`. A file with `pragma Singleton` becomes one
shared instance, created the first time something refers to it.

Two consequences shape the code:

- Modules write `import qs.services as Services` and then
  `Services.Audio`. Without the prefix, a module named `Osd` would hide the
  service `Osd`.
- Referring to a singleton creates it. That is why optional features use
  `Loader`/`LazyLoader`: with the feature off, no code path refers to its
  service, so the service never starts.

## How services stay current

Each service picks the cheapest way to learn about changes:

- **Events** where the source has them: PipeWire, UPower, BlueZ, MPRIS,
  the tray, notifications, the niri event stream. No polling at all.
- **Monitors**: a long-running process that prints a line on each change
  (`ip monitor`, `udevadm monitor`, `gsettings monitor`). The service
  re-reads the real value when a line arrives, and restarts the monitor
  if it exits.
- **Polling** where nothing else exists: `/proc` and `/sys` files have no
  change notification. CPU, memory and temperature are read every 2 s,
  the power profile every 1 s, disk every 60 s.

niri gets one connection for the whole shell: `Services.Niri` holds the
event stream and folds each event into one state object with
`lib/niri.js` (`reduce`). Workspaces, windows and the keyboard layout all
come from that state. Actions go out as separate `niri msg action` calls.
`Services.WindowPlacement` uses those events to remember the placement of
selected apps and targets restore actions by niri window ID. The
generated niri include also carries the selected apps' **Open floating**
rules, so niri can apply them at initial configure.

## Monitor settings

The Monitors page holds an editable draft. A QML service starts commands
and reads status through the Rust backend. The backend owns profile matching,
validation, persistence, and output changes. The automatic daemon and the
temporary manual worker share a lock. A trial records its previous output
state in the runtime directory before submitting changes to niri so recovery
can continue when the GUI closes or the worker restarts.
When a layout with multiple enabled displays changes, the planner sends all
explicitly configured positions.
Niri recalculates automatic placement after an output change, so a screen
that starts at the desired position can still move when another is configured.

## Popups, dropdowns and the one-open rule

Dropdowns and tray menus are separate Wayland popup surfaces with a
pointer grab. The compositor closes a grabbing popup when the user clicks
on *another* client, but a click on qshell's own bar or wallpaper (an
empty workspace) is not another client. Without help, a menu would stay open and a second one would stack
on it.

`components/Menus.qml` fixes this. It tracks the one open popup across
all bars. A transparent `MouseArea` on top of each bar reports every
press to `Menus` first, which closes the open popup, and then lets the
press go on to the button below. Opening a popup goes through
`Menus.toggle`, so a click on the same button closes it instead of
reopening it. A `MouseArea` on the wallpaper and the overview backdrop
calls `Menus.close()`. Wayland only allows a grabbing popup in answer to real
input, so popups open from click handlers, never from timers.

Surfaces that are not tied to a bar (notification popups, the
notification center, the OSD, the polkit dialog) are
`components/FocusedPanelWindow.qml`: each appears on the screen niri has
focused (`Niri.focusedScreen`, from the focused workspace's output) and
stays there until it hides, so a dialog never jumps while you type.

## Optional features and the two instances

The installed service and a development instance may run at the same
time. Some things can only have one owner per session:
`org.freedesktop.Notifications`, the polkit agent slot, the notification
history file, the wallpaper layer, the OSD. `Features.qml` reads one
`QSHELL_*` switch per feature, and `make run` turns those off, so the dev
instance shows only a second bar.

The lock screen is a third entry point, `lock.qml`, run as its own
Quickshell process by `qshell-lock.service` only while locked. It uses the
same `Theme`, components and services as the bar (only the ones it
needs: Auth, Faillock, CapsLock, Niri, Xkb, Wallpaper), but shares no
state with the running bar. Why apart:
[decisions](decisions.md#the-lock-screen-is-a-separate-process).

## Light and dark

`Appearance.qml` mirrors the system `color-scheme` setting
(`gsettings monitor`) and writes it from the tile and IPC; it keeps no
state of its own. `Theme.qml` picks every color with `dark ? … : …`.
Modules never check the mode themselves.

## Interface scale

[Theme.qml](../../Theme.qml) reads the scale from Config and converts design
sizes to logical pixels with `Theme.px()`. Surface sizes, popup anchors and
the controls inside them use the scaled geometry. The launcher multiplies its
existing design scale by the interface scale.

## The launcher and its providers

The launcher is one search over several sources. Each source is a
*provider*: a service singleton listed in `Launcher.providers`
([`services/Launcher.qml`](../../services/Launcher.qml)). The current
providers cover desktop applications and their actions, built-in
commands, and files.

- A provider only produces candidates and runs the chosen one. It has
  `providerId` (short and stable: usage is saved under
  `<providerId>:<item key>`, so a rename drops that history), `items`,
  and `activate(item)`.
- An item is a plain object: `key`, `title`, `subtitle` (next to the
  title in the list view; under it in the icons view, for every kind
  but `app`), `icon` (theme name or absolute path), `terms` (lower-case extra words to match:
  keywords, generic name, id), `kind` (which tab shows it, and the verb
  for Enter), `group` (sorts an empty tab: an action's app), plus the
  provider's own fields for `activate`.
- [`Launcher.tabs`](../../services/Launcher.qml) defines the dedicated
  tabs and the kinds they show. Each ranks its own matches. All merges
  application, action, and command results by score, including fallback
  matches.
  Each tab shows its count. A new kind joins a tab or adds one with a
  label in [`LauncherCard.qml`](../../modules/LauncherCard.qml).
- [LauncherFiles](../../services/LauncherFiles.qml) receives a query only
  when the trimmed query has at least three characters and the launcher
  is open on Files. It debounces changes and replaces the
  query process on new input. The [helper](../../scripts/launcher-files.py)
  queries LocalSearch's filesystem graph and returns up to 100 basename
  matches. LocalSearch owns the index and its update policy.
- `lib/launcher.js` ranks every provider's items of a tab's kinds
  together: match quality in tiers (whole title, start, word start,
  initials, substring, letters in order), then usage. Files and folders
  rank by exact basename, prefix and substring before applying usage.

## Where to go next

- [Design decisions](decisions.md): why native APIs, why key binds stay
  in niri, why iwd, how the power helper is kept safe.
- [Notifications](notifications.md): the most stateful part.
- [Code map](../reference/code-map.md): which file does what.
