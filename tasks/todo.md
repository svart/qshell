# Tasks: qshell

Plan and rules for settings: [plan.md](plan.md). Spec:
[docs/SPEC.md](../docs/SPEC.md). Done tasks 1–27: git history
(`git show d5f639d:tasks/todo.md`).

Every task also meets the standing bar: `make check` clean, behavior
checked on the laptop, docs updated (the "Keep the docs true" table in
[docs/README.md](../docs/README.md)). Remove a task from this file when
it is done; the commit is the record.

## Next

- [ ] Dropdowns in the accessibility tree (separate spec first): make
  dropdowns layer-shell surfaces instead of popups, so Qt exports their
  contents (it leaves popups out) and a keyboard-interactive layer may
  take Escape. Needs: placement under the bar button, closing on a click
  outside and on Escape, the tab look. Start with a spike in a scratch
  copy. Context: [ui.md](../docs/reference/ui.md#accessibility).

## Waiting for a user check

- [ ] Task 32: with an external monitor plugged in, notification popups,
  the OSD, the notification center and a polkit dialog appear on the
  screen with the focused window.
- [ ] AI agents dropdown: Escape on the "Are you sure…" card closes only
  the card. (Checked with deskctl in a nested niri, 2026-11-09: the ×
  turns red on hover, a click dims the sheet and asks, Cancel closes only
  the card, "Yes, kill" ends the session and its row goes away, the card
  reads well in light mode. deskctl's keys do not reach a dropdown there.)

## Small, no task needed

