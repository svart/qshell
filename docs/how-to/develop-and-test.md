# How to develop and test a change

The installed service loads its QML from this repo. **Every file you save
goes live in the running shell.** Choose the way to run your change by
its risk.

## Pick an instance

| Situation | Run | What runs |
|---|---|---|
| bar, dropdowns, control center | `make run` | a second bar from the working tree; notifications, polkit, OSD and wallpaper off (the service keeps them) |
| notifications, polkit, OSD, wallpaper | `make run-full` | every feature; stops the service while it runs, starts it again on exit or Ctrl-C |
| a change that can break startup, or touches saved state | a scratch copy (below) | an instance that cannot hurt the daily shell |

Both `make` targets hot-reload on save. Stop them with Ctrl-C.

## Test a risky change in a scratch copy

Use a copy outside the repo and temporary folders, so the daily shell,
its settings and its saved state stay safe:

```sh
s=$(mktemp -d)
rsync -a --exclude .git ~/qshell/ $s/copy/      # your clone of the repo
QSHELL_NOTIFICATIONS=0 QSHELL_POLKIT=0 QSHELL_OSD=0 QSHELL_WALLPAPER=0 \
QSHELL_IDLE=0 QSHELL_CONFIG=$s/config.json XDG_STATE_HOME=$s/state \
    qs -p $s/copy > $s/log 2>&1 &
echo $! > $s/pid
qs -p $s/copy ipc call settings open          # IPC to the copy
kill $(cat $s/pid)                            # stop it
```

What each variable keeps away from the daily shell:

| Variable | Keeps safe |
|---|---|
| `XDG_STATE_HOME` | `wallpaper.json`, `notifications.json` |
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

An agent has no input tools here (no `wtype`, `ydotool`). What still
works:

- **IPC.** Open, toggle and show through `qs -c qshell ipc call …`
  (`settings open`, `keepawake toggle`, `osd volume`). A feature that
  needs a check often deserves an IPC call anyway (a key bind can use it).
- **Placement.** `niri msg -j layers` gives each layer surface's
  namespace and output; `niri msg -j windows` gives a window's title,
  app id and whether it floats.
- **A preview rendered to an image.** niri may tile a new window off the
  visible area, so `grim` misses it. Let the preview save itself and quit.
  Run it with `QT_QPA_PLATFORM=offscreen`: nothing opens on the screen and
  nothing takes the keyboard (a surface with exclusive keyboard focus, such
  as the launcher, catches whatever the user types meanwhile). `qs` warns
  that Wayland is present; for a plain Item that is fine.
  `modules/LauncherCard.qml` and `modules/LockView.qml` are Items for this:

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

Typing, clicks, the lid and a second monitor stay for the user: list them
under "Waiting for a user check" in `tasks/todo.md`.

## Test the lock screen in a nested niri

Never start the real `qshell-lock.service` in a test: it locks the
session. Run a nested niri instead; it opens as a window and has its own
Wayland and IPC sockets.

```sh
cat > $s/nested.kdl <<'EOF'
input { keyboard { xkb { layout "us,ru" } } }
hotkey-overlay { skip-at-startup }
EOF
niri -c $s/nested.kdl > $s/nested.log 2>&1 &
echo $! > $s/nested.pid
ls $XDG_RUNTIME_DIR | grep "niri.wayland-.*\.$(cat $s/nested.pid)\.sock"   # → niri.wayland-2.<pid>.sock
WAYLAND_DISPLAY=wayland-2 NIRI_SOCKET=$XDG_RUNTIME_DIR/niri.wayland-2.<pid>.sock \
    qs -p $s/copy/lock.qml &
```

- **Evidence** is in the nested log: `locking session`, `unlocking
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
  `Environment=WAYLAND_DISPLAY=wayland-2 NIRI_SOCKET=…`, point
  `ExecStart` at the copy, `systemctl --user daemon-reload`, test. Then
  remove them, `reset-failed`, `daemon-reload`, and stop the nested niri
  by its PID.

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
