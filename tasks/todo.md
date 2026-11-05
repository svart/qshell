# Tasks: qshell

Plan and rules for settings: [plan.md](plan.md). Spec:
[docs/SPEC.md](../docs/SPEC.md). Done tasks 1–27: git history
(`git show d5f639d:tasks/todo.md`).

Every task also meets the standing bar: `make check` clean, behavior
checked on the laptop, docs updated (the "Keep the docs true" table in
[docs/README.md](../docs/README.md)). Remove a task from this file when
it is done; the commit is the record.

## Waiting for a user check

- [ ] Task 26: network speed in system activity matches `nload` or a
  download.
- [ ] Task 27: toggle the light/dark tile, `systemctl --user restart
  qshell`, the mode stays.
- [ ] Task 34: the gear in the control center opens the settings window;
  clicks on choices and switches change `~/.config/qshell/config.json`;
  Escape closes the window.
- [ ] Task 35: `Super+Alt+L` and the Lock button show the wallpaper, the
  layout while typing, failed attempts; unlock works.

## Settings, idle and lock (design: [plan.md](plan.md#now-settings-window-then-idle-and-lock))

- [ ] **Task 36: Idle page and `qshell-idle.service`** (M)
  - Acceptance:
    - [ ] `lib/idle.js`: config to `swayidle.conf` text (lock, screen
      off with resume, suspend; battery/AC checks only where the two
      differ; `before-sleep`, `lock`). Tested, including all-off.
    - [ ] `contrib/systemd/qshell-idle.service`; `make install` installs
      and enables it (ask before enabling).
    - [ ] After a change: file written, unit restarted, a failed unit
      shown on the page.
    - [ ] Checked by hand with short times (1 min lock, 2 min screen
      off), suspend on battery only, lid close locks before sleep.
    - [ ] SPEC (scope, boundaries), decisions.md (idle outside the
      shell), configuration.md, dependencies.md (swayidle).

- [ ] **Task 30: Keep-awake tile** (S)
  - Needs: Task 36.
  - Acceptance:
    - [ ] `IdleInhibitor` (`Quickshell.Wayland`, present in 0.3.2) on a
      small window while on.
    - [ ] Control center tile; not saved: off after restart.
    - [ ] With it on, the 1-minute lock from Task 36 does not fire.

- [ ] **Task 37: More settings pages** (S each)
  - Extra time zones (`services/Time.qml`; zones without DST only).
  - Thresholds for temperature, disk and battery.

## Fit this laptop

- [ ] **Task 32: Popups, OSD and polkit on the focused output** (S)
  - Now: `NotificationPopups`, `Osd`, `PolkitDialog` and the center sheet
    use `Quickshell.screens[0]`; with an external monitor the order is
    not fixed.
  - Acceptance:
    - [ ] They follow niri's focused output (from the `Niri` service);
      `screens[0]` if it is unknown.
    - [ ] Checked with an external monitor plugged in.
  - Files: `services/Niri.qml`, the four modules

## Small, no task needed

- Option (user decision): the light/dark tile also sets
  `org.gnome.desktop.interface color-scheme`, so GTK apps follow the
  shell. Now `color-scheme` is `'default'` (light) while the shell is
  dark. This changes something outside the shell.
