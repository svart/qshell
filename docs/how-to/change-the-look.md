# How to change the look

All look constants live in `Theme.qml`. Modules and components read them;
they hold no literal colors, fonts or sizes. A restyle changes `Theme.qml`
and `modules/`, never `services/`.

Run `make run` and save: the dev bar reloads at once.

## Change a color, size or font

1. Find the constant in `Theme.qml`. It is grouped by area (tray, menus,
   tooltips, palette, bar, dropdowns, notifications, polkit, OSD,
   wallpaper) with a comment per group.
2. Change the value. For colors, keep both branches of
   `dark ? … : …`.
3. If a module still uses a literal value, move it into `Theme.qml`
   first.

## Change the accent or glass

The palette block in `Theme.qml` defines `accent`, `accentSoft`,
`accentOutline`, the glass fills (`glassBar`, `glassPanel`) and text
levels. The whole shell uses these, so one change restyles the bar,
dropdowns, notifications, OSD and dialogs together. Check both modes
(this sets the system color scheme, so apps switch too):

```sh
qs -c qshell ipc call appearance setMode light
qs -c qshell ipc call appearance setMode dark
```

## Add or change an icon

Bar and dropdown icons are vector paths, not files.

1. Add an entry to `ICONS` in `lib/iconpaths.js`: SVG path data on a
   24×24 grid, under `stroke` (outlined) or `fill`. Stroke icon sets with
   a 24×24 grid (Feather, Lucide) paste in as they are.
2. Use it: `Icon { name: "my-icon"; size: Theme.barIconSize }`
   (`components/Icon.qml`).
3. `make test`: `tests/tst_iconpaths.qml` checks that every entry has
   path data in valid SVG path syntax.

App and tray icons come from the icon theme (Adwaita, set by the
`IconTheme` pragma at the top of `shell.qml`).

## Change the default wallpaper

Set `Theme.wallpaper`. A path set over IPC
(`qs -c qshell ipc call wallpaper set <path>`) is saved and wins over
`Theme.wallpaper`. Delete `$XDG_STATE_HOME/qshell/wallpaper.json` to use
the default again.
