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

- [x] **Task 6: Audio and Backlight** (M) — done 2026-11-02
  - Acceptance:
    - [x] Audio via `Pipewire.defaultAudioSink` (tracked): waybar formats
      verbatim in `Theme.audioFormats`; icon by port key (headphone,
      speaker, hdmi, ... matched in waybar's order against sink name + form
      factor; UCM makes each port its own sink) and level (waybar integer
      `getIcon`); Bluetooth prefix for `bluez`/`a2dp` sinks; muted icon
      (also for Bluetooth, as waybar). Tooltip = sink description.
      Muted state matches waybar (screenshot).
    - [x] Scroll ±1% (max 100%) (checked by user); click opens `pavucontrol`.
    - [x] Backlight from sysfs, re-read on every udev "change" event
      (`udevadm monitor --udev --subsystem-match=backlight`, the events
      waybar uses via libudev). First version polled every 500 ms: user saw
      lag and skipped steps on quick key presses. Measured after the fix:
      5 steps 60 ms apart all shown, 2–11 ms after each write. Hidden until
      both sysfs files are read (startup briefly showed 0%).
      10 icons, percent rounded as waybar; tooltip repeats the label.
    - [x] Scroll ±1% via `brightnessctl -n` (checked by user). Difference:
      `-n` keeps brightness ≥ 1; waybar can reach 0 (panel off).
  - Modules import services as `qs.services as Services` (a module and its
    service share names).
  - Files: `services/Audio.qml`, `services/Backlight.qml`,
    `modules/Audio.qml`, `modules/Backlight.qml`, `lib/audio.js`,
    `lib/format.js`, `tests/tst_audio.qml`, `tests/tst_format.qml`

- [x] **Task 7: Battery and Power profile** (M) — done 2026-11-02
  - Acceptance:
    - [x] Battery from `UPower.displayDevice` (event-driven): waybar status
      rules (Charging at 100% = Full; Discharging/Not charging on AC =
      Plugged; UPower PendingCharge = "Not charging"), format lookup
      format-<status>-<state> → format-<status> → format-<state> →
      format, `{H}h{M}m`, empty time keeps " - " (as waybar), tooltip
      "Empty in"/"Full in"/status. 25 tests.
    - [x] Blink white ≤20%, red ≤10% when not charging (frames checked with
      blinking forced on in a scratch copy).
    - [x] Power profile from sysfs every 1 s (first 10 s like waybar's
      interval: user found switching slow, since power.fish only signals
      waybar); icons from powerprofile.sh,
      colors from style.css; tooltip `Power profile: X`;
      `qs ipc call powerprofile refresh` works.
    - [x] User check: unplug/plug AC; `power performance` then refresh.
  - Difference: time estimates are UPower's (smoothed), e.g. 0h17m where
    waybar shows 0h16m.
  - Files: `services/Battery.qml`, `services/PowerProfile.qml`,
    `modules/Battery.qml`, `modules/PowerProfile.qml`, `lib/battery.js`,
    `tests/tst_battery.qml`

- [x] **Task 8: CPU, Memory, Temperature** (M) — done 2026-11-02
  - Acceptance:
    - [x] CPU % from `/proc/stat` deltas as waybar (idle = idle + iowait,
      total = all fields, truncated; first value since boot), every 10 s;
      tooltip `Total: x%` + `CoreN: y%`.
    - [x] Memory: used = MemTotal - MemAvailable, percent truncated, GiB in
      0.01 steps; tooltip `used/totalGiB used` (1 decimal); every 30 s.
    - [x] Temperature from `thermal_zone0`, rounded; red at ≥ 75 °C;
      tooltip repeats the value; every 10 s.
    - [x] Values checked by log against `free`, `/proc/stat`, the thermal
      file (screen was locked, so no screenshot): memory 26% / 8.36 GiB vs
      free 26% / 8.32 GiB; temperature 43; CPU 1% vs 0% independent.
    - [x] Visual check next to waybar (user).
  - Files: `services/{Cpu,Memory,Temperature}.qml`,
    `modules/{Cpu,Memory,Temperature}.qml`, `lib/proc.js`, `tests/tst_proc.qml`

