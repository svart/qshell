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
- [ ] AI agents dropdown: the × on a row turns red on hover; a click dims
  the sheet and asks "Are you sure…"; Cancel and Escape close only the
  card; "Yes, kill" ends that session (try a throwaway `claude` in a
  terminal) and its row goes away; the card reads well in light mode.
- [ ] AI agents: a click on the sparkle in the bar opens the agents
  dropdown under it; it closes on a click outside or Escape.

- [ ] Launcher: `Mod+D` opens it on the focused screen; typing filters;
  Up/Down, Ctrl+J/K, Ctrl+N/P and Page Up/Down move the selection; Enter
  starts the app; Escape clears, then closes; a pointer move selects, a
  click starts, a press outside closes; with fcitx5, typing in the field
  works; windows behind the card look blurred (niri layer rule).
- [ ] Launcher Commands: Enter runs each command (light/dark, DND, Keep
  Awake, power modes, Lock, Sleep); Restart and Shut down need a second
  Enter; Wallpaper opens Settings on the Wallpaper page.
- [ ] Settings, Wallpaper page: thumbnails with rounded corners (an
  offscreen preview cannot draw them); a click sets the wallpaper and
  moves the check; a picture added to the folder shows up.
- [ ] Settings, Lock and idle: a click on a time opens its dropdown
  under it (above when no room); a pick sets it and closes; a click
  outside or Escape closes it (Escape again closes the window); the
  larger text fits the 1140×900 window.
- [ ] niri's Alt+Tab / Mod+Tab switcher: the highlight in the accent with
  rounded corners, in dark and in light mode.
- [ ] Launcher tabs: Alt+L / Alt+Right and Alt+H / Alt+Left switch
  Applications and Actions (in the icons view too, where Left/Right and
  Ctrl+H/L move a cell); a click on a tab switches; the launcher opens on
  Applications.
- [ ] Launcher icons view: the switch in the footer and Ctrl+1 / Ctrl+2
  change the view; arrows move in the grid (Left/Right and Ctrl+H/L a
  cell, Up/Down and Ctrl+J/K a row); the view stays after closing and after `systemctl --user restart
  qshell`; the switch reads well in light mode.

## Small, no task needed

