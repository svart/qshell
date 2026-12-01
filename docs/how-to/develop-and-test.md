# How to develop and test a change

The installed service loads its QML from this repo. **Every file you save
goes live in the running shell.** Choose the way to run your change by
its risk.

## Pick an instance

| Situation | Run | What runs |
|---|---|---|
| bar, dropdowns, control center | `make run` | a second bar from the working tree; notifications, polkit, OSD, wallpaper, and window placement off (the service keeps them) |
| notifications, polkit, OSD, wallpaper | `make run-full` | every feature; stops the service while it runs, starts it again on exit or Ctrl-C |
| a change that can break startup, or touches saved state | a scratch copy (below) | an instance that cannot hurt the daily shell |

Both `make` targets hot-reload on save. Stop them with Ctrl-C.

## Rebuild the Earth wallpaper shader

The compiled shader ships beside its source, so QShell can draw the map
on first launch without build tools or a network connection. After editing
the GLSL, run Qt 6's shader baker from the repository root:

```sh
/usr/lib/qt6/bin/qsb --glsl '100 es,120,150' \
  -o assets/earth/shade.frag.qsb assets/earth/shade.frag
```

## Test a risky change in a scratch copy

Use a copy outside the repo and temporary folders, so the daily shell,
its settings and its saved state stay safe:

```sh
s=$(mktemp -d)
rsync -a --exclude .git ~/qshell/ $s/copy/      # your clone of the repo
QSHELL_NOTIFICATIONS=0 QSHELL_POLKIT=0 QSHELL_OSD=0 QSHELL_WALLPAPER=0 \
QSHELL_IDLE=0 QSHELL_WINDOW_PLACEMENT=0 QSHELL_CONFIG=$s/config.json XDG_STATE_HOME=$s/state \
    qs -p $s/copy > $s/log 2>&1 &
echo $! > $s/pid
qs -p $s/copy ipc call settings open          # IPC to the copy
kill $(cat $s/pid)                            # stop it
```

What each variable keeps away from the daily shell:

| Variable | Keeps safe |
|---|---|
| `XDG_STATE_HOME` | `wallpaper.json`, `notifications.json`, `window-placement.json` |
| `QSHELL_WINDOW_PLACEMENT=0` | the live compositor from test placement actions |
| `QSHELL_CONFIG` | `~/.config/qshell/config.json` |
| `QSHELL_IDLE=0` | `swayidle.conf` and the real `qshell-idle.service`: with it on, the copy restarts that unit after each write |
| `XDG_CONFIG_HOME` | `swayidle.conf` only (the copy still restarts the real unit) |

Nothing keeps the light/dark mode apart: it is the system color scheme,
so the theme tile or `appearance` IPC in a copy changes it for the
daily shell and every app.
| `QSHELL_NOTIFICATIONS=0` | `org.freedesktop.Notifications`: only one process can own it; to test the daemon, stop the service first (`systemctl --user stop qshell`) and start it again after |

Stop background processes by their PID. Do not use `pkill -f <path>`:
the pattern also matches the shell that runs the `pkill`, and that shell
dies with it.

## When the running shell does not take a change

A hot reload cannot add a type: a new file in `components/` or
`modules/`, or a new inline `component`, gives "X is not a type" and the
shell keeps the old version. After every save, look at the log:

```sh
journalctl --user -u qshell --since -2min | grep -E 'ERROR|Loaded'
```

If a fresh `qs -p <copy>` loads but the service does not, restart it:
`systemctl --user restart qshell` (a few seconds without the bar).

Delete a file only after no file imports it: the live shell reloads
between your edits, and a missing import breaks that reload.

## Check without a keyboard or mouse

An agent cannot use the user's keyboard and mouse, and must not drive
the user's desktop for a test. It drives a **nested niri** instead, with
[deskctl](../../../deskctl/README.md) (`~/work/my-projects/deskctl`;
Claude Code loads its `deskctl` skill): a niri as a window on its own
workspace, with screenshots, clicks, typing and key combos that never
reach the user's session.

```sh
s=$(mktemp -d)
rsync -a --exclude .git ./ $s/copy/
deskctl nested start                          # waits for its sockets
cd $s/copy && QSHELL_NOTIFICATIONS=0 QSHELL_POLKIT=0 QSHELL_OSD=0 \
  QSHELL_WALLPAPER=0 QSHELL_IDLE=0 QSHELL_LAUNCHER=0 QSHELL_NIRI_THEME=0 QSHELL_WINDOW_PLACEMENT=0 \
  XDG_STATE_HOME=$s/state QSHELL_CONFIG=$s/config.json \
  deskctl nested run -- qs -p .               # prints {"pid", "log"}
deskctl nested layers                         # qshell-bar is there
deskctl nested shot --scale 0.5 $s/all.png    # prints the pixel → logical mapping
deskctl nested click --at 1170,18             # logical = region.x + pixel / scale
deskctl nested type 'text'; deskctl nested key ctrl+a Return
deskctl nested shot --region 1100,0,1138x200 $s/detail.png
deskctl nested stop
```

