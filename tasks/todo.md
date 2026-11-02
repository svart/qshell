# Tasks: qshell

Spec: [docs/SPEC.md](../docs/SPEC.md). Plan: [plan.md](plan.md).
Every task also meets the standing bar: `make test` and `make lint` clean,
behavior checked on the laptop, docs updated when behavior changes.

## Phase 0: Foundation and spikes

- [x] **Task 1: Skeleton bar, theme, and test harness** (M) — done 2026-11-02
  - Acceptance:
    - [x] `qs -p .` shows a top bar on every output with the waybar
      background, height, font, and exclusive zone; hot reload works.
    - [x] `Theme.qml` singleton; `BarText` and `Separator` components;
      `import qs` / `import qs.components` work in Quickshell 0.3.2.
    - [x] `make test` runs `tests/tst_format.qml` (passes; a failing test
      gives exit 2); `make lint`, `make fmt`, `make check` work.
    - [x] Spike (`spikes/fileview.qml`): FileView reads `/proc/meminfo`,
      `/proc/stat`, backlight and `platform_profile` sysfs files.
      **`reload()` is asynchronous**: `text()` right after it returns the
      old contents; read in `onLoaded`.
  - Also found: `/usr/bin/qmllint` and `/usr/bin/qmlformat` are Qt 5 and
    check nothing; lint needs generated qmldirs and absolute paths (see
    SPEC tooling notes, `scripts/lint.sh`).
  - Files: `shell.qml`, `Bar.qml`, `Theme.qml`, `components/BarText.qml`,
    `components/Separator.qml`, `lib/format.js`, `tests/tst_format.qml`,
    `Makefile`, `scripts/lint.sh`, `.gitignore`, `spikes/fileview.qml`

- [x] **Task 2: Clock with tooltip popup, calendar, and time zones** (M) — done 2026-11-02
  - Acceptance:
    - [x] Bar text `ddd yyyy-MM-dd HH:mm t`, updates on the minute (`SystemClock`).
    - [x] Popup under the module (`components/Tooltip.qml`, 500 ms delay):
      month header, 2-letter weekdays from the locale (Sunday first for
      en_US, as waybar), week numbers, today/weekday/week colors, then
      MSK/CST times. Checked by screenshot with the tooltip forced open.
    - [x] Hover shows/hides it with the delay; click opens `gnome-calendar`
      (checked by user).
    - [x] `lib/calendar.js`, `lib/tz.js` tested against `date`/`cal`;
      tests pass with TZ=Europe/Berlin, UTC, America/New_York, Asia/Tokyo.
  - Parity notes (from waybar 0.15.0 `clock.cpp`): `{tz_list}` skips the
    local zone; week numbers use the config's `%W` (Monday-based) even
    though rows start on Sunday, and the first row is numbered by the 1st of
    the month. Copied as is.
  - Files: `services/Time.qml`, `modules/Clock.qml`, `components/Tooltip.qml`,
    `components/CalendarGrid.qml`, `components/ThemedText.qml`,
    `lib/calendar.js`, `lib/tz.js`, `tests/tst_calendar.qml`, `tests/tst_tz.qml`

- [x] **Task 3: Tray with menus** (S) — done 2026-11-02
  - Acceptance:
    - [x] Active items show with 16px icons, spacing 10; passive items
      hidden (waybar defaults). Symbolic icons drawn in the text color
      like GTK; icon theme Adwaita via `//@ pragma IconTheme`.
    - [x] Left click activates (menu for menu-only items), right click opens
      the item's menu, middle click secondary-activates, scroll forwarded
      (waybar 0.15.0 `sni/item.cpp`). Checked by user (Wayland refuses a
      menu popup opened without input, so it cannot be forced in a test).
    - [x] Tooltip: tooltip title (bold when a description follows) or item
      title; plain text only.
  - Menus: first version used Qt platform menus (`display()`, needs
    `//@ pragma UseQApplication`); their font is Qt's 9pt default and
    `QT_FONT_DPI` is ignored on Wayland. Replaced by `components/Menu.qml`:
    a `PopupWindow` with `grabFocus` (compositor closes it on outside
    click), `QsMenuOpener` entries, Theme font/colors (Adwaita light, 18px
    JetBrainsMono like waybar), check/radio glyphs, cascading submenus
    (Clash Verge, Todoist use them), repeated separators collapsed
    (`lib/menu.js`). Look checked by screenshot with the grab disabled.
  - Closing (bug found by user): the compositor only ends a popup grab on
    a click on *another* client, so clicks on our own bar left the menu
    open, and a second menu stacked on the first. `components/Menus.qml`
    keeps one open menu across all bars; a press watcher in `Bar.qml`
    closes it on any press and lets the press continue (one click on
    another icon switches menus; a click on the same icon toggles).
    Tooltips stay hidden while a menu is open.
  - Item order differs from waybar while waybar owns
    `org.kde.StatusNotifierWatcher`; re-check order in Task 11.
  - Files: `modules/Tray.qml`, `components/Menu.qml`, `lib/scroll.js`,
    `lib/menu.js`, `components/Menus.qml`, `tests/tst_scroll.qml`, `tests/tst_menu.qml`,
    `shell.qml`, `Bar.qml`, `Theme.qml`, `Makefile` (tests run offscreen)

