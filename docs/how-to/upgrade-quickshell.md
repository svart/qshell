# How to check a new Quickshell release

qshell works around many gaps in Quickshell 0.3.2 (tested version:
[Dependencies](../reference/dependencies.md#tested-with)). A new release
can break an API, and it can also make a workaround unnecessary. Use this
page after every `quickshell` update, and keep it true: when you add a
workaround, add a row here; when you remove one, delete its row.

## 1. Read what changed

- `pacman -Q quickshell qt6-base` gives the new versions.
- Read the release notes (<https://quickshell.org/changelog>, or the tags
  of <https://git.outfoxxed.me/quickshell/quickshell>). Note new types,
  renamed properties, and anything in the checklist below.
- The installed type info is the truth for what exists:
  `/usr/lib/qt6/qml/Quickshell/**/*.qmltypes`. For example
  `grep -n 'name: "FzyFinder"' -r /usr/lib/qt6/qml/Quickshell`.
- Type info can be wrong about runtime values (in 0.3.2 it says
  `DesktopEntry.keywords` is a `QString`; it is a list). To be sure,
  probe it: a throwaway `shell.qml` in a temporary folder that prints the
  value and calls `Qt.quit()`, run with `qs -p <file>`.

## 2. Run the checks

```sh
make check                      # unit tests and lint
systemctl --user restart qshell
journalctl --user -u qshell --since -1min | grep -E 'ERROR|WARN'
```

Then click through every surface once:
[User interface](../reference/ui.md) lists them. Test the lock screen only
in a nested niri:
[How to develop and test](develop-and-test.md#test-the-lock-screen-in-a-nested-niri).

## 3. Walk the checklist

For each row: check the condition in the new release. If it holds, make a
task in `tasks/todo.md` to remove or simplify the workaround. Do not
remove workarounds in the upgrade commit itself.

Then re-check the Quickshell and Qt entries in
[Third-party bugs](../reference/third-party-bugs.md#re-check): it has the
reproduction and the upstream status of each defect.

## 4. Record the new version

Bump the tested version in `README.md` ("Tested with"),
`docs/SPEC.md` (Target system) and
`docs/reference/dependencies.md` (Tested with).

## Checklist

### Already possible on 0.3.2, not done yet

| Workaround | Where | Change |
|---|---|---|
| default output device set with `pactl set-default-sink` | `services/Audio.qml` | `Pipewire.preferredDefaultAudioSink` is writable; the sink list still needs `pactl` for port availability (unplugged HDMI) unless `PwNode` shows it |

### Tooling and lint

| Workaround | Where | Check in the new release | If fixed |
|---|---|---|---|
| lint runs on a temporary copy with generated `qs` qmldir files | `scripts/lint.sh` | qmllint resolves `qs.*` on the repo (qmldir files on disk, or through `.qmlls.ini`) | lint the repo in place; drop the copy and the absolute paths |
| `--uncreatable-type disable` | `scripts/lint.sh`, SPEC Testing Strategy, dependencies.md | type info marks `PanelWindow` creatable | remove the flag and the two sentences |
| `qmllint disable` around `anchor.*` (`PopupAnchor`) | `components/Tooltip.qml`, `Dropdown.qml`, `Menu.qml` | lint passes without the pragmas | delete the pragmas |
| `qmllint disable` around `margins { … }` | `modules/NotificationPopups.qml`, `Osd.qml`, `NotificationCenter.qml` | same | same |
| `QsWindow.window` read as an untyped object | `components/Dropdown.qml`, `Menu.qml` | the attached `window` has a concrete type | type `barWindow`, drop the inline disables |
| models held in `var` (`values` unknown to lint) | `services/Media.qml`, `Battery.qml`, `Notifications.qml` (`tracked`) | `ObjectModel.values` in the type info | typed properties |
| Bluetooth and polkit types unresolved | `services/Bluetooth.qml`, `services/Polkit.qml` | `BluetoothAdapter`, `AuthFlow` resolve | typed properties, drop the pragmas |
| Qt: `/usr/bin/qml*` are Qt 5; Qt 6 qmllint exits 0 on warnings; `qmltestrunner` waits ~20 s on Wayland | `Makefile`, dependencies.md | a new Qt only | update `Makefile` and the notes |

### Windows and surfaces

| Workaround | Where | Check in the new release | If fixed |
|---|---|---|---|
| a notification click focuses the app's window from qshell: Quickshell sends no `ActivationToken`, so the app cannot raise itself | `services/Notifications.qml` (`activate`), `lib/notify.js` (`appWindow`) | `dbus-monitor` shows `ActivationToken` before `ActionInvoked` on a click | keep the focus (it also serves apps without a default action); see [notifications](../explanation/notifications.md#a-click-brings-the-app-to-the-front) |
| focused screen taken from niri's focused output | `components/FocusedPanelWindow.qml`, `services/Niri.qml` (`focusedScreen`) | a focused-screen property, or a niri module | use it |
| `shownOn` latch: a visible `PanelWindow` that changes `screen` gets a new surface | `components/FocusedPanelWindow.qml` | a mapped layer surface can move between outputs | bind `screen` directly |
| a full-screen transparent layer catches clicks outside | `modules/NotificationCenter.qml` (backdrop), `modules/Launcher.qml` (window covers the screen) | a compositor-neutral focus grab or "pressed outside" signal (only `HyprlandFocusGrab` exists) | drop the backdrop layers |
| `Menus` closes popups on presses on our own surfaces | `components/Menus.qml`, `Bar.qml`, `modules/Wallpaper.qml` | a popup or focus-grab option that also sees presses on the same client | keep only the one-open tracking |
| tooltips hidden while a menu grabs | `components/Tooltip.qml` (`Menus.current === null`) | popups created during a grab stack cleanly | drop the condition |
| submenu side estimated before the compositor places the menu | `components/Menu.qml`, `lib/menu.js` (`dropX`, `cascade`) | `PopupWindow` reports its final position or flip | use the real position |
| child popups closed by hand before their parent | `components/Menu.qml` (`dismiss`) | Quickshell closes children with the parent | simplify `dismiss` |
| focus set one tick after the surface shows (`Qt.callLater`) | `modules/PolkitDialog.qml`, `modules/Launcher.qml` | `forceActiveFocus()` works in `onVisibleChanged` | call it directly |
| `IdleInhibitor` parked on the bar window | `Bar.qml`, `services/KeepAwake.qml` | an inhibitor without a window | move it into `KeepAwake` |
| settings window matched by title (`FloatingWindow` has no app id) | `Theme.settingsTitle`, how-to/configure-niri.md | an `appId` on `FloatingWindow` | match the niri rule on app id |
| 200 ms wait before the lock process quits | `lock.qml` (`quitTimer`) | unlock is flushed before quit, or a signal says so | quit on that signal |
| lock readiness through a marker file and a poll | `lock.qml`, `contrib/systemd/qshell-lock.service` | sd_notify from QML (`Type=notify`) | `Type=notify`, drop the file and the poll |

### IPC, singletons and reload

| Workaround | Where | Check in the new release | If fixed |
|---|---|---|---|
| singletons with an `IpcHandler` touched from `shell.qml` so they exist at start | `shell.qml` (`settingsOpen`), AGENTS.md, develop-and-test.md | IPC handlers of singletons register without first use | drop the touch; keep lazy creation for optional features (they depend on it) |
| no IPC function named like a `qs ipc` subcommand (`show`) | `services/Osd.qml`, how-to/add-an-ipc-command.md | target functions apart from built-in subcommands | optional |
| hot reload cannot add a type: restart the service | AGENTS.md, develop-and-test.md, troubleshoot.md | reload picks up new files and inline components | remove the notes |
| saving only a `lib/*.js` file does not reload (seen 2026-11-08) | develop-and-test.md | a `.js` change reloads | remove the note |

### Files

| Workaround | Where | Check in the new release | If fixed |
|---|---|---|---|
| `FileView` reads are asynchronous: read in `onLoaded` | AGENTS.md, `services/Network.qml`, `services/Backlight.qml`, `spikes/fileview.qml` | a synchronous read | optional; simplify the chains |
| `watchChanges` re-armed after the first save | `Config.qml` | `FileView` watches a missing file, or re-arms by itself | delete the re-arm |
| "first load only" guards: `loaded` fires after our own writes | `services/Notifications.qml`, `services/Launcher.qml`, `services/Idle.qml` | writes do not emit `loaded` | simplify the guards |
| folders made with `install -d` (mode 700) | `Config.qml`, `services/Idle.qml`, `Notifications.qml`, `Launcher.qml`, `Wallpaper.qml` | `FileView` creates parent folders with a mode, or a mkdir API | drop the processes |
| `test -r`, `test -x` through a process | `services/Wallpaper.qml`, `services/PowerProfile.qml` | an exists/stat API | native check |
| `ls`, `grep` for sysfs globs; `ps` + `readlink` for processes | `services/CapsLock.qml`, `Temperature.qml`, `Agents.qml` | a directory listing or glob type (try `Qt.labs.folderlistmodel` too) | drop `sh`/`ls`/`grep`; `ps` stays without a process API |
| disk use from `df` | `services/Disk.qml`, `lib/disk.js` | a storage type (Qt has `QStorageInfo`) | replace `df` |

### System data

| Workaround | Where | Check in the new release | If fixed |
|---|---|---|---|
| niri through a raw socket and `niri msg action` | `services/Niri.qml`, `lib/niri.js` | a `Quickshell.Niri` module (as for Hyprland and i3) | keep the service's properties, replace its insides |
| network from `/proc`, `iw`, `ip monitor`; Wi-Fi through `busctl` | `services/Network.qml`, `Wifi.qml`, `lib/net.js`, `lib/iwd.js` | `Quickshell.Networking` with iwd, or a D-Bus client type | replace; events instead of polling |
| blueman as the pairing agent | `services/Bluetooth.qml`, `modules/Tray.qml`, `Features.qml` | a pairing agent in `Quickshell.Bluetooth` | own pairing dialog; drop blueman |
| light/dark through `gsettings` | `Appearance.qml` | a GSettings or portal settings API | replace the three `gsettings` calls |
| backlight through `udevadm monitor` and `brightnessctl` | `services/Backlight.qml` | a backlight, udev or logind API | drop both processes |
| Caps Lock from a sysfs LED, polled | `services/CapsLock.qml` | keyboard lock state in QML | replace the poll |
| charge limit read from sysfs | `services/Battery.qml` | `UPowerDevice` charge-threshold properties | read from UPower |
| session actions through `systemctl` | `services/Session.qml` | a logind API | optional |
| `SystemClock.date` can be undefined during reload | `services/Time.qml` (`?? new Date()`) | always valid | drop the fallback |
| UPower `PowerProfile` name clash | `services/Battery.qml` (`as UP`) | renamed or namespaced | optional |

### Settings

| Workaround | Where | Check in the new release | If fixed |
|---|---|---|---|
| reopen Settings after a scale change | [SettingsWindow.qml](../../modules/SettingsWindow.qml) | a visible `FloatingWindow` follows a change in its implicit size | remove the reopen step |

### Launcher

| Workaround | Where | Check in the new release | If fixed |
|---|---|---|---|
| apps started with `niri msg action spawn`, not `DesktopEntry.execute()` or `execDetached` (those stay in `qshell.service`'s cgroup, and a restart kills them) | `services/LauncherApps.qml`, SPEC Launcher | `execute()` or `execDetached` starts in its own `app-*.scope` | optional: start natively |
| terminal apps wrapped in `alacritty -e`; no file arguments | `services/LauncherApps.qml`, `lib/apps.js`, SPEC Known limits | `execute()` honours `Terminal=` and takes arguments | use it |
| own matching and usage ranking | `lib/launcher.js` | a fuzzy finder (`FzyFinder` was an open PR) or usage sorting in `DesktopEntries` | compare on real queries; keep ours unless it is better (ours has tiers, layout swap, usage) |
| the card only fades in, no zoom: a blur `Region { item }` follows the item's geometry, not a `scale` change, so a scaled card left an unblurred strip at its edges | `modules/Launcher.qml` (`appear`) | the region updates when the item's transform changes | a zoom-in may come back |
| items rebuilt 100 ms after the last change (`values` changes once per entry while scanning) | `services/LauncherApps.qml` | one change signal per scan | drop the timer |
| app icons loaded from a live file index | [`IconFiles`](../../services/IconFiles.qml), `lib/icons.js` | `iconPath` or `IconImage` picks a suitable raster size or SVG and resolves newly installed icons in the running process | verify both behaviors before replacing `IconFiles` |
| `Screen.devicePixelRatio` (Qt) instead of the screen's own: lint does not know `devicePixelRatio` on Quickshell's screen type | `modules/LauncherCard.qml` (`dpr`) | the type info has it | optional |
| `keywords`, `categories` copied with `Array.from` (type info says `QString`) | `lib/apps.js` | type info says a list | optional |

### Menus, icons and notifications

| Workaround | Where | Check in the new release | If fixed |
|---|---|---|---|
| tray menus drawn in QML | `components/Menu.qml`, `modules/Tray.qml`, `lib/menu.js` | platform menus follow a font and palette | optional; the own look may stay |
| symbolic icons recolored with `MultiEffect` | `components/Menu.qml`, `BluetoothDevices.qml`, `modules/Tray.qml`, `Osd.qml` | a color property on `IconImage` | drop the effects |
| icon theme fixed by `//@ pragma IconTheme Adwaita` | `shell.qml` | the default follows the system icon theme | remove the pragma |
| app icon lookups through `heuristicLookup` chains | `modules/Workspaces.qml`, `WindowMenu.qml`, `services/Notifications.qml` | a direct app id → entry lookup | shorten the chains |
| tray order may change on re-register | SPEC Known limits | stable `SystemTray.items` order | remove the limit |
| notifications copied (`snapshot`) because the object dies on dismiss | `lib/notify.js`, `components/NotificationCard.qml` | `Retainable` keeps a `Notification` through the exit animation | bind to the live object |
| kept notifications adopted after the history file is read | `lib/history.js` (`adopt`), `services/Notifications.qml` | kept notifications available at server start | simplify the timing |
| in-memory notification images are not saved | `lib/history.js`, SPEC Notifications | images as files | save them with the history |
