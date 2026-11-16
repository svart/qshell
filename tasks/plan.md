# Plan: qshell

Spec: [docs/SPEC.md](../docs/SPEC.md). Open tasks with acceptance
criteria: [todo.md](todo.md). Decisions already taken:
[docs/explanation/decisions.md](../docs/explanation/decisions.md).

The first plan (waybar and mako replacement, bar redesign, Tasks 1–27)
is done. Its task log is in git history: `git show d5f639d:tasks/todo.md`.

## Now: launcher

Status: **approved 2026-11-08** (replaces wofi; one look with the shell,
live light/dark). Requirements: [SPEC](../docs/SPEC.md#launcher).

The user will grow it with files and folders, projects and other
personal sources. So the first version is built around providers, with
applications as the first one.

### Layers

| Part | File | Knows |
|---|---|---|
| matching, ranking, usage decay, highlight, layout swap | `lib/launcher.js` | plain items; no QML |
| desktop entry → items, launch command | `lib/apps.js` | entry fields; no QML |
| open state, query, results, usage file, IPC `launcher` | `services/Launcher.qml` | the provider list |
| applications provider | `services/LauncherApps.qml` | `DesktopEntries`, `Niri.action` |
| the card, keys, mouse | `modules/Launcher.qml` | `Services.Launcher` only |

Provider contract (what a new source implements):
[architecture](../docs/explanation/architecture.md#the-launcher-and-its-providers).

### Next providers (not built)

- **Files and folders**: `search(query)` runs `fd` (or `plocate`) after a
  short pause in typing, cancels the previous run; a prefix (`/`, `~`)
  searches only them. Open with `xdg-open`; Enter on a folder could open
  it in the file manager, a modifier in a terminal there.
- **Projects**: git repos under `~/work` (a scan at start and on demand,
  not per keystroke); open in the editor or in a terminal there.
- **Personal commands**: a small list in `config.json` (title, command).

Each is one service, one entry in `Launcher.providers`, and a tab in
`Launcher.tabs` (Files, Projects) with its label. Decide then: a second
key (Ctrl+Enter) for an item's other action (open a folder in a
terminal); a per-query memory (the item picked for "f" ranks first for
"f").

## Earlier: settings window, then idle and lock

Status: **approved 2026-11-05**: dots changes, `swaylock/config`, the
`qshell-idle` unit, the gear left of Lock; idle defaults below.

The user wants a config file, a settings window with a button to open
it, and idle settings (lock, screen off, suspend, lock options) in it.
Task 32 (popups on the focused output) comes after.

### Rules for settings

| Kind | Where |
|---|---|
| Feature switches for the dev instance | `QSHELL_*` environment variables (`Features.qml`) |
| Look | `Theme.qml` (a restyle is a code change); the glass opacity is the one look setting in `config.json` |
| Quick toggles (light/dark, Do Not Disturb, wallpaper) | `$XDG_STATE_HOME/qshell/*.json` |
| Settings: changed in the settings window, or by hand | `$XDG_CONFIG_HOME/qshell/config.json` |

- Defaults stay in code; no file = today's behavior. The file is written
  only after the first change in the window.
- Parse and check in `lib/config.js`, with tests. A bad value is logged
  and replaced by its default, never a load failure. Unknown keys are
  kept when the window writes the file.
- Nothing from a config or state file goes to the root power helper.
- Hardware names that are right on this laptop (`BAT0`,
  `intel_backlight`, disks `/` and `/home`) stay in code.

### Config file

`$XDG_CONFIG_HOME/qshell/config.json`; `QSHELL_CONFIG=<path>` overrides
it (the dev instance must not change the real idle setup). Times in
minutes since the last input, 0 = never; one set on battery, one on AC.

```json
{
  "version": 1,
  "idle": {
    "battery": { "lockMinutes": 10, "screenOffMinutes": 10, "suspendMinutes": 40 },
    "ac": { "lockMinutes": 10, "screenOffMinutes": 10, "suspendMinutes": 0 },
    "lockBeforeSleep": true
  }
}
```

`Config.qml` (root singleton, like `Appearance.qml`): `FileView` with
`watchChanges` (hand edits apply at once; text read in `onLoaded`),
merged values as properties, `set(section, key, value)` writes the file
atomically, 300 ms after the last change.

### Idle: the shell writes a file, swayidle runs it

Rule kept from SPEC: idle timers must work when the shell is down. qshell
writes `$XDG_CONFIG_HOME/qshell/swayidle.conf` for `qshell-idle.service`
(`swayidle -w -C …`): `timeout` lines for lock, screen off (`niri msg
action power-off-monitors`, resume `power-on-monitors`), suspend;
`before-sleep` and `lock` run the lock command.

Changed 2026-11-05: the lock screen options (swaylock config) are gone;
the lock screen is qshell's own (`lock.qml`, `qshell-lock.service`,
swaylock only as the fallback). Why:
[decisions](../docs/explanation/decisions.md#the-lock-screen-is-a-separate-process).

- After writing `swayidle.conf`, qshell runs `systemctl --user restart
  qshell-idle.service`. With the shell down, swayidle keeps the last
  file.
- Suspend on idle runs the same action as the lid
  (`systemctl suspend-then-hibernate`, from `logind.conf.d/10-lid.conf`).
- Battery and AC: swayidle has no power-source condition, so a timeout
  that differs between the two runs its command only after a check of
  `/sys/class/power_supply/AC/online`; a timeout that is the same for
  both has no check. The check runs when the timeout fires, so a later
  timeout follows a plug or unplug made while already idle.
- `before-sleep` covers the lid, the Sleep button and `systemctl
  suspend`: today the laptop wakes unlocked.
- `contrib/systemd/qshell-idle.service`, installed by `make install`
  next to `qshell.service`, `WantedBy=niri.service`.
- The keep-awake tile (Task 30) uses `IdleInhibitor`: niri then sends no
  idle events, so swayidle does nothing. Changed 2026-11-16: it also
  holds a logind `handle-lid-switch` block inhibitor (`systemd-inhibit`,
  its command exits when the shell dies), so closing the lid does not
  suspend; a `sleep` blocker would not (`LidSwitchIgnoreInhibited`
  defaults to yes).

### Settings window

- `FloatingWindow` (a normal xdg window: focus, Escape, Alt-Tab), title
  "qshell settings", about 720 × 520, `Theme` panel colors. Created only
  while open (`LazyLoader`). A niri window rule makes it float.
- Left: a list of pages: "Lock and idle", "Clock" (added zones with a
  radio for the bar's zone and a delete button; "Add a time zone" opens a
  search dialog over tzdata's cities), "Thresholds".
- Rows: title, one-line description, control on the right (`Switch`,
  `Segmented` with minute presets Never/5/10/15/30/60). A value not in
  the presets (hand edit) shows as an extra segment.
- Changes apply at once; no Save button.
- Opens from a gear button in the control center and from IPC
  `qs -c qshell ipc call settings open|close|toggle`.

## Risks

| Risk | Impact | Mitigation |
|---|---|---|
| Quickshell is 0.x; an Arch update may break APIs | High | after each `quickshell` update: [how-to/upgrade-quickshell.md](../docs/how-to/upgrade-quickshell.md) (checks, smoke run, workarounds to re-check); tested version in [reference/dependencies.md](../docs/reference/dependencies.md). No fallback bar or notification daemon; niri key binds work without the shell |
| Shell crash removes bar, notifications, polkit agent | Medium | systemd `Restart=on-failure`; key binds, swaylock and swayidle stay outside the shell |
| A broken generated `swayidle.conf` leaves the session without auto-lock | Medium | generation in `lib/`, tested; check `systemctl --user is-active qshell-idle` after a change and show a failure on the settings page |
| Notification history leaks private text | Medium | folder mode 700 under `$XDG_STATE_HOME`; 200 entries; outside the repo |
| A broken generated `niri.kdl` makes niri reject its whole config | Medium | fixed text with numbers and hex colors only, in `lib/niritheme.js` with tests; written only when the text changes; `QSHELL_NIRI_THEME=0` in the dev instance |
| Every saved file goes live (the service loads from the repo) | Medium | risky changes in a scratch copy (`AGENTS.md`) |
| sysfs `thermal_zone*` and `hwmon*` numbers change between kernels | Low | pick sensors by `type`/`name`, not by number (`services/Temperature.qml`) |
