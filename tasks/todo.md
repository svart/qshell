# Tasks: qshell

Plan and rules for settings: [plan.md](plan.md). Spec:
[docs/SPEC.md](../docs/SPEC.md). Done tasks 1–27: git history
(`git show d5f639d:tasks/todo.md`).

Every task also meets the standing bar: `make check` clean, behavior
checked on the laptop, docs updated (the "Keep the docs true" table in
[docs/README.md](../docs/README.md)). Remove a task from this file when
it is done; the commit is the record.

## Settings, idle and lock (design: [plan.md](plan.md#now-settings-window-then-idle-and-lock))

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
