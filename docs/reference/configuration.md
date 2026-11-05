# Configuration and files

qshell has no config file. Behavior is set by environment variables,
`Theme.qml`, and IPC.

## Environment variables

Read once at start (`Features.qml`). Every feature is on unless its
variable is `0`.

| Variable | Turns off | Notes |
|---|---|---|
| `QSHELL_NOTIFICATIONS` | notification daemon, popups, center, bell, DND tile | `make run` sets `0` |
| `QSHELL_POLKIT` | polkit agent and dialog | `make run` sets `0` |
| `QSHELL_OSD` | on-screen display | `make run` sets `0` |
| `QSHELL_WALLPAPER` | wallpaper and backdrop | `make run` sets `0` |
| `QSHELL_WALLPAPER_BACKDROP` | the blurred overview backdrop only | needs the niri layer rule when on |
| `QSHELL_BLUETOOTH` | Bluetooth in the status button and control center; blueman's tray icon shows again | — |

Also read: `NIRI_SOCKET` (set by niri; required), `XDG_STATE_HOME`
(default `~/.local/state`), `HOME`.

## State files

In `$XDG_STATE_HOME/qshell/`, folder mode 700. Outside the repo.

| File | Holds | Written by |
|---|---|---|
| `notifications.json` | the newest 200 notifications, unread flags, Do Not Disturb | `services/Notifications.qml`, 500 ms after a change, atomic |
| `wallpaper.json` | the path set over IPC | `services/Wallpaper.qml`, atomic |
| `appearance.json` | dark, light or auto, set from the tile or IPC | `Appearance.qml`, atomic |

Delete `wallpaper.json` to go back to `Theme.wallpaper`, and
`appearance.json` to go back to dark. `make run` uses the same folder, so
a mode set in the dev instance is saved too.

## Installed files

| Path | From | Installed by |
|---|---|---|
| `~/.config/quickshell/qshell` → repo | symlink | `make install` |
| `~/.local/share/systemd/user/qshell.service` | `contrib/systemd/qshell.service` | `make install` |
| `/usr/local/bin/qshell-power-profile` | `contrib/polkit/qshell-power-profile` | `sudo make install-power-helper` |
| `/etc/polkit-1/rules.d/50-qshell-power-profile.rules` | `contrib/polkit/` | `sudo make install-power-helper` |

The service: `ExecStart=/usr/bin/qs -c qshell`, `Restart=on-failure`,
`PartOf=graphical-session.target`, `WantedBy=niri.service`.

The power helper accepts only `low-power`, `balanced`, `performance`,
`fullcharge`, `setcharge`, and refuses `performance` and `fullcharge` on
battery. The polkit rule lets local, active members of `wheel` run it
through `pkexec` without a password.

## Layer namespaces

For niri `layer-rule` matches.

| Namespace | Surface |
|---|---|
| `qshell-bar` | the bar |
| `qshell-notifications` | notification popups |
| `qshell-notification-center` | the center sheet |
| `qshell-notification-center-backdrop` | transparent layer that catches clicks outside the center |
| `qshell-osd` | OSD |
| `qshell-polkit` | polkit dialog |
| `qshell-wallpaper` | wallpaper |
| `qshell-backdrop` | blurred wallpaper for the overview backdrop |

## Theme settings

`Theme.qml` is a singleton of read-only constants, grouped by area:
tray, menus, tooltips, palette (accent, glass, text, warning, critical),
bar, dropdowns, swipe, notifications, notification center, polkit, OSD,
wallpaper (default image, backdrop blur and dim), popup timeouts. Colors
switch on `Appearance.dark`. See
[How to change the look](../how-to/change-the-look.md).

Fixed in code, not in `Theme.qml`: the extra time zones
(`services/Time.qml`, `lib/tz.js`), the temperature threshold
(`services/Temperature.qml`), the disk thresholds
(`services/Disk.qml`), the battery thresholds (`services/Battery.qml`), the window-menu shortcut labels
(`modules/WindowMenu.qml`).
