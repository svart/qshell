# Tasks: qshell

Plan and rules for settings: [plan.md](plan.md). Spec:
[docs/SPEC.md](../docs/SPEC.md). Done tasks 1–27: git history
(`git show d5f639d:tasks/todo.md`).

Every task also meets the standing bar: `make check` clean, behavior
checked on the laptop, docs updated (the "Keep the docs true" table in
[docs/README.md](../docs/README.md)). Remove a task from this file when
it is done; the commit is the record.

## Next

- [ ] Dropdown accessibility, keeping `PopupWindow`: add roles, names and
  actions to the contents; address [QT-3](../docs/reference/third-party-bugs.md#qt-3)
  and investigate keyboard activation after an AT-SPI press. Preserve
  the look, button toggles, outside-click closing and one-click activation
  of another window. Root causes, evidence and fix locations:
  [investigation](../docs/explanation/dropdown-accessibility/README.md).

## Waiting for a user check

- [ ] On svart-laptop-old, compare QShell at 65–70% with the main laptop's
  built-in display and choose the scale that reads best on the physical panel.

- [ ] With an external display connected and the control center open,
  close and reopen the laptop lid. Check that the Display slider dims
  and ignores input when closed, then works again when open.
- [ ] Physically disconnect the recorded monitor, then reopen a configured
  app and check that it fits the remaining screen. The two-display test
  verified tiled and floating restoration on `HDMI-A-1` after launching
  from `eDP-1`, plus fallback with an unavailable saved monitor identity.
- [ ] Task 32: with an external monitor plugged in, notification popups,
  the OSD, the notification center and a polkit dialog appear on the
  screen with the focused window.
- [ ] AI agents dropdown: Escape on the "Are you sure…" card closes only
  the card. (Checked with deskctl in a nested niri, 2026-11-09: the ×
  turns red on hover, a click dims the sheet and asks, Cancel closes only
  the card, "Yes, kill" ends the session and its row goes away, the card
  reads well in light mode. deskctl's keys do not reach a dropdown there;
  the [keyboard investigation](../docs/explanation/dropdown-accessibility/README.md#keyboard-input)
  separates niri's parent-layer focus policy from
  [SM-1](../docs/reference/third-party-bugs.md#sm-1).)

## Small, no task needed

