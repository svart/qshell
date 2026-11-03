# Implementation Plan: qshell

Status: **approved 2026-11-02**. Spec: [docs/SPEC.md](../docs/SPEC.md).
Tasks with acceptance criteria: [todo.md](todo.md).

## Overview

Build a Quickshell bar that reaches parity with the current waybar, cut
over to it, then add notifications to replace mako. Risky pieces (popups,
tray menus, niri IPC, test harness) come first so a dead end shows up on
day one, not day four.

## Effort estimate

"Day" = one focused day of agent-assisted work, including your review and
visual tuning on the laptop. Visual tuning has no natural end, so the upper
bounds assume you stop at "close to waybar".

| Phase | Tasks | Size (QML/JS, incl. tests) | Effort |
|---|---|---|---|
| 0. Foundation and spikes | 1–3 | ~400 lines | 0.5–1 day |
| 1. Waybar parity | 4–10 | ~1,200–1,600 lines | 2–3 days |
| 2. Cutover | 11 | config only | 0.5 day + 3 days daily use |
| 3. Notifications | 12–15 | ~800–1,200 lines | 1.5–2.5 days |
| **Total to replace waybar + mako** | | **~2.5–3k lines** | **~5–7 days** |
| Later: polkit agent, OSD, bluetooth, ... | — | 150–600 lines each | 0.5–1 day each |

Main unknowns that could move the estimate: tray menu behavior on niri,
icon lookup for odd app IDs (Electron, Flatpak), and whether `FileView`
reads `/proc` and sysfs files reliably. Tasks 1–3 check exactly these.

## Architecture Decisions

- **Services/modules split.** `services/` are data singletons, `modules/`
  are visuals, `Theme.qml` holds every look constant. A restyle touches
  `modules/` + `Theme.qml` only.
- **Pure logic in `lib/*.js`.** Parsing and formatting are plain JS
  libraries tested with `qmltestrunner`, no compositor needed.
- **Native first, by measured gain** (table in the spec): UPower, PipeWire,
  SystemTray, ToplevelManager, niri socket, FileView. External processes
  only for `df`, `iw`, `brightnessctl`.
- **niri IPC through one `Niri` service** that holds a `Socket` on
  `$NIRI_SOCKET` with an `EventStream` request. Only the keyboard layout is
  used in v1; workspaces and windows come from the same stream later.
- **Time zones through fixed offsets.** QML's JS engine has no `Intl`
  (checked: `typeof Intl === "undefined"`, `toLocaleString` ignores
  `timeZone`). Moscow and Shanghai have no DST, so constants are exact.
- **Power profile:** sysfs does not raise inotify events, so poll every 1s
  and add `IpcHandler { target: "powerprofile" }`; `power.fish` calls
  `qs -c qshell ipc call powerprofile refresh`.
- **Keybind actions stay in niri.** Volume, brightness and lock keys keep
  spawning tools directly, so they work when the shell is down.
- **Install:** `make install` symlinks the repo to
  `~/.config/quickshell/qshell` and installs `contrib/qshell.service`
  (`PartOf=graphical-session.target`). The dots repo only swaps the
  `niri.service.wants` link.
- **Development next to waybar:** `qs -p .` runs a second bar while waybar
  keeps running, for side-by-side comparison.

## Task List

### Phase 0: Foundation and spikes
- [x] Task 1: Skeleton bar, theme, and test harness
- [x] Task 2: Clock with tooltip popup, calendar, and time zones
- [x] Task 3: Tray with menus

### Checkpoint A
- [x] `make test`, `make lint` clean; bar runs on all outputs
- [x] Tooltip and tray menu work on niri; review with user

### Phase 1: Waybar parity
- [x] Task 4: Taskbar
- [x] Task 5: niri service and Language
- [x] Task 6: Audio and Backlight
- [x] Task 7: Battery and Power profile
- [x] Task 8: CPU, Memory, Temperature
- [x] Task 9: Disk and Network
- [x] Task 10: Parity pass against waybar

### Checkpoint B
- [x] Every row of the spec parity table checked side by side
- [ ] Review with user

### Phase 2: Cutover
- [x] Task 11: Service, install, dots integration

### Checkpoint C
- [x] Daily driver; waybar removed (config and package) on 2026-11-02 at the user's request

### Phase 3: Notifications
- [x] Task 12: Notification server and popups
- [x] Task 13: Notification center and bar badge
- [x] Task 14: Persistent history
- [x] Task 15: Cut over from mako

### Checkpoint D
- [x] All v2 success criteria in the spec; mako removed (config and package) on 2026-11-02

### Phase 4: Later candidates
- [x] Task 16: Polkit authentication agent
- [x] Task 17: Volume, brightness and microphone OSD
- [x] Task 18: Bluetooth popup
- [x] Task 19: Wallpaper

### Phase 5: Bar redesign
- [x] Task 20: New bar shell and workspaces
- [x] Task 21: Calendar dropdown
- [x] Task 22: Control center
- [x] Task 23: System activity and window menu
- [x] Task 24: Polish and cutover
- [x] Task 25: Full charge from the control center

## Risks and Mitigations

| Risk | Impact | Mitigation |
|---|---|---|
| Quickshell is 0.x; Arch updates may break APIs | High | `make lint` + smoke run after each `quickshell` update; note the tested version in README. Since 2026-11-02 there is no fallback bar or notification daemon (waybar, mako removed); niri keybinds keep working without the shell |
| Tray menus or popups misplace or fail on niri | Resolved | Tasks 2–3: own QML menus with grabbing popups; bar closes menus itself |
| App icon not found for some app IDs | Medium | `DesktopEntries.heuristicLookup`, then a fallback icon; test with Telegram, Discord, Chromium, Firefox |
| `FileView` and `/proc`/sysfs (size 0 files, no inotify) | Resolved | Task 1: works; `reload()` is async, read in `onLoaded` |
| Fonts render differently in Qt than in GTK | Low | Accept small drift (spec open question 3) |
| Notification history leaks private text | Medium | History folder mode 700 under `$XDG_STATE_HOME`; 200-entry cap; outside the repo |
| Shell crash removes bar and notifications | Medium | systemd `Restart=on-failure`; keybinds stay in niri |

## Open Questions

Resolved; see [explanation/decisions.md](../docs/explanation/decisions.md).