- The nested output is about the screen's size (2238×1362 here) and has
  no niri binds. Keys from deskctl reach the focused client only, never
  niri binds: use `deskctl nested action …` for those.
- Dropdowns and tooltips draw inside an existing surface
  (`qshell-bar`): `layers` does not list them, a screenshot shows them.
- deskctl's keys do not reach the current dropdowns (Escape, typing in
  a field). niri withholds a keyboard grab when the parent layer cannot
  receive keyboard focus. Even with a focusable test bar, virtual keys
  bypass popup-grab handling in niri 26.04's pinned Smithay
  ([SM-1](../reference/third-party-bugs.md#sm-1)). Clicks work. Keep
  physical-key behavior separate from this automation limit; see the
  [keyboard investigation](../explanation/dropdown-accessibility/README.md#keyboard-input).
- The copy's output (QML warnings, `console.log`) is in the `log` that
  `run` prints.
- Find and press qshell's own controls by name instead of by pixels:
  `deskctl nested a11y find --app <qs pid> --role button --name Clock`,
  then `deskctl nested a11y act <id>`; `set-text` fills the launcher's
  `Search` field. Grabbing popups are missing from the tree
  ([QT-3](../reference/third-party-bugs.md#qt-3)); non-grabbing popups can
  be exposed, but qshell's dropdown controls still lack accessible
  roles/actions. Use screenshots and clicks for those controls until
  fixed. Reproductions and evidence:
  [dropdown accessibility investigation](../explanation/dropdown-accessibility/README.md).
- To see a different state, force it in the copy (below) or through the
  real source: `deskctl nested run -- <app>` for windows, IPC for the rest.
- The bar of the daily shell shows a purple pointer while a nested niri
  runs, and a red one while anything drives the user's session.

Other ways to check, without a nested niri:

- **IPC.** Open, toggle and show through `qs -c qshell ipc call …`
  (`settings open`, `keepawake toggle`, `osd volume`). A feature that
  needs a check often deserves an IPC call anyway (a key bind can use it).
- **Placement.** `niri msg -j layers` gives each layer surface's
  namespace and output; `niri msg -j windows` gives a window's title,
  app id and whether it floats.
- **A preview rendered to an image**, for one `Item` without a shell
  around it. Run it with `QT_QPA_PLATFORM=offscreen`: nothing opens on
  the screen and nothing takes the keyboard. `qs` warns that Wayland is
  present; for a plain Item that is fine. `modules/LauncherCard.qml` and
  `modules/LockView.qml` are Items for this:

  ```qml
  // <copy>/preview.qml, run with: qs -p <copy>/preview.qml
  ShellRoot {
      settings.watchFiles: false
      Timer {
          interval: 1500; running: true
          onTriggered: view.grabToImage(r => { r.saveToFile("/tmp/x/view.png"); Qt.quit(); })
      }
      FloatingWindow {
          implicitWidth: 420; implicitHeight: 300
          Rectangle {          // the grab has no window background
              id: view
              anchors.fill: parent
              color: "#2a2a30"
              // the item under test, e.g. Tile { … } or LockView { … }
          }
      }
  }
  ```

  Visual items that live in special windows (the lock surface) are plain
  `Item`s for this reason (`modules/LockView.qml`).
- **Forced states, in the copy only.** Change the copy with `sed` (an
  initial `text:` in a field) or set singleton properties from a `Timer`
  in the preview file (`Services.CapsLock.on = true`). Never in the repo.

The lid, a second monitor and real hardware keys (volume, brightness)
stay for the user: list them under "Waiting for a user check" in
`tasks/todo.md`.

## Test the lock screen in a nested niri

Never start the real `qshell-lock.service` in a test: it locks the
session. Lock a nested niri instead (deskctl, above). Write each KDL child
node on its own line: niri 26.04 does not parse `a { b }` on one line.

```sh
cat > $s/nested.kdl <<'EOF'
input {
    keyboard {
        xkb {
            layout "us,ru"
        }
    }
}
hotkey-overlay {
    skip-at-startup
}
EOF
deskctl nested start --config $s/nested.kdl   # prints pid, WAYLAND_DISPLAY, NIRI_SOCKET
deskctl nested run -- qs -p $s/copy/lock.qml
deskctl nested type 'password'; deskctl nested key Return
```

- **Evidence** is in the nested log (`$XDG_RUNTIME_DIR/deskctl/nested.log`): `locking session`, `unlocking
  session`, `locking session (replacing existing dead lock)` (a new
  locker after a crash). `$XDG_RUNTIME_DIR/qshell-lock.secure` appears
  when the lock is in place. niri ignores screenshot requests while
  locked: check the look with a preview of `LockView` instead.
- **Unlock without typing.** In the copy, point `services/Auth.qml` at a
  test PAM service that accepts anything (`config: "permit"`,
  `configDirectory: "<dir>"`, with `<dir>/permit` holding
  `auth required pam_permit.so` and `account required pam_permit.so`),
  and submit from a `Timer` in `LockView`.
- **A wrong password** through the real `login` service adds a failure
  to your faillock count. The user owns the tally file, so clear it
  after: `faillock --user "$USER" --reset`.
- **The systemd side** (wait for the lock, `OnFailure=` fallback): copy
  both units into `~/.config/systemd/user` under test names, add
  `Environment=WAYLAND_DISPLAY=… NIRI_SOCKET=…` (from `deskctl nested
  status`), point `ExecStart` at the copy, `systemctl --user
  daemon-reload`, test. Then remove them, `reset-failed`, `daemon-reload`,
  and `deskctl nested stop`.

## Check generated files without running them

- **swaylock** reads its config, then fails to connect and exits:
  `WAYLAND_DISPLAY=no-such-display swaylock -C <file>`. An unknown option
  prints an error. (`-h` exits before the config is read: no check.)
- **swayidle** prints every event and command:
  `WAYLAND_DISPLAY=no-such-display swayidle -d -C <file>`.
- **Idle timeouts for real:** run a separate swayidle with harmless
  commands, `timeout 7 swayidle -C test.conf` with
  `timeout 3 'echo idle >> out'`. You give no input meanwhile, so the
  session goes idle. With Awake on (`keepawake toggle`) nothing fires.
- **The lid with Awake on:** the lid is logind's, not swayidle's. Awake
  holds a `handle-lid-switch` block inhibitor (`systemd-inhibit --list`
  shows it while on); a `sleep` blocker would not stop the lid
  (`LidSwitchIgnoreInhibited` defaults to yes).
- swayidle runs each command with `sh -c`: `check && a || b` runs `b`
  when the check fails. Put the command in parentheses.
- **systemd units:** `systemd-analyze --user verify <unit>`. In `Exec…=`
  lines write `$$` for a shell `$`.

## Facts that cost time once

- Saving only a `lib/*.js` file does not reload the shell (Quickshell
  0.3.2): restart the instance, or save a QML file that imports it.
- An offscreen preview (`QT_QPA_PLATFORM=offscreen`) draws nothing of a
  `ClippingRectangle` (a shader; plain items render). To see what is in
  one, swap it for an `Item { clip: true }` in the copy.
- An `Image` or `IconImage` whose `sourceSize` follows its `width` is
  first asked for at size 0: a raster is decoded at full size, then
  again; an SVG renders at its natural size ("buffer size is too big").
  Use a fixed size, or no source until the size is known.
- QML singletons are created on first use. An `IpcHandler` in a
  singleton exists only after something references it: `shell.qml`
  binds a property to such singletons.
- Right after start an IPC read can still return defaults: `FileView`
  loads asynchronously.
- `FileView { watchChanges: true }` watches only a file that exists; after
  the first save, set the watch again (`Config.qml`).
- qmllint: an inline `component` cannot use ids of the enclosing file
  (pass properties in); a property named like an `Item` member (`left`)
  fails.
- A visible `PanelWindow` that changes `screen` gets a new surface; keep
  its screen while it shows (`components/FocusedPanelWindow.qml`).
- `bc` is not installed: use shell arithmetic (`$(( … ))`).

## Run the checks

```sh
make test    # unit tests for lib/ (offscreen, no display needed)
make lint    # Qt 6 qmllint, zero warnings allowed
make check   # both; run before every commit
make fmt     # qmlformat over all QML files
```

`make lint` must print nothing. Why the lint needs a wrapper script:
[Dependencies](../reference/dependencies.md#qt-tooling).

## Read the logs

```sh
journalctl --user -u qshell -f    # the installed service
```

`make run` prints its log in the terminal. Quickshell also saves each
instance's log under `/run/user/$UID/quickshell/by-id/`.

## Poke a running shell

```sh
qs -c qshell ipc show                         # targets and functions
qs -c qshell ipc call notifications toggle    # call one
```

For a `make run` instance use `qs -p . ipc …` from the repo. Full list:
[Commands](../reference/commands.md#ipc).

## Commit

1. `make check` passes.
2. You checked the behavior in a running shell.
3. You updated the doc page that describes the changed fact
   ([table](../README.md#keep-the-docs-true)) and removed the task from
   `tasks/todo.md`; checks only the user can do go under "Waiting for a
   user check".
4. Conventional commit: `feat(clock): …`, `fix(tray): …`, `docs: …`.