- [x] **Task 9: Disk and Network** (M) — done 2026-11-02
  - Acceptance:
    - [x] Disk `/home` via `df -B1 --output=size,used` every 60 s; percent
      = used * 100 / size truncated (waybar statvfs math; df's own Use%
      differs); tooltip `411.2GiB/637.6GiB used` (waybar pow_format);
      yellow ≥ 80%, red ≥ 90%.
    - [x] Network: default-route interface from `/proc/net/route` (lowest
      metric), signal from `/proc/net/wireless` (waybar dBm→% formula),
      SSID from `iw dev <if> link`, rates from `/proc/net/dev` averaged
      over 20 s; wifi/eth/disconnected formats and tooltips; click opens
      `iwgtk`. Changes show at once via `ip monitor route link` (waybar
      uses netlink events). Hidden until the first full read (startup
      flickered disconnected → eth → wifi).
    - [x] Checked by log: `Huawei-Guest (93%)`, up 11.1 kb/s vs kernel
      11.3 kb/s, disk `64%` `411.2GiB/637.6GiB used`.
    - [x] Visual check, click opens iwgtk, Wi-Fi off/on shows at once (user).
  - Difference: waybar's tooltip rates divide by milliseconds (1000x too
    small, waybar bug); ours are real. Only IPv4 default routes.
  - Files: `services/{Disk,Network}.qml`, `modules/{Disk,Network}.qml`,
    `lib/net.js`, `lib/format.js`, `tests/tst_net.qml`, `tests/tst_format.qml`

- [x] **Task 10: Parity pass against waybar** (S) — done 2026-11-02
  - [x] Both bars screenshotted side by side: right side matches module for
    module (values differ only by sampling time); left side differs only
    in taskbar and tray order.
  - [x] Every module checked by the user while built (Tasks 2–9).
  - [x] Differences recorded in SPEC "Accepted differences from waybar".

### Checkpoint B
- [x] Parity table complete
- [ ] Review with user

## Phase 2: Cutover

- [x] **Task 11: Service, install, dots integration** (S) — done 2026-11-02
  - Acceptance:
    - [x] `contrib/systemd/qshell.service` (`qs -c qshell`,
      `PartOf=graphical-session.target`, `Restart=on-failure`,
      `WantedBy=niri.service`); `make install` links the repo to
      `~/.config/quickshell/qshell` (refuses to replace anything else) and
      installs the unit into `~/.local/share/systemd/user` (as
      niri-monitors); `make uninstall`. `systemd-analyze verify` clean.
    - [x] README: install, run, dev loop, tested Quickshell version.
    - [x] Dots (approved): waybar's `niri.service.wants` link removed (repo
      and home); `systemctl --user enable qshell` adds qshell's;
      `power.fish` calls `qs -c qshell ipc call powerprofile refresh`.
      waybar config, `powerprofile.sh` and the package kept for rollback.
    - [x] Switched live: waybar stopped, qshell service active, owns
      `org.kde.StatusNotifierWatcher`, all 5 tray items registered, IPC ok.
    - [ ] Tray item order matches waybar's after a fresh login (the live
      switch reshuffled registrations: fcitx5 and blueman re-registered).
  - Rollback: `systemctl --user disable --now qshell`, restore the dots
    link (`git revert`), `systemctl --user start waybar`.

### Checkpoint C
- [x] Daily use; the user removed waybar early (2026-11-02)
- [x] waybar config and `powerprofile.sh` removed from dots (`0be964a`),
  package uninstalled; sway removed too (`592750f`)

## Phase 3: Notifications

