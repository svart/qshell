# Tasks: qshell

Plan and rules for settings: [plan.md](plan.md). Spec:
[docs/SPEC.md](../docs/SPEC.md). Done tasks 1–27: git history
(`git show d5f639d:tasks/todo.md`).

Every task also meets the standing bar: `make check` clean, behavior
checked on the laptop, docs updated (the "Keep the docs true" table in
[docs/README.md](../docs/README.md)). Remove a task from this file when
it is done; the commit is the record.

## Waiting for a user check

- [ ] Task 32: with an external monitor plugged in, notification popups,
  the OSD, the notification center and a polkit dialog appear on the
  screen with the focused window.
- [ ] Task 37: in the settings window, Clock page: a click on a zone's
  round button (or its name) moves that zone into the bar and Local into
  the calendar; the trash button removes a zone (the bar zone: Local goes
  back to the bar). "Add a time zone": the search field takes typing,
  Up/Down move the pick, Enter, Add and a double-click add the city,
  Escape and a click outside close only the dialog. Thresholds page: a
  click on a preset changes the bar colors; disabled presets do not react.

## Small, no task needed

- Option (user decision): the light/dark tile also sets
  `org.gnome.desktop.interface color-scheme`, so GTK apps follow the
  shell. Now `color-scheme` is `'default'` (light) while the shell is
  dark. This changes something outside the shell.
