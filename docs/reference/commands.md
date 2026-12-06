# Commands

## make targets

Run from the repo root.

| Target | Does |
|---|---|
| `make build-gpu-monitor` | builds the in-process Intel i915 GPU engine sampler in `.build/gpu-monitor` |
| `make build-internet-ip` | builds the optional in-process QML plugin in `.build/internet-ip`; Cargo fetches the pinned `internet_ip_checker` source from GitHub |
| `make build-monitors` | builds the Rust `qshell-monitorsd` binary in `.build/monitors/release` |
| `make check-monitors` | checks Rust formatting, tests, and Clippy for the monitor backend |
| `make install-monitors` | stages the built monitor daemon and its user unit. Leaves service enablement to Settings |
| `make install` | links the repo to `~/.config/quickshell/qshell`, installs `qshell.service`, `qshell-idle.service`, `qshell-lock.service` and `qshell-lock-fallback.service` to `~/.local/share/systemd/user`, reloads systemd, enables `qshell-idle.service`; refuses to replace anything at the link path that is not its own link |
| `make uninstall` | disables and stops `qshell-idle.service`, removes the link and the units (disable `qshell.service` first) |
| `sudo make install-power-helper` | installs `/usr/local/bin/qshell-power-profile` and `/etc/polkit-1/rules.d/50-qshell-power-profile.rules` |
| `sudo make uninstall-power-helper` | removes both |
| `make run` | foreground preview with separate settings and with notifications, polkit, OSD, wallpaper, idle setup, launcher, niri theme export, and window placement off |
| `make run-full` | `qs -p .` with every feature; stops `qshell.service` while it runs, starts it on exit |
| `make test` | `qmltestrunner -input tests`, offscreen |
| `make lint` | `scripts/lint.sh` with Qt 6 `qmllint`, `--max-warnings 0` |
| `make check` | `test` + `lint` |
| `make fmt` | `qmlformat -i` over every `.qml` file |

Variables: `QT_BIN` (default `/usr/lib/qt6/bin`), `CONFIG_HOME`,
`DATADIR`, `SYSTEMDUSERUNITDIR`.

The monitor daemon's `--status` reads live outputs and lists matching profiles.
`--service-status` reads the running daemon over its control socket.
`--once --dry-run` prints the automatic apply plan without writing to niri.
`--config PATH` overrides the profile file.

## IPC

Call: `qs -c qshell ipc call <target> <function> [arg]`.
List what a running shell offers: `qs -c qshell ipc show`.
For a `make run` instance use `qs -p <repo> ipc …`.

| Target | Function | Effect | Defined in |
|---|---|---|---|
| `notifications` | `toggle`, `open`, `close` | the notification center | `services/Notifications.qml` |
| | `clear` | dismiss every notification | |
| | `toggleDnd` | Do Not Disturb on/off | |
| `osd` | `volume`, `brightness`, `mic` | show the OSD for that value | `services/Osd.qml` |
| `appearance` | `setMode <dark\|light>` | set the system color scheme (`prefer-dark` / `default`); other values are ignored | `Appearance.qml` |
| | `toggle` | switch between dark and light | |
| `wallpaper` | `set <path>` | check, apply and save an absolute or `~/` path; a successful selection turns off Earth mode | `services/Wallpaper.qml` |
| | `get` | return the selected static image path | |
| `media` | `playPause`, `next`, `previous` | act on the player the Control Center shows (playing, else paused with a track); returns false if there is none or it cannot | `services/Media.qml` |
| `keepawake` | `toggle`, `get` | Keep Awake on/off (returns the new state) | `services/KeepAwake.qml` |
| `settings` | `open`, `close`, `toggle`, `page <key>` | the settings window, with page keys such as `battery` and `system-monitor` | `services/Settings.qml` |
| | `page <idle\|clock\|thresholds\|appearance\|widgets\|window-placement\|wallpaper>` | open the window on that page (an unknown one: where it was; `wallpaper` only with the wallpaper feature on) | |
| `powerprofile` | `refresh` | re-read the platform profile now | `services/PowerProfile.qml` |
| `launcher` | `toggle`, `open`, `close` | the launcher on the focused screen. Opening starts on All with an empty query. | [`services/Launcher.qml`](../../services/Launcher.qml) |
| | `search <text>` | open All with this query and return up to 10 immediately available results as tab-separated kind, title, and subtitle. Files arrive asynchronously in the launcher. | |
| | `tab <all\|apps\|actions\|commands\|files>` | show the selected tab | |
| | `view <list\|grid>` | show the results as a list or as icons; saved; other values are ignored | |

Targets exist only while their feature is on (for example, no
`notifications` with `QSHELL_NOTIFICATIONS=0`).

## Service and logs

```sh
systemctl --user enable --now qshell.service
systemctl --user restart qshell.service
journalctl --user -u qshell -f
```