- [x] **Task 12: Notification server and popups** (M) — done 2026-11-02
  - Feature flag: only with `QSHELL_NOTIFICATIONS=1` (`make run-notifications`
    stops mako and sets it). The installed service loads from the repo, so
    unfinished notification code must not run there; removed in Task 15.
  - Acceptance:
    - [x] `NotificationServer` with actions, images, inline reply, body
      markup (sanitized by `lib/notify.js`: no `<img>`, only http/https/mailto
      links), `keepOnReload`.
    - [x] Popups top right under the bar (overlay layer, zone 0, keyboard
      only on click), newest first, at most 5; dark rounded cards (Theme),
      red border for critical; app icon/name, summary, body (6 lines),
      image, action buttons, reply field.
    - [x] Timeouts measured: app `-t 3000` 3.0 s; low 5.0 s; normal 8 s;
      replaced (`notify-send -r`) restarts: 8.0 s after the replacement;
      app `CloseNotification` removes at once; critical stays. Popup
      timeout hides only the popup: the notification stays tracked.
    - [x] Click runs the default action, buttons run actions, x / middle
      click dismiss, right click hides; hover pauses the timer; Telegram
      inline reply (checked by user; design approved).
    - [x] Swipe sideways (touchpad scroll, tilt wheel, mouse drag) past
      35% of the width dismisses (popup or center card; a swiped popup no
      longer stays in the center); shorter swipe springs back; vertical
      scroll in the center still scrolls (checked by user).
  - Look (user request: macOS style, light and dark): banners on a real
    blurred background (niri supports ext-background-effect; Quickshell
    `BackgroundEffect.blurRegion`, per-card rounded regions also used as the
    input mask), radius 18, app icon 40px or the app's image (round) with
    an app-icon badge, bold title + age ("now", "2m ago"), body 4 lines;
    on hover: x instead of the age, action buttons, reply field. Cards
    slide in/out from the right. Palettes in `Theme.qml` switch on
    `Appearance.dark`: "auto" follows `org.gnome.desktop.interface
    color-scheme` (gsettings monitor), `qs ipc call appearance
    setMode dark|light|auto` overrides until restart. Checked by
    screenshots in both modes, hover forced in a scratch copy.
  - Bugs found while testing: `expireTimeout` is in ms, not s; a JS-array
    model rebuilt every card (restarting all timers) on each change, now a
    `ListModel`; niri focuses an on-demand layer surface on map, so a popup
    took focus from the active window: the window now maps with no keyboard
    and turns on-demand 300 ms later (checked by user); a touchpad swipe
    often stopped short because the input region moved with the card and
    slid out from under the still pointer: input now uses the card's rest
    area, blur the moving one; the popup window is full height, so it no
    longer resizes when a card grows on hover.
  - Files: `services/Notifications.qml`, `components/NotificationCard.qml`,
    `modules/NotificationPopups.qml`, `lib/notify.js`, `tests/tst_notify.qml`,
    `Appearance.qml`, `lib/appearance.js`, `tests/tst_appearance.qml`,
    `shell.qml`, `Theme.qml`, `Makefile`, `README.md`

- [x] **Task 13: Notification center and bar badge** (M) — done 2026-11-02
  - Acceptance:
    - [x] Center: frosted sheet sliding in from the right below the bar
      (same palettes and blur as the popups); header with Do Not Disturb
      and Clear all; groups by app (newest group first; icon, name, count,
      x clears the group); cards = popup cards without timer; empty state.
      Opening hides popups and marks all read; while open, new
      notifications go to the list without a popup.
    - [x] Opens/closes from the bar button and IPC
      (`notifications toggle|open|close|clear|toggleDnd`); closes on
      Escape (exclusive keyboard while open) and on any click outside (a
      transparent full-screen layer below the sheet, over the bar).
    - [x] Do Not Disturb: no popups, still tracked and counted; critical
      still pops up. Bar button: bell + unread count, crossed bell under
      DND; left click center, right click DND. Checked by screenshots.
    - [x] Click outside / Escape / bar button close it; group x and Clear
      all; reply from the center (checked by user).
  - Robustness: cards render from a snapshot (`lib/notify.js` snapshot),
    because Quickshell destroys a notification as soon as it is dismissed
    or closed while its card may still be on screen or sliding out (Clear
    all produced null TypeErrors before). Popups hide by id. No warnings
    in the log after the fix.
  - `Features.qml` gates everything (`QSHELL_NOTIFICATIONS=1`); the bar
    button sits in a Loader so the installed service never creates the
    daemon. DND and unread are in memory until Task 14.
  - Files: `services/Notifications.qml`, `modules/NotificationCenter.qml`,
    `modules/NotificationBadge.qml`, `components/NotificationCard.qml`,
    `Features.qml`, `shell.qml`, `Bar.qml`, `Theme.qml`, `lib/notify.js`,
    `tests/tst_notify.qml`

