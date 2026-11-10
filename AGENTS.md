# AGENTS.md

Guidance for agents working in this repository.

- Docs map: `docs/README.md` (Diátaxis: tutorial, how-to, reference,
  explanation). Find a file: `docs/reference/code-map.md`. Layer rules
  and mechanisms: `docs/explanation/architecture.md`.
- What and why: `docs/SPEC.md`. Order of work: `tasks/plan.md`,
  `tasks/todo.md` (remove a task there when done; the commit is the record).
- When behavior, IPC, env vars, files or dependencies change, update the
  page named in the "Keep the docs true" table of `docs/README.md`. Link
  to code; do not paste it into docs.
- `services/` = data singletons, no visuals. Modules import them as
  `import qs.services as Services` and write `Services.Audio.volume`:
  services and modules may share a name (Audio, Backlight). `modules/` = visuals.
  `Theme.qml` = every color, font, size. `lib/*.js` = pure logic with
  tests in `tests/`.
- Before a commit: `make check` (test + lint). Check behavior on the
  running laptop with `make run` (notifications, polkit, idle files and
  real settings off) or `make run-full` (stops the installed service
  meanwhile). One commit per task, after the user agrees.
- The installed service loads from this repo: every saved file goes live.
  After each save check `journalctl --user -u qshell --since -2min`. A
  hot reload cannot add a type (new file, new inline `component`): "X is
  not a type" means `systemctl --user restart qshell`. Delete a file only
  after nothing imports it.
- Test risky changes in a scratch copy with every variable that isolates
  it (`XDG_STATE_HOME`, `QSHELL_CONFIG`, `QSHELL_IDLE=0`, feature
  switches): `docs/how-to/develop-and-test.md#test-a-risky-change-in-a-scratch-copy`.
  Start background processes with `& echo $! > pid`, stop with
  `kill $(cat pid)`; never `pkill -f` a pattern that is in your own
  command line (it kills your shell).
- Typing, clicks and screenshots: drive a scratch copy in a nested niri
  with deskctl (skill `deskctl`), never the user's session:
  `docs/how-to/develop-and-test.md#check-without-a-keyboard-or-mouse`.
  IPC, `niri msg -j layers|windows` and `grabToImage` previews still
  help. Force states in the copy only. Put what needs hands (lid, second
  monitor, hardware keys) under "Waiting for a user check" in
  `tasks/todo.md`.
- Lock screen: never start the real `qshell-lock.service` in a test (it
  locks the session). Use a nested niri (deskctl), a test PAM service and
  test units; reset `faillock --user "$USER" --reset` after a wrong-password
  test. Steps: `docs/how-to/develop-and-test.md#test-the-lock-screen-in-a-nested-niri`.
- Generated swaylock/swayidle files and units: check them without running
  them (`WAYLAND_DISPLAY=no-such-display … -C <file>`,
  `systemd-analyze --user verify`). swayidle commands run in `sh -c`:
  parenthesize after a `&&` guard.
- A workaround for a Quickshell gap gets a row in
  `docs/how-to/upgrade-quickshell.md` (and loses it when removed). After a
  `quickshell` update, follow that page.
- A bug in another project (Firefox, Quickshell, Qt, niri…) gets an
  entry in `docs/reference/third-party-bugs.md`: what happens, a
  reproduction, the workaround, how to check it is fixed.
- Use Qt 6 tools from `/usr/lib/qt6/bin`; `/usr/bin/qmllint` and
  `/usr/bin/qmlformat` are Qt 5 and pass everything.
- `FileView.reload()` is asynchronous: read `text()` in `onLoaded`.
  `watchChanges` only watches a file that exists (re-arm after the first
  save). Singletons are created on first use: an `IpcHandler` inside one
  needs a reference from `shell.qml`. More:
  `docs/how-to/develop-and-test.md#facts-that-cost-time-once`.
- qmllint: inline components cannot use the file's ids (pass properties);
  do not name a property like an `Item` member (`left`).
- Ask before changing anything in `~/work/dots`, stopping or masking user
  services, or making system changes (root: give the user the command to
  run with `! sudo …`). Restarting `qshell.service` to load a change is
  fine; say so.
- Conventional commits: `feat(clock): ...`, `fix(tray): ...`.