### Checkpoint A
- [x] Tests and lint clean; tooltip and tray menu reliable on niri
- [x] Review with user before continuing (2026-11-02: "works, move on")

## Phase 1: Waybar parity

- [x] **Task 4: Taskbar** (S) — done 2026-11-02
  - Acceptance:
    - [x] One 28px icon per window on this bar's screen (`ToplevelManager`,
      waybar "all-outputs": false), spacing 3 + ~9px GTK button padding;
      icon via `DesktopEntries.heuristicLookup`, fallback
      `application-x-executable`. Checked by screenshot next to waybar.
    - [x] Tooltip = title; left click focuses; middle click closes; hover
      highlight (checked by user).
  - Known difference: on start, niri announces existing windows in its own
    order, so after a qshell restart the order can differ from opening
    order (waybar has the same problem after a restart). Fix if it
    matters: sort by niri window id via `services/Niri.qml`.
  - Files: `modules/Taskbar.qml`, `lib/screens.js`, `tests/tst_screens.qml`,
    `Bar.qml`, `Theme.qml`

- [x] **Task 5: niri service and Language** (M) — done 2026-11-02
  - Acceptance:
    - [x] `services/Niri.qml`: one `Socket` on `$NIRI_SOCKET`, sends
      `"EventStream"`, events reduced by `lib/niri.js` (tested), reconnects
      after 1 s if the socket drops.
    - [x] Language shows `en`/`ru` from the XKB registry (`services/Xkb.qml`,
      `lib/xkb.js`, tested; variants inherit the layout's short name), min
      width 35px + padding, centered. Switched live with
      `niri msg action switch-layout next` (screenshot), then restored.
  - Waybar parity (0.15.0 `niri/language.cpp`): no tooltip, no clicks.
    Difference: an unknown layout shows its full name; waybar shows "".
  - Files: `services/Niri.qml`, `services/Xkb.qml`, `modules/Language.qml`,
    `lib/niri.js`, `lib/xkb.js`, `tests/tst_niri.qml`, `tests/tst_xkb.qml`

- [ ] **Task 6: Audio and Backlight** (M)
  - Acceptance:
    - Audio via `Pipewire.defaultAudioSink`: icon levels, headphone and
      Bluetooth variants, muted icon; scroll step equals waybar's; click
      opens `pavucontrol`.
    - Backlight reads sysfs, 10-step icon + %; scroll runs `brightnessctl`
      with waybar's step; reflects key presses within ~1s.
  - Verify: change volume/brightness by keys, scroll, and pavucontrol;
    plug headphones and a BT headset if available.
  - Files: `modules/Audio.qml`, `services/Backlight.qml`,
    `modules/Backlight.qml`, `lib/icons.js`, `tests/tst_icons.qml`
  - Depends on: 1

- [ ] **Task 7: Battery and Power profile** (M)
  - Acceptance:
    - Battery via `UPower`: 5-step icon, `N% - XhYm`, charging and full
      variants; blink white ≤20%, red ≤10% when not charging.
    - Power profile from sysfs every 10s; icon and colors as spec;
      `IpcHandler` target `powerprofile` with `refresh()`.
  - Verify: `make test` (time formatting); unplug/plug AC;
    `power performance` + `qs -p . ipc call powerprofile refresh`.
  - Files: `modules/Battery.qml`, `services/PowerProfile.qml`,
    `modules/PowerProfile.qml`, `lib/format.js`, `tests/tst_format.qml`
  - Depends on: 1

- [ ] **Task 8: CPU, Memory, Temperature** (M)
  - Acceptance: CPU % from `/proc/stat` deltas; memory % and GiB tooltip
    from `/proc/meminfo`; temperature from `thermal_zone0`, red ≥75°C;
    intervals match waybar.
  - Verify: `make test` (parsers with fixtures); compare values with waybar
    under load (`stress` or a build).
  - Files: `services/Cpu.qml`, `services/Memory.qml`,
    `services/Temperature.qml`, `modules/{Cpu,Memory,Temperature}.qml`,
    `lib/proc.js`, `tests/tst_proc.qml`
  - Depends on: 1

- [ ] **Task 9: Disk and Network** (M)
  - Acceptance:
    - Disk `/home` via `df -B1 --output=used,size /home` every 60s;
      tooltip and 80/90% colors.
    - Network: SSID and signal from `iw dev wlan0 link`, up/down rates from
      `/sys/class/net/<if>/statistics`; wifi/eth/disconnected formats;
      tooltip; click opens `iwgtk`; 20s refresh.
  - Verify: `make test` (`df`/`iw` parsers); toggle Wi-Fi off/on; download
    something and compare rates with waybar.
  - Files: `services/Disk.qml`, `services/Network.qml`,
    `modules/{Disk,Network}.qml`, `lib/net.js`, `tests/tst_net.qml`
  - Depends on: 1

- [ ] **Task 10: Parity pass against waybar** (S)
  - Acceptance: every row of the spec parity table checked side by side;
    differences fixed or written down as accepted in the spec.
  - Verify: checklist in this task filled in.
  - Files: `modules/*`, `Theme.qml`, `docs/SPEC.md`
  - Depends on: 2–9

### Checkpoint B
- [ ] Parity table complete; review with user

## Phase 2: Cutover

- [ ] **Task 11: Service, install, dots integration** (S)
  - Acceptance:
    - Tray item order matches waybar once qshell owns the SNI watcher.
    - `contrib/qshell.service` (`ExecStart=/usr/bin/qs -c qshell`,
      `PartOf=graphical-session.target`, `Restart=on-failure`);
      `make install` / `make uninstall`.
    - README: install, run, dev loop, tested Quickshell version.
    - Dots (after user approval): `niri.service.wants/qshell.service`
      replaces `waybar.service`; `power.fish` calls the IPC refresh;
      waybar config kept for rollback.
  - Verify: reboot or relogin; bar starts; `systemctl --user status qshell`.
  - Files: `contrib/qshell.service`, `Makefile`, `README.md`; in dots:
    the wants link, `.config/fish/functions/power.fish`
  - Depends on: 10

### Checkpoint C
- [ ] 3 days daily use without manual restarts
- [ ] Ask user before removing waybar config and `powerprofile.sh` from dots

## Phase 3: Notifications

- [ ] **Task 12: Notification server and popups** (M)
  - Acceptance: `NotificationServer` with actions, images, inline reply
    and body markup enabled; popups top right with app icon, summary,
    body, action buttons, inline reply field; click runs default action;
    normal times out, critical stays; `keepOnReload` so hot reload keeps
    them. Runs on a test D-Bus name or with mako stopped during dev.
  - Verify: `notify-send` with urgencies and actions
    (`notify-send -A yes=Yes -A no=No`); a Telegram message: reply inline.
  - Files: `services/Notifications.qml`, `components/NotificationCard.qml`,
    `modules/NotificationPopups.qml`, `shell.qml`
  - Depends on: 11

- [ ] **Task 13: Notification center and bar badge** (M)
  - Acceptance: panel from the bar badge and `IpcHandler` (`Mod+N` in
    niri calls `qs -c qshell ipc call notifications toggle`); grouped by
    app; dismiss one/group/all; DND toggle (popups suppressed, still
    stored); badge shows unread count and DND.
  - Verify: send 10 notifications from 3 apps; exercise every control.
  - Files: `modules/NotificationCenter.qml`, `modules/NotificationBadge.qml`,
    `services/Notifications.qml`
  - Depends on: 12

- [ ] **Task 14: Persistent history** (S)
  - Acceptance: history saved to `~/.local/state/qshell/notifications.json`
    (mode 0600, capped, e.g. 200 entries) via `FileView`/`JsonAdapter`;
    restored on start as read-only entries; tests for the
    serialize/trim logic.
  - Verify: `make test`; send, restart the service, entries still there.
  - Files: `services/Notifications.qml`, `lib/history.js`,
    `tests/tst_history.qml`
  - Depends on: 13

- [ ] **Task 15: Cut over from mako** (XS)
  - Acceptance (after user approval): dots wants link for `mako.service`
    removed, mako disabled; `Mod+N` / `Mod+Shift+N` binds added in niri
    config; qshell owns `org.freedesktop.Notifications` after login.
  - Verify: `busctl --user status org.freedesktop.Notifications` shows qs.
  - Files (dots): `.config/systemd/user/niri.service.wants/mako.service`,
    `.config/niri/config.kdl`
  - Depends on: 14

### Checkpoint D
- [ ] All v2 success criteria in the spec met; review with user