- [x] **Task 14: Persistent history** (S) — done 2026-11-02
  - Acceptance:
    - [x] `$XDG_STATE_HOME/qshell/notifications.json` (folder created with
      mode 700 by `install -d`; atomic writes; 200 newest; with Do Not
      Disturb and unread flags), saved 500 ms after any change, never before
      the first read. `lib/history.js` (serialize, parse tolerant of
      garbage, images that survive a restart, restore, adopt): 11 tests.
    - [x] Restored entries are read-only cards in the center (no actions or
      reply; x removes them; Clear all and group x include them).
    - [x] Measured with XDG_STATE_HOME in the scratchpad: save → kill →
      start restores 3 entries, DND on, unread kept; hot reload keeps 2
      live notifications without duplicates, with their times and unread
      state (Quickshell hands kept notifications back after the file is
      read, marked lastGeneration); a new n1 after a real restart does not
      replace the saved n1; Clear all empties the file, keeps DND.
  - Test mistake on the way: a helper put `cd` inside the backgrounded
    subshell, so `$!` was the subshell; two test instances kept running
    until found by working directory and stopped.
  - Files: `services/Notifications.qml`, `components/NotificationCard.qml`,
    `modules/NotificationCenter.qml`, `lib/history.js`, `tests/tst_history.qml`

