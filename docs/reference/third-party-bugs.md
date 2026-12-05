# Third-party bugs

Defects in other projects that qshell found during development, and what
qshell does about them. Use this page to re-check them from time to time,
and as the source text for upstream reports.

What belongs here: behavior that differs from the project's own docs, its
spec, or a reasonable expectation. What does not belong here:

- A missing Quickshell feature: it goes in the checklist of
  [How to check a new Quickshell release](../how-to/upgrade-quickshell.md#checklist).
  A Quickshell bug that has a workaround goes in both places: here with
  the reproduction, there with the code to remove.
- A rule of a protocol (for example, a layer surface cannot move to
  another output, and a grabbing popup needs an input event).

The [dropdown accessibility investigation](../explanation/dropdown-accessibility/README.md)
separates the Qt tree defect and Smithay virtual-input defect below from
qshell's missing control semantics, Qt Wayland's input prerequisite and
niri's policy for non-focusable parent layers. Those constraints are
not additional bug entries.

## Summary

| ID | Project | Bug | Status | Last checked |
|---|---|---|---|---|
| [TP-1](#tp-1) | Lenovo ThinkPad Edge E330 | Firmware reports an incorrect stop charge threshold | documented by TLP | 2026-12-06 |
| [FF-1](#ff-1) | Firefox | MPRIS loses the track art when a page sends the same track again | not reported | 2026-11-10 |
| [QS-1](#qs-1) | Quickshell | saving only a `.js` file does not reload | not reported | 2026-11-08 |
| [QS-2](#qs-2) | Quickshell | hot reload cannot add a type | to confirm | 2026-11-05 |
| [QS-3](#qs-3) | Quickshell | `SystemClock.date` is undefined during a reload | not reported | 2026-11-08 |
| [QS-4](#qs-4) | Quickshell | `FileView.watchChanges` does not watch a file that a save creates | not reported | 2026-11-08 |
| [QS-5](#qs-5) | Quickshell | `FileView` emits `loaded` after its own writes | to confirm | 2026-11-08 |
| [QS-6](#qs-6) | Quickshell | type info (`.qmltypes`) is wrong or incomplete | not reported | 2026-11-08 |
| [QS-7](#qs-7) | Quickshell | a blur `Region { item }` ignores the item's `scale` | not reported | 2026-11-08 |
| [QS-8](#qs-8) | Quickshell | apps started by `execute()`/`execDetached` die with the shell's service | to confirm | 2026-11-08 |
| [QS-9](#qs-9) | Quickshell | the lock's unlock is lost if the process quits right away | not reported | 2026-11-08 |
| [QS-10](#qs-10) | Quickshell | `ClippingRectangle` draws nothing on the offscreen platform | not reported | 2026-11-08 |
| [QS-11](#qs-11) | Quickshell or Qt | `iconPath` scales up a smaller raster icon | to confirm | 2026-11-08 |
| [QS-12](#qs-12) | Quickshell or Qt | `forceActiveFocus()` in `onVisibleChanged` has no effect | to confirm | 2026-11-02 |
| [QT-1](#qt-1) | Qt | qmllint ignores the file's own qmldir when given a relative path | not reported | 2026-11-02 |
| [QT-2](#qt-2) | Qt | `qmltestrunner` waits about 20 s at start on Wayland | not reported | 2026-11-02 |
| [QT-3](#qt-3) | Qt | application accessibility tree omits Qt Quick `Qt::Popup` roots | reported: [QTBUG-110624](https://qt-project.atlassian.net/browse/QTBUG-110624) | 2026-11-13 |
| [QT-4](#qt-4) | Qt | QML's `toLocaleString` ignores `timeZone`; no `Intl` | to confirm | 2026-11-02 |
| [SM-1](#sm-1) | Smithay / niri | virtual-keyboard events bypass popup-grab input handling | not reported | 2026-11-13 |
| [SD-1](#sd-1) | systemd-logind | a closed-lid laptop can suspend when its external monitor blanks | reported: [#41898](https://github.com/systemd/systemd/issues/41898) | 2026-11-25 |
| [LS-1](#ls-1) | LocalSearch | replacing an indexed directory with a symlink can leave stale child paths | not reported | 2026-12-04 |

Status values: `not reported`; `to confirm` (it may be intended:
confirm before you report); `reported` (with the link); `fixed in <version>`
(remove the workaround, then the entry); `not a bug` (with the reason,
then remove the entry).

"Last checked" is the date the bug was last seen. For entries made from
older notes it is the date of the note.

## How to use this page

### Re-check

Do this after an update of a project in the list (`pacman -Q firefox
quickshell qt6-base qt6-declarative`), and about once a month.

1. For each entry that is not fixed, do the steps in **Check**.
2. Still there: set "Last checked" to today, and the version in **Seen**.
3. Fixed: set the status to `fixed in <version>` and add a task in
   `tasks/todo.md` to remove the workaround. Do not remove the workaround
   in the same commit as the update. Remove the entry when the workaround
   is gone (and the checklist row in
   [upgrade-quickshell.md](../how-to/upgrade-quickshell.md#checklist)).

### Report upstream

1. Search the tracker for the bug first. If a report exists, put its link
   in the status (`reported: <link>`) and add what is new to that report.
2. Make the reproduction smaller than qshell if you can: a throwaway
   `shell.qml` run with `qs -p <file>` for Quickshell, a `.qml` file run
   with `/usr/lib/qt6/bin/qml` for Qt.
3. Write the report from **What happens**, **Expected**, **Reproduce** and
   the versions in **Seen**. Do not paste personal data (paths under
   `$HOME`, track titles, account names).
4. Set the status to `reported: <link>`.

Trackers:

- Firefox: <https://bugzilla.mozilla.org>
- Quickshell: <https://git.outfoxxed.me/quickshell/quickshell> (its README
  says where issues go)
- Qt: <https://bugreports.qt.io> (project QTBUG)
- Smithay: <https://github.com/Smithay/smithay/issues>
- niri: <https://github.com/niri-wm/niri/issues>

### Add an entry

Give it the next free ID for the project (`FF-`, `QS-`, `QT-`, or a new
prefix); never use an ID again. Add a row to the summary, and a section
with the same fields as the others. Link to the code of the workaround;
do not paste it.

## Firefox

### FF-1

**MPRIS loses the track art when a page sends the same track again.**

- **Seen:** Firefox 159.0.1, music.yandex.ru, 2026-11-10.
- **Status:** not reported.
- **What happens:** the page plays a track and Firefox publishes
  `mpris:artUrl`. After pause and play, the page sends the same track's
  metadata again (Media Session API). Firefox then publishes the metadata
  without `mpris:artUrl`, and does not add it again. Title, artist and
  album stay.
- **Expected:** the art stays, or comes back when Firefox has it again.
- **Reproduce:** play a track on music.yandex.ru. Read the metadata:
  `busctl --user get-property org.mpris.MediaPlayer2.firefox.instance_<…>
  /org/mpris/MediaPlayer2 org.mpris.MediaPlayer2.Player Metadata`
  (`busctl --user list | grep mpris` gives the name). It has
  `mpris:artUrl`. Pause and play in the page, then read it again: no
  `mpris:artUrl`.
- **Not known:** whether other sites do the same, and whether Firefox
  deletes its local copy of the image at that moment (no `firefox-mpris`
  folder was found after the art went away).
- **Workaround:** [`services/Media.qml`](../../services/Media.qml) keeps
  the last art URL of the same track; [`lib/media.js`](../../lib/media.js)
  chooses which one to show.
- **Check:** do the steps in **Reproduce**. Fixed when the second read
  still has `mpris:artUrl`.
- **When fixed:** `Services.Media.artUrl` can become
  `player?.trackArtUrl`; delete `lib/media.js` and its test.

## Quickshell

The versions are Quickshell 0.3.2 with Qt 6.12, unless an entry says
otherwise.

### QS-1

**Saving only a `.js` file does not reload the shell.**

- **Seen:** 0.3.2, 2026-11-08.
- **Status:** not reported.
- **What happens:** with file watching on, a change to a `lib/*.js` file
  that QML imports does not reload the configuration. A change to a QML
  file does.
- **Expected:** a change to any imported file reloads.
- **Reproduce:** run a `shell.qml` that imports `./a.js` and shows a value
  from it. Change the value in `a.js` and save.
- **Workaround:** restart the instance, or save a QML file that imports
  the `.js` file
  ([develop-and-test.md](../how-to/develop-and-test.md#facts-that-cost-time-once)).
- **Check:** do the steps in **Reproduce**.
- **When fixed:** remove the note from develop-and-test.md and the row in
  upgrade-quickshell.md.

### QS-2

**Hot reload cannot add a type.**

- **Seen:** 0.3.2, 2026-11-05.
- **Status:** to confirm (the reload may be designed to keep the old type
  registry).
- **What happens:** after a reload, a new QML file or a new inline
  `component` used by another file gives `X is not a type`. A restart
  works.
- **Expected:** a reload sees new files and inline components.
- **Reproduce:** run a `shell.qml`; while it runs, add `Foo.qml` next to
  it and use `Foo {}` in `shell.qml`.
- **Workaround:** `systemctl --user restart qshell` (AGENTS.md,
  develop-and-test.md, troubleshoot.md).
- **Check:** do the steps in **Reproduce**.
- **When fixed:** remove the notes.

### QS-3

**`SystemClock.date` is undefined during a reload.**

- **Seen:** 0.3.2, 2026-11-08.
- **Status:** not reported.
- **What happens:** for a short time during a configuration reload,
  bindings that read `SystemClock.date` get `undefined` (type errors in
  the log).
- **Expected:** `date` is always a valid date.
- **Reproduce:** bind `text: clock.date.getFullYear()` to a
  `SystemClock { id: clock }`, save the file a few times, and read the
  log.
- **Workaround:** `clock.date ?? new Date()` in
  [`services/Time.qml`](../../services/Time.qml).
- **Check:** remove the fallback in a scratch copy, reload a few times,
  and read the log.
- **When fixed:** remove the fallback.

### QS-4

**`FileView.watchChanges` does not watch a file that a save creates.**

- **Seen:** 0.3.2, 2026-11-08.
- **Status:** not reported.
- **What happens:** with `watchChanges: true` on a path that does not
  exist, `FileView` sets no watch. After `setText()` creates the file,
  there is still no watch: changes from other programs are not seen.
- **Expected:** the watch starts when the file comes to exist, or at the
  latest after `FileView`'s own save.
- **Reproduce:** a `FileView` on a missing path with `watchChanges: true`
  and `onFileChanged: console.log("changed")`. Call `setText("a")`, then
  `echo b > <path>` from a shell: nothing is logged.
- **Workaround:** `onSaved` turns `watchChanges` off and on again in
  [`Config.qml`](../../Config.qml).
- **Check:** do the steps in **Reproduce**.
- **When fixed:** delete the re-arm.

### QS-5

**`FileView` emits `loaded` after its own writes.**

- **Seen:** 0.3.2, 2026-11-08.
- **Status:** to confirm (it may be intended).
- **What happens:** after `setText()`, `loaded` fires again, so code that
  reads the file in `onLoaded` takes back what it just wrote.
- **Expected:** `loaded` after a read from disk only, or a way to tell
  the two apart.
- **Reproduce:** a `FileView` with
  `onLoaded: console.log("loaded")`; call `setText("x")`.
- **Workaround:** "first load only" guards in
  [`services/Notifications.qml`](../../services/Notifications.qml),
  [`services/Launcher.qml`](../../services/Launcher.qml),
  [`services/Idle.qml`](../../services/Idle.qml).
- **Check:** do the steps in **Reproduce**.
- **When fixed:** simplify the guards.

### QS-6

**Type info (`.qmltypes`) is wrong or incomplete.**

- **Seen:** 0.3.2 with Qt 6.12 qmllint, 2026-11-02 to 2026-11-08.
- **Status:** not reported. One report with the whole list is likely
  best.
- **What happens:** `qmllint` warns on correct code, because the type
  info in `/usr/lib/qt6/qml/Quickshell/**/*.qmltypes` says:
  - `PanelWindow` is not creatable (warning `uncreatable-type`);
  - `DesktopEntry.keywords` and `categories` are `QString` (at run time
    they are lists);
  - `ObjectModel` has no `values`;
  - `PopupAnchor` and its `margins` group are not resolved;
  - the attached `QsWindow.window` has no concrete type;
  - the Bluetooth and polkit types (`BluetoothAdapter`, `AuthFlow`) are
    not resolved;
  - Quickshell's screen type has no `devicePixelRatio`.
- **Expected:** lint passes on code that runs.
- **Reproduce:** `make lint` after you remove the flag or one of the
  `qmllint disable` pragmas named in the
  [Tooling and lint](../how-to/upgrade-quickshell.md#tooling-and-lint)
  rows.
- **Workaround:** `--uncreatable-type disable` in
  [`scripts/lint.sh`](../../scripts/lint.sh), `qmllint disable` pragmas,
  `var` properties, `Array.from` in [`lib/apps.js`](../../lib/apps.js).
- **Check:** grep the new `.qmltypes` for each item, for example
  `grep -n 'name: "PanelWindow"' -A5 -r /usr/lib/qt6/qml/Quickshell`.
- **When fixed:** the "If fixed" column of each row.

### QS-7

**A blur `Region { item }` ignores the item's `scale`.**

- **Seen:** 0.3.2 on niri 26.04, 2026-11-08.
- **Status:** not reported.
- **What happens:** a blur region that follows an item uses the item's
  geometry without its transform. While the launcher card zoomed in
  (`scale` animation), the blur was larger than the card, and a strip at
  its edges was not under the card.
- **Expected:** the region follows the item as drawn.
- **Reproduce:** a `PanelWindow` with a blur region on an item, and a
  `scale` animation on that item, with a niri layer rule that blurs the
  namespace.
- **Workaround:** the card only fades in, with no zoom
  ([`modules/Launcher.qml`](../../modules/Launcher.qml), `appear`).
- **Check:** add the zoom back in a scratch copy and look at the edges
  (deskctl screenshot in a nested niri).
- **When fixed:** the zoom may come back.

### QS-8

**Apps started by `DesktopEntry.execute()` or `execDetached` die with
the shell's service.**

- **Seen:** 0.3.2, 2026-11-08.
- **Status:** to confirm (it may be intended; then ask for an option to
  start in a new `app-*.scope`).
- **What happens:** the new process stays in `qshell.service`'s cgroup.
  `systemctl --user restart qshell` (or a crash with `Restart=`) kills
  every app started from the launcher.
- **Expected:** a launched app runs in its own scope, as niri's `spawn`
  does.
- **Reproduce:** call `execute()` on a `DesktopEntry`, then
  `systemctl --user status qshell`: the app is in the cgroup list.
- **Workaround:** apps start with `niri msg action spawn`
  ([`services/LauncherApps.qml`](../../services/LauncherApps.qml)).
- **Check:** do the steps in **Reproduce**.
- **When fixed:** starting natively becomes possible (optional).

### QS-9

**The lock's unlock is lost if the process quits right away.**

- **Seen:** 0.3.2 on niri 26.04, 2026-11-08.
- **Status:** not reported.
- **What happens:** `locked = false` on `WlSessionLock` followed at once
  by `Qt.quit()` can exit before the unlock reaches the compositor.
- **Expected:** the unlock is sent before the process exits, or a signal
  says it was sent.
- **Reproduce:** in a nested niri only
  ([lock screen test](../how-to/develop-and-test.md#test-the-lock-screen-in-a-nested-niri)):
  remove the timer and unlock.
- **Workaround:** a 200 ms timer before `Qt.quit()` in
  [`lock.qml`](../../lock.qml) (`quitTimer`).
- **Check:** do the steps in **Reproduce**.
- **When fixed:** quit at once, or on the signal.

### QS-10

**`ClippingRectangle` draws nothing on the offscreen platform.**

- **Seen:** 0.3.2, 2026-11-08.
- **Status:** not reported.
- **What happens:** with `QT_QPA_PLATFORM=offscreen`, a `grabToImage`
  preview shows nothing of a `ClippingRectangle` or its children. Plain
  items render.
- **Expected:** the same picture as on screen.
- **Reproduce:** grab a `ClippingRectangle` with a coloured child to an
  image under `QT_QPA_PLATFORM=offscreen`.
- **Workaround:** in a scratch copy, use `Item { clip: true }` for
  previews
  ([develop-and-test.md](../how-to/develop-and-test.md#facts-that-cost-time-once)).
- **Check:** do the steps in **Reproduce**.
- **When fixed:** remove the note.

### QS-11

**`iconPath` scales up a smaller raster icon.**

- **Seen:** 0.3.2, Qt 6.12, 2026-11-08.
- **Status:** to confirm which project: the lookup is Qt's icon theme
  code behind `Quickshell.iconPath`.
- **What happens:** for a requested size, the lookup gives the nearest
  installed size, also a smaller raster, which is then scaled up and
  blurred, while an SVG or a larger raster is installed.
- **Expected:** an SVG, or a raster at least as large as the request.
- **Reproduce:** an app with 32 px and 256 px PNG icons and no SVG, asked
  for at 96 px: the 32 px file is chosen.
- **Workaround:** [`services/IconFiles.qml`](../../services/IconFiles.qml)
  and [`lib/icons.js`](../../lib/icons.js) pick the file.
- **Check:** compare `Quickshell.iconPath(<name>, 96)` with the file
  `lib/icons.js` picks.
- **When fixed:** follow the [upgrade check for app icons](../how-to/upgrade-quickshell.md#launcher).

On the same Quickshell release, GNOME Text Editor installed while QShell
was running showed a fallback icon in the bar and Window placement.
A fresh Quickshell process loaded the correct icon by name with the same
theme settings. To check for stale lookup state, keep a process open,
install an app with a new icon name, and compare its `iconPath` result
with a fresh process. The bar and Window placement now use the same
file index as the launcher.

### QS-12

**`forceActiveFocus()` in `onVisibleChanged` has no effect.**

- **Seen:** 0.3.2, 2026-11-02.
- **Status:** to confirm which project (Quickshell's window, or Qt's
  focus on a new surface).
- **What happens:** when a surface becomes visible, `forceActiveFocus()`
  on a field inside it does not give the field focus. One event loop
  later it does.
- **Expected:** focus works in `onVisibleChanged`.
- **Reproduce:** a keyboard-focus `PanelWindow` with a `TextInput`, and
  `onVisibleChanged: if (visible) input.forceActiveFocus()`; show it and
  type.
- **Workaround:** `Qt.callLater` in
  [`modules/PolkitDialog.qml`](../../modules/PolkitDialog.qml) and
  [`modules/Launcher.qml`](../../modules/Launcher.qml).
- **Check:** remove `Qt.callLater` in a scratch copy and type (deskctl in
  a nested niri).
- **When fixed:** call it directly.

## Qt

### QT-1

**qmllint ignores the file's own qmldir when given a relative path.**

- **Seen:** Qt 6 qmllint, 2026-11-02 (now Qt 6.12).
- **Status:** not reported.
- **What happens:** `qmllint dir/File.qml` does not read `dir/qmldir`, so
  types of the same module are unresolved. With an absolute path it
  works.
- **Expected:** the same result for both paths.
- **Reproduce:** a folder with a `qmldir` (`module m`, two types), one
  type that uses the other; lint it with a relative path, then with an
  absolute path.
- **Workaround:** [`scripts/lint.sh`](../../scripts/lint.sh) passes
  absolute paths.
- **Check:** do the steps in **Reproduce**.
- **When fixed:** optional; the script may pass relative paths.

### QT-2

**`qmltestrunner` waits about 20 s at start on Wayland.**

- **Seen:** Qt 6, 2026-11-02 (now Qt 6.12).
- **Status:** not reported.
- **What happens:** under a Wayland session, `qmltestrunner` sometimes
  waits about 20 s before the first test runs.
- **Expected:** it starts at once, as with `QT_QPA_PLATFORM=offscreen`.
- **Reproduce:** `time /usr/lib/qt6/bin/qmltestrunner -input tests` in a
  niri session, a few times.
- **Workaround:** `make test` runs offscreen ([`Makefile`](../../Makefile)).
- **Check:** do the steps in **Reproduce**.
- **When fixed:** nothing to remove; offscreen stays (no display needed).

### QT-3

**The application accessibility tree omits Qt Quick `Qt::Popup` roots.**

- **Seen:** Qt 6.12.0, Quickshell 0.3.2, niri 26.04, 2026-11-13.
  Also reproduced with plain Qt Quick on the offscreen platform.
- **Status:** reported as [QTBUG-110624](https://qt-project.atlassian.net/browse/QTBUG-110624).
  Existing fix under review: [783318](https://codereview.qt-project.org/c/qt/qtbase/+/783318),
  with prerequisite [783317](https://codereview.qt-project.org/c/qt/qtbase/+/783317).
- **What happens:** `QAccessibleApplication` filters out `Qt::Popup`
  windows, but `QAccessibleQuickWindow::parent()` identifies the application
  as their accessible parent. A popup's accessible controls exist when
  queried directly, but cannot be reached through the application's children
  or a normal AT-SPI tree walk. Quickshell uses `Qt::Popup` for grabbing
  popups and `Qt::ToolTip` for non-grabbing ones; the latter can be exposed.
  This is not a blanket exclusion of Wayland `xdg_popup` surfaces.
- **Expected:** a popup that identifies the application as its accessible
  parent is reachable from that application. QWidget submenus already
  attached below menu items must not be duplicated.
- **Reproduce:** run the saved plain-Qt
  [native reproduction](../explanation/dropdown-accessibility/README.md#reproducing-the-tests).
  The visible popup has an accessible root and button, its parent is the
  application, but the application's `indexOfChild()` returns `-1` for it.
  The nested Quickshell case also demonstrates the missing AT-SPI button.
- **Workaround:** no tree fix deployed. A diagnostic application-root
  replacement includes popup roots whose accessible parent is the app:
  the grabbing-popup button then appears and its AT-SPI press works.
  One QWidget menu control test preserves its hierarchy. Retain popup
  surfaces; the layer-surface migration plan has been removed.
- **Check:** repeat both the native and nested cases. Require consistent
  parent/child traversal and a working AT-SPI button action, with no
  duplicated QWidget submenu. The diagnostic is not a production patch.
- **When fixed:** re-check the existing `PopupWindow` path. qshell still
  needs accessible roles/actions on its custom dropdown controls, and
  accessibility-triggered keyboard activation remains a separate problem.
- **Investigation:** [root cause, source references and evidence](../explanation/dropdown-accessibility/README.md#missing-popup-roots-in-qt);
  [activation without prior input](../explanation/dropdown-accessibility/README.md#accessibility-activation-without-prior-input).
- **Upstream preparation:** [comparison, validation and published comment](../explanation/dropdown-accessibility/upstream/README.md).
  Authenticated search found the existing issue and reviews. Their pair
  passes 233 accessibility tests and separate combo-box/split-button
  checks on Linux/offscreen. The parent-only candidate is insufficient;
  no fix is deployed and the exact pair's Qt Quick/AT-SPI lifecycle still
  needs qualification.
- **Progress (2026-11-13):** posted [this comment](../explanation/dropdown-accessibility/upstream/review-comment.md)
  as `svart` on 783318/1, offering to resolve conflicts, validate Qt Quick/AT-SPI
  behaviour and upload rebased patch sets. Waiting for an author/reviewer reply.
  Both changes were open on patch set 1; no rebased commit stack is prepared,
  and no patch set or vote has been submitted. See the
  [handoff and steps to resume](../explanation/dropdown-accessibility/upstream/existing-review.md#progress-and-resumption)
  when a response arrives.

### QT-4

**QML's `toLocaleString` ignores `timeZone`; there is no `Intl`.**

- **Seen:** Qt 6, 2026-11-02 (now Qt 6.12).
- **Status:** to confirm (a known limit of the JavaScript engine; search
  QTBUG for an existing report).
- **What happens:** `new Date().toLocaleString("en", { timeZone:
  "Asia/Tokyo" })` gives local time, and `Intl` is undefined.
- **Expected:** the time in the given zone, as in browsers.
- **Reproduce:** print both in a `.qml` file run with
  `/usr/lib/qt6/bin/qml`.
- **Workaround:** zone offsets from `TZ=<zone> date +%z`
  ([`services/Time.qml`](../../services/Time.qml),
  [`lib/tz.js`](../../lib/tz.js),
  [decisions.md](../explanation/decisions.md#time-zones-as-fixed-offsets)).
- **Check:** do the steps in **Reproduce**.
- **When fixed:** zone times can come from the engine.

## Smithay / niri

### SM-1

**Virtual-keyboard events bypass popup-grab input handling.**

- **Seen:** niri 26.04 with Smithay revision
  `ff5fa7df392cecfba049ffed55cdaa4e98a8e7ef`, Quickshell 0.3.2 and Qt 6.12.0,
  2026-11-13, in a nested niri with deskctl.
- **Status:** not reported; current upstream behavior has not been tested.
- **What happens:** Smithay's `zwp_virtual_keyboard_v1` key handler sends
  keys directly to the current focused surface, bypassing
  `KeyboardGrab::input()`. `PopupKeyboardGrab::input()` is where focus
  would move to the current popup. With an `OnDemand` test bar, the trace
  shows keys going to the bar, with no keyboard enter for the grabbing
  popup and no execution of its Escape handler.
- **Expected:** virtual keyboard input follows the popup keyboard grab
  and reaches the popup's controls.
- **Reproduce:** copy the saved fixtures into a scratch directory as in
  the [report](../explanation/dropdown-accessibility/README.md#reproducing-the-tests).
  In a nested niri, launch `ondemand.qml` with `WAYLAND_DEBUG=client`,
  click "Grab popup", then use `deskctl nested key Escape`. Use only
  virtual keys so a physical key cannot first move focus to the popup.
  The popup stays open; key events arrive on the bar's focused surface.
- **Workaround:** none deployed. Keep physical-key checks separate from
  deskctl results; physical keys were not tested in this investigation.
  A bar with no keyboard interactivity also loses the popup keyboard grab
  by niri policy, so use the focusable fixture to isolate this defect.
- **Check:** repeat the reproduction after updating niri/Smithay. Escape
  must reach the popup without a prior physical key, and restore focus
  correctly when the popup closes.
- **When fixed:** re-check the waiting AI agents confirmation-card Escape
  task in [todo.md](../../tasks/todo.md); this alone does not fix the
  parent layer's focus policy or accessibility-triggered activation.
- **Investigation:** [keyboard routing, source references and traces](../explanation/dropdown-accessibility/README.md#keyboard-input).

## systemd-logind

### SD-1

**A closed-lid laptop can suspend when its external monitor blanks.**

- **Seen:** systemd 262.2 and niri 26.04 with HDMI, 2026-11-25.
- **Status:** reported in [#41898](https://github.com/systemd/systemd/issues/41898).
  The upstream [fix](https://github.com/systemd/systemd/commit/1c5939da288791b4e7d638fb6296028d28b5fd1e)
  also counts a connected sleeping display when an external keyboard is present.
- **What happens:** logind 262.2 counts enabled external DRM connectors
  when it decides whether the laptop is docked. Screen power-off can
  disable the connector. While the lid is closed, logind rechecks the
  docked state and can apply the undocked lid action.
- **Expected:** the laptop stays awake on AC when its external display
  blanks and AC idle suspend is set to Never.
- **Reproduce:** with HDMI and AC connected, close the lid and let
  qshell's screen-off timeout elapse. The affected logind setup has
  `HandleLidSwitch=suspend-then-hibernate`, the default docked action,
  and no explicit external-power action. Inspect the logind journal
  for a suspend and the `Docked` property for a change.
- **Workaround:** set an explicit
  [AC lid action](configuration.md#lid-close-while-on-ac). Verified on
  2026-11-25 with the lid closed and HDMI on AC. The display came back,
  qshell unlocked successfully, and the journal recorded no system suspend.
- **Check:** after applying the workaround or upgrading to a release with
  the fix, let the HDMI display blank with the lid closed on AC.
  Wake it with the external keyboard and check the logind journal for
  suspend entries during the test.

## LocalSearch

### LS-1

**Replacing an indexed directory with a symlink can leave stale child paths.**

- **Seen:** LocalSearch 3.12.0 with GLib 2.90.2, 2026-12-04.
- **Status:** not reported.
- **What happens:** If a directory is moved while the indexer is stopped
  and a compatibility symlink takes its old path, starting the indexer
  can leave the children indexed under both paths. Unlinking the symlink
  removes its own row and leaves the old child rows. The
  [indexer](https://gitlab.gnome.org/GNOME/localsearch/-/blob/3.12.0/src/indexer/tracker-indexer.c)
  deletes descendants only for a directory deletion.
- **Expected:** Removing the old path clears the indexed descendants
  whose paths no longer resolve.
- **Reproduce:** In a private LocalSearch session and index, configure a
  recursive root containing `old/nested/example.txt`. Wait for indexing
  to finish and stop the private indexer. Within the root, create a
  symlink named `new` pointing to `new`, then exchange the two directory
  entries with `mv --no-copy --exchange old new`. Start the indexer,
  wait for indexing and unlink `old`. Query the raw
  `tracker:FileSystem` graph for `example.txt`. QShell uses that graph
  in its [file provider](../../scripts/launcher-files.py).
- **Workaround (verified):** After removing the old symlink, run
  `systemctl --user restart localsearch-3.service`. The startup scan
  cleared the orphan rows in the private index. On the laptop, the
  restart cleared all 2,873 rows under the former path. QShell's file
  provider returned one result under the new path for a previously
  duplicated document.
- **Check:** Repeat the reproduction after an upgrade. Check that the
  old child URL disappears after unlinking and that the new URL remains.


## TP-1

On the ThinkPad Edge E330 with BIOS H3ET72WW 1.09, `tlp fullcharge BAT0`
succeeds and requests the firmware defaults (start 96, stop 100).
Both sysfs threshold files then report 96. Restoring the configured 75/80
thresholds reports 75 in both files. [TLP documents the incorrect
readback](https://linrunner.de/tlp/faq/battery.html#charge-thresholds-shown-by-tlp-stat-b-do-not-correspond-to-the-configured-ones)
on the ThinkPad Edge series.

From the configured 75/80 limits, the first `tlp fullcharge BAT0`
returns status 5 because it fails to write the 96% start threshold.
The same call succeeds on the second attempt. [The power helper](../../contrib/polkit/qshell-power-profile)
retries this write error once on the E330, and [QShell](../../lib/battery.js)
interprets the 96/96 readback as the firmware default. To recheck, run
`sudo tlp setcharge BAT0`, then `sudo tlp fullcharge BAT0` on AC, and
read both threshold files. Remove each workaround once its firmware
behavior no longer reproduces.

## Quickshell floating window size applies when opened

With Quickshell 0.3.2 on Wayland, changing a visible `FloatingWindow`'s
`implicitWidth` or `implicitHeight` leaves its frame at the original size.
The [floating window proxy](https://git.outfoxxed.me/quickshell/quickshell/src/commit/783b97152a25739340845c479d539bdd2a7c4d9c/src/window/floatingwindow.hpp)
intentionally skips these resize requests while the window is visible.
To check a newer version, change either dimension in a minimal visible
`FloatingWindow` and compare the compositor-reported size before and after.
QShell recreates its Settings window when the user applies an interface
scale so the frame adopts the new dimensions.
