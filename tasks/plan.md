# Plan: qshell

Spec: [docs/SPEC.md](../docs/SPEC.md). Open tasks with acceptance
criteria: [todo.md](todo.md). Decisions already taken:
[docs/explanation/decisions.md](../docs/explanation/decisions.md).

The first plan (waybar and mako replacement, bar redesign, Tasks 1–27)
is done. Its task log is in git history: `git show d5f639d:tasks/todo.md`.

## Now: fit this laptop, then a small config file

Fix what is wrong or missing on this machine first (sensor, battery
warning, idle, outputs). Then add a user config file with a few keys.

### Rules for settings

Add a setting only when the value changes over time or has no single
right answer. One place per kind:

| Kind | Where |
|---|---|
| Feature switches for the dev instance | `QSHELL_*` environment variables (`Features.qml`) |
| Look | `Theme.qml` (a restyle is a code change) |
| Changed from the UI or IPC | `$XDG_STATE_HOME/qshell/*.json` (wallpaper, notifications, appearance) |
| Edited by hand, rare | `~/.config/qshell/config.json` (Task 33) |

- Defaults stay in code; no file = today's behavior.
- Parse and check in `lib/`, with tests. A bad key is ignored and logged,
  never a load failure.
- No settings UI until there are more than about 10 keys.
- Nothing from a config or state file goes to the root power helper. Its
  fixed commands are what keeps it safe.
- Hardware names that are right on this laptop (`BAT0`,
  `intel_backlight`, disks `/` and `/home`) stay in code.

## Risks

| Risk | Impact | Mitigation |
|---|---|---|
| Quickshell is 0.x; an Arch update may break APIs | High | `make check` and a smoke run after each `quickshell` update; tested version in [reference/dependencies.md](../docs/reference/dependencies.md). No fallback bar or notification daemon; niri key binds work without the shell |
| Shell crash removes bar, notifications, polkit agent | Medium | systemd `Restart=on-failure`; key binds and swaylock stay in niri |
| Notification history leaks private text | Medium | folder mode 700 under `$XDG_STATE_HOME`; 200 entries; outside the repo |
| Every saved file goes live (the service loads from the repo) | Medium | risky changes in a scratch copy (`AGENTS.md`) |
| sysfs `thermal_zone*` and `hwmon*` numbers change between kernels | Low | pick sensors by `type`/`name`, not by number (`services/Temperature.qml`) |