- [x] **Task 15: Cut over from mako** (XS) — done 2026-11-02
  - Acceptance:
    - [x] Notifications on by default (`QSHELL_NOTIFICATIONS=0` turns them
      off); `make run` has them off (no competing daemon, no shared history
      writes); `make run-notifications` stops the service meanwhile and
      starts it on exit.
    - [x] mako stopped and masked (`systemctl --user mask mako.service`):
      it is D-Bus-activatable, so an early notification could otherwise
      start it and keep the name. Undo: `systemctl --user unmask mako`.
    - [x] Dots (approved): mako's `niri.service.wants` link removed (repo
      and home); niri binds `Mod+N` (center) and `Mod+Shift+N` (Do Not
      Disturb) via IPC; `niri validate` ok, niri reloaded live.
    - [x] After `systemctl --user restart qshell`: the service owns
      `org.freedesktop.Notifications`; a `notify-send` popup and the center
      over IPC shown (screenshots); history folder mode 700; all 6 tray
      items registered (Telegram's own tray icon too).
    - [ ] Mod+N / Mod+Shift+N pressed by the user.

### Checkpoint D
- [x] All v2 success criteria in the spec met
- [x] Review with user; mako config removed from dots (`0be964a`), package
  uninstalled, mask removed (2026-11-02)

## Phase 4: Later candidates

- [x] **Task 16: Polkit authentication agent** (M) — done 2026-11-02
  - Why: no polkit agent ran in the session, so GUI apps that need admin
    rights could not ask for a password.
  - Acceptance:
    - [x] `Quickshell.Services.Polkit` agent (`services/Polkit.qml`)
      registers at `/org/quickshell/PolkitAgent` for the session.
    - [x] Dialog (`modules/PolkitDialog.qml`): centered sheet in the
      notification palette (blur, light/dark) over a dimmed screen; icon,
      title, message, identity picker when several admins, password field,
      PAM info/error text, polkit action id, Cancel / Authenticate. Enter
      submits, Escape cancels, backdrop clicks do nothing (modal).
      Exclusive keyboard while shown.
    - [x] Password only in the field: cleared on submit, hidden, not
      copyable, input-method hints sensitive (fcitx5 does not learn it),
      never stored or logged.
    - [x] Checked with `pkexec true` in a scratch copy: agent registered,
      dialog shown (screenshot), killing pkexec cancels and closes it; no
      warnings. Wrong passwords were not tried here (PAM faillock).
    - [x] Right password succeeds, a wrong one shows the error and shakes,
      Escape cancels (checked by user with `make run-full` + `pkexec true`).
    - [x] On by default in `Features.qml`; the installed service registered
      the agent after the hot reload (checked with `pkexec true`).
  - Off with `QSHELL_POLKIT=0`; `make run` sets that.
  - Files: `services/Polkit.qml`, `modules/PolkitDialog.qml`,
    `Features.qml`, `shell.qml`, `Theme.qml`, `Makefile`, `README.md`,
    `AGENTS.md`

- [x] **Task 17: Volume, brightness and microphone OSD** (S) — done 2026-11-02
  - Acceptance:
    - [x] `modules/Osd.qml`: frosted pill in the top right corner (user
      request; first at the bottom center); notification popups move down
      below it while it shows (`services/Osd.qml` holds the state); palette
      as notifications (light/dark), Adwaita
      symbolic icon in the text color, level bar, percent / "Muted";
      microphone mute shows "Microphone on/off". Click-through (empty input
      region), no keyboard, 1.5 s after the last change, 150 ms fade.
    - [x] Watches `Services.Audio` (volume, mute, and now the default
      source's mute) and `Services.Backlight` (udev events); niri keeps
      running pactl/brightnessctl, so keys work without the shell. Ignores
      changes in the first 1.5 s (services settling).
    - [x] `lib/osd.js` (icons incl. overamplified > 100%, bar fraction):
      10 tests. Live check in a scratch copy: volume 45%, muted, brightness
      70%, microphone off, light palette, gone after the timeout
      (screenshots); all values restored after.
    - [x] Volume, mute, mic-mute and brightness keys (checked by user).
    - [x] Changed 2026-11-02 (user: no OSD for control-center changes): the
      OSD shows only on `qs ipc call osd volume|brightness|mic`, which the
      niri key binds call after pactl/brightnessctl; it no longer watches
      the services. (A function named `show` clashed with `qs ipc show`.)
    - [x] On by default in `Features.qml`; checked on the installed
      service: OSD top right, a popup moves down and back (screenshots).
  - Off with `QSHELL_OSD=0`; `make run` sets that.
  - Same change: the light/dark palette defaults to dark (user request);
    `qs ipc call appearance setMode auto` follows the system again.
  - Files: `modules/Osd.qml`, `services/Osd.qml`, `services/Audio.qml`, `lib/osd.js`,
    `modules/NotificationPopups.qml`, `Appearance.qml`,
    `tests/tst_osd.qml`, `Features.qml`, `shell.qml`, `Theme.qml`, `Makefile`

- [x] **Task 18: Bluetooth popup** (M) — done 2026-11-02
  - Acceptance:
    - [x] `services/Bluetooth.qml` (Quickshell.Bluetooth over BlueZ): power,
      scanning, paired devices (connected first), nearby devices (unpaired,
      with a real name), pair = trust + pair + connect once paired.
      `lib/bluetooth.js`: 10 tests.
    - [x] Bar icon after Network: off (dimmed), on, connected; tooltip
      lists connected devices with battery. Click opens the popup.
    - [x] Popup (grabbing, through `Menus` like tray menus; Escape closes;
      scanning stops on close), notification palette: power switch,
      Devices (icon, name, "Connected · 80%" / "Not connected"; click
      connects/disconnects), Nearby devices with Scan/Stop ("Click to
      pair"), "Bluetooth Settings…" opens blueman-manager.
    - [x] blueman's tray icon hidden while the module is on; blueman keeps
      running as the pairing agent (Quickshell has no BlueZ agent).
    - [x] Checked in a scratch copy (popup forced open without grab):
      icon off/on, both paired devices listed, off state; adapter power
      restored to off; no warnings.
    - [x] Real clicks: open/close, power switch, connect/disconnect, Scan,
      pairing (checked by user).
    - [x] On by default in `Features.qml` (installed service).
  - Off with `QSHELL_BLUETOOTH=0`.
  - Files: `services/Bluetooth.qml`, `modules/Bluetooth.qml`,
    `modules/BluetoothPopup.qml`, `lib/bluetooth.js`,
    `tests/tst_bluetooth.qml`, `modules/Tray.qml`, `Bar.qml`, `Features.qml`,
    `Theme.qml`, `Makefile`

- [x] **Task 19: Wallpaper** (S) — done 2026-11-02
  - Acceptance:
    - [x] `modules/Wallpaper.qml`: one background-layer window per screen,
      image cropped to fill (swaybg -m fill), loaded at screen size
      (12 MB texture instead of 35 MB for the 4096x2160 JPEG).
    - [x] `services/Wallpaper.qml`: `Theme.wallpaper` default (swaybg's
      image); `qs ipc call wallpaper set <path>|get`, saved in
      `$XDG_STATE_HOME/qshell/wallpaper.json`; `~/` expanded, relative
      paths refused, unreadable files ignored and logged. `lib/wallpaper.js`:
      4 tests. Checked in a scratch copy: set, persist across restart, bad
      paths.
    - [x] Overview backdrop: blurred, dimmed copy at quarter size on
      namespace `qshell-backdrop` (Features.wallpaperBackdrop).
    - [x] Dots (approved): niri `layer-rule` place-within-backdrop for
      `qshell-backdrop` (added first, so the blurred copy never covered the
      wallpaper); swaybg's wants link removed (repo and home), swaybg
      stopped; unit file and package kept for rollback.
    - [x] On by default in `Features.qml`; desktop shows the wallpaper and
      the overview a blurred, dimmed backdrop (screenshots after
      `niri msg action toggle-overview`).
  - Memory (remeasured 2026-11-02 after the user questioned it; the first
    figure, +38 MB, compared two `ps` snapshots of the long-running service
    minutes apart and was not a valid measurement). Fresh scratch instances,
    3 runs each, read after 12 s, MB:
    | instance | RSS | PSS | private | GPU resident (DRM fdinfo) |
    | wallpaper off | 240 | 90 | 54 | 32 |
    | wallpaper | 259 | 108 | 71 | 85 |
    | wallpaper + backdrop | 278 | 125 | 89 | 221 |
    htop shows RSS (+19 MB each). GPU buffers live in system RAM on this
    Intel iGPU and do not show in htop: the wallpaper window +53 MB, the
    backdrop +136 MB (its window plus full-screen blur textures). Total
    about 225 MB versus swaybg's 10 MB. Possible fix: a pre-blurred, tiny
    backdrop image without MultiEffect.
  - Files: `modules/Wallpaper.qml`, `services/Wallpaper.qml`,
    `lib/wallpaper.js`, `tests/tst_wallpaper.qml`, `Features.qml`,
    `shell.qml`, `Theme.qml`, `Makefile`

## Phase 5: Bar redesign (spec: SPEC "v3: bar redesign")

Gate: `QSHELL_NEWBAR=1` (Features.newBar) until the cutover (Task 24, done
2026-11-02); the flag and the old bar are gone since.

- [x] **Task 20: New bar shell and workspaces** (L) — done 2026-11-02
  - Acceptance:
    - [x] Palette tokens in `Theme.qml` (accent `#2b78e4` / `#0062cc`, glass
      alphas, text, divider, hover, warning, critical); notification, OSD
      and dialog colors point at them.
    - [x] Stroke icon set: `components/Icon.qml` draws `lib/iconpaths.js`
      path data with QtQuick.Shapes (32 icons, render-checked at 16/24 px).
    - [x] `NewBar.qml`: full-width frosted strip, 36 px as the old bar, flush
      with the top and sides (user: first version floated 6/8 px off the
      edges with radius 12 and 13 px text, "too small"; then 42 px was
      "a little thicker"), hairline at the bottom; text 18 px as the old
      bar, icons 20 px, app icons 24 px; blur on it; clock center; tray, layout
      pill, CPU/memory/temperature/disk (disk = fuller of `/` and `/home`,
      `lib/disk.js`), status icons (Wi-Fi level, Bluetooth when on, volume,
      battery icon + %), bell with count. Screenshots in dark and light.
    - [x] Workspace groups from the niri event stream (`lib/niri.js`
      reducer: workspaces, windows, focus, layouts, urgency; 12 tests),
      only workspaces with windows, column order, floating last.
    - [x] Click focuses a window, scroll switches workspaces, EN pill
      switches layout, bell opens the center (checked by user).
  - Fixed on the way: tray symbolic icons were recolored to the old bar's
    fixed white, invisible on the light bar.
  - Files: `NewBar.qml`, `Theme.qml`, `Features.qml`, `shell.qml`,
    `components/{Icon,UiText,BarButton,BatteryIcon}.qml`,
    `modules/{Workspaces,ClockButton,LayoutPill,SystemValues,StatusButton,BellButton,Tray}.qml`,
    `services/{Niri,Disk}.qml`, `lib/{niri,iconpaths,disk}.js`, tests

- [x] **Task 21: Calendar dropdown** (M) — done 2026-11-02
  - Acceptance:
    - [x] `components/Dropdown.qml`: frosted card under a bar button,
      grabbing popup through `Menus` (one open at a time; outside click,
      bar click, Escape close), 6 px gap. Reused by the next dropdowns.
    - [x] `modules/CalendarPanel.qml`: month grid Monday first with ISO
      weeks (`lib/calendar.js` isoWeek, checked against `date +%V`),
      today circled in the accent, weekends dimmed; previous / Today /
      next; Local (zone abbreviation), Moscow and Shanghai with day and
      offset (`lib/tz.js` relative: "Today, +2h", "Tomorrow, +7h");
      "Open Calendar" (gnome-calendar). Reopens on the current month.
      Tests pass in 4 local time zones. Checked by screenshots, forced
      open, dark and light.
    - [x] Click the clock opens/closes; navigation; outside click and
      Escape close (checked by user).
    - [x] Mark days by click or drag (one range, for planning only):
      a soft accent band per row (`lib/calendar.js` dayKey, cellIndexAt,
      rangeSegments, tested); today keeps its accent circle, smaller
      inside the band. Kept across month navigation, cleared on reopen,
      a click on a blank cell or on the single marked day. Checked by
      screenshots (forced open, 1 and 3 rows).
    - [x] Dragging checked by user.
- [x] **Task 22: Control center** (L) — done 2026-11-02
  - Acceptance:
    - [x] `modules/ControlCenter.qml` (Dropdown) from the status button:
      tiles Wi-Fi, Bluetooth, Do Not Disturb, Appearance (icon toggles,
      text opens details); power mode (Segmented); brightness slider
      (brightnessctl, coalesced while dragging); volume slider, output
      device picker (pactl: unplugged HDMI hidden), microphone switch;
      now playing (MPRIS, playing or paused player); battery line with
      TLP's charge limit; Lock, Sleep, Restart and Shut down (the last two
      confirmed inline). Sub-pages: Wi-Fi, Bluetooth, Sound Output.
    - [x] `services/Wifi.qml` via iwd's D-Bus (busctl JSON; full names,
      unlike iwctl's 80-column tables), refresh only while the Wi-Fi page
      is open; known and open networks connect, others open iwgtk.
      `lib/iwd.js` tested with made-up network names.
    - [x] Power mode: `contrib/polkit/qshell-power-profile` (writes the
      platform profile to sysfs, accepts only the three names, refuses
      performance on battery; first version ran `tlp <mode>`, but TLP's
      performance/balanced/power-saver select its AC/BAT/SAV settings
      groups, so Performance gave balanced and Balanced gave low-power) and
      `50-qshell-power-profile.rules` (wheel, active local session, that
      program only); `sudo make install-power-helper`. The control shows a
      note until installed.
    - [x] Components: Tile, Slider, Switch, Segmented, PageHeader,
      BluetoothDevices (shared with the old bar's popup).
    - [x] Screenshots: main page dark and light, all three sub-pages,
      battery line; no warnings with features on or off.
    - [x] User check: control center works; power helper installed, all
      three power modes switch.
  - Bugs found: (1) UPowerDeviceState.toString gives "Pending Charge" (with
    spaces), so the battery status was never recognized at TLP's limit (old
    bar too); (2) UPower's displayDevice reports "Unknown" there, the
    battery itself "pending-charge": Battery.qml now reads the laptop
    battery; (3) hidden tiles still created the notification and Bluetooth
    services: now behind Loaders; (4) QML's sort is not stable (Wi-Fi order).
- [x] **Task 23: System activity and window menu** (M) — done 2026-11-02
  - Acceptance:
    - [x] CPU, memory and temperature sample every 2 s and keep 60 values
      (`lib/graph.js` push/points, tested); the bar's values update every
      2 s too.
    - [x] `modules/SystemPanel.qml` from the bar's values: CPU graph and a
      bar per thread, memory and temperature graphs (`components/Graph.qml`,
      QtQuick.Shapes; temperature 20-100 °C, red when critical), `/` and
      `/home` with the 80/90 % colors, "Open Process Monitor"
      (alacritty -e htop). Screenshot after 24 s.
    - [x] `modules/WindowMenu.qml` on right click of an app icon: maximize
      column, fullscreen, float, center, tabbed, move to workspace
      above/below, close (red), with the user's niri shortcuts; column
      actions focus the window first (`Niri.windowAction`). Screenshot.
    - [x] Click checks: values open the panel; right click opens the menu
      for that window; each action works (user check).
- [x] **Task 24: Polish and cutover** (M) — done 2026-11-02
  - Acceptance:
    - [x] Tray menus (`components/Menu.qml`) and tooltips
      (`components/Tooltip.qml`, `TooltipText.qml`) are frosted cards in
      the v3 palette, light and dark; menu rows keep the check mark and
      icon columns when any row has one; submenus line up with their row.
      Screenshots in both modes.
    - [x] Submenus open to the right while they fit, else to the left;
      after one opened left, deeper ones keep going left (GTK/macOS), so a
      submenu never covers the list it came from (`lib/menu.js` cascade,
      dropX, tested). Checked on a 3-level tray menu at the screen edge.
    - [x] Cutover: `Bar.qml` is the v3 bar (was `NewBar.qml`);
      `Features.newBar` removed. Removed the old bar and what only it
      used: 15 modules (Taskbar, Language, Audio, Backlight, Battery,
      Bluetooth, BluetoothPopup, Clock, Cpu, Disk, Memory, Network,
      NotificationBadge, PowerProfile, Temperature), BarText, Separator,
      CalendarGrid, ThemedText, `lib/screens.js`, unused lib functions
      (format percent/levelIcon/powFormat, audio label/stepVolume,
      battery label/tooltip/blinking, calendar weekNumberMonday, proc
      cpuTooltip, net netDevBytes) and their tests, unused service members
      (network rates, scroll handlers, battery blinking, disk /home
      fields) and the old Theme constants; `bar2*` tokens are `bar*`.
    - [x] `make check`: 199 tests pass, lint clean; the installed service
      reloaded with no errors.
    - [x] niri layer-rule for `qshell-bar`: declined 2026-11-02. The bar
      has an exclusive zone, so niri keeps windows below it and only the
      wallpaper is behind it; xray blur already shows that. Non-xray would
      add a constant GPU cost (the bar is always visible) for no visible
      gain. Revisit only if a window under the bar (e.g. a floating one
      dragged up) looks wrong.
    - [x] Docs: README, SPEC structure.
- [x] **Task 25: Full charge from the control center** (S) — done 2026-11-02
  - Goal: the control center replaces `power.fish` (its last unique
    command was `fullcharge`), so the fish function and completion can
    go from `~/work/dots`.
  - Acceptance:
    - [x] `contrib/polkit/qshell-power-profile` also takes `fullcharge`
      (`tlp fullcharge BAT0`, refused on battery) and `setcharge`
      (`tlp setcharge BAT0`: the configured thresholds again). Same
      polkit rule; no argument passes through.
    - [x] `services/Battery.qml`: `fullCharge()`, `restoreLimit()`,
      `fullCharging`; the charge limit is read again after the helper and
      3 s after a power source change (TLP restores it on unplug,
      `RESTORE_THRESHOLDS_ON_BAT=1`). UPower imported as `UP`: its own
      `PowerProfile` type hid the service.
    - [x] Battery section: "Charge to 100%" on AC, "Keep limit" and a
      note while the limit is lifted; hidden on battery or without the
      helper.
    - [x] `make check` passes; a fresh `qs -p` copy loads clean. The
      running service needed a restart: a hot reload that adds an inline
      component fails with "PillButton is not a type".
    - [x] `sudo make install-power-helper`; user check: works.
    - [x] `power.fish` and its completion removed from `~/work/dots`;
      SPEC's "Ask first" list updated. Older `power.fish` mentions (v1
      "Done when", the waybar parity table, plan notes) record history
      and stay.


- [ ] **Task 26: Network speed in system activity** (S)
  - Acceptance:
    - [x] `services/NetSpeed.qml`: download and upload of `Network.iface`
      from `/proc/net/dev` deltas every 2 s, 2-minute history; zero on
      the first sample, an interface change or a counter reset
      (`lib/net.js` netDevBytes/rate, tested).
    - [x] System panel card: interface name, ↓/↑ rates (`lib/format.js`
      rate, decimal prefixes, tested), both lines on one graph scaled to
      the larger history, at least 100 kB/s (`lib/graph.js` scaleMax,
      tested). Two `Graph` items stacked; `Graph` itself unchanged.
    - [x] `make check` passes; the installed service reloaded with no
      warnings.
    - [ ] Visual check (user): rates match e.g. `nload`/a download.
  - Files: `services/NetSpeed.qml`, `modules/SystemPanel.qml`,
    `Theme.qml` (graphSecondary), `lib/{net,graph,format}.js`,
    `tests/tst_{net,graph,format}.qml`

- [ ] **Task 27: Light/dark mode survives restart** (S)
  - Acceptance:
    - [x] `Appearance.qml`: `setMode()`/`toggle()` set and save the mode in
      `$XDG_STATE_HOME/qshell/appearance.json` (folder mode 700, atomic);
      loaded at start; a missing or unknown file keeps dark. The tile and
      IPC go through them.
    - [x] `lib/appearance.js` isMode/serializeState/parseState, tested.
    - [x] `make check` passes; a scratch copy with its own state folder
      saved "light", ignored "bogus", and loaded "light" after restart.
    - [ ] User check: toggle the tile, `systemctl --user restart qshell`,
      the mode stays.
  - Files: `Appearance.qml`, `modules/ControlCenter.qml`,
    `lib/appearance.js`, `tests/tst_appearance.qml`, docs
