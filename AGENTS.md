# AGENTS.md

Guidance for agents working in this repository.

- What and why: `docs/SPEC.md`. Order of work: `tasks/plan.md`,
  `tasks/todo.md` (tick tasks there when done).
- `services/` = data singletons, no visuals. Modules import them as
  `import qs.services as Services` and write `Services.Audio.volume`:
  services and modules may share a name (Audio, Backlight). `modules/` = visuals.
  `Theme.qml` = every color, font, size. `lib/*.js` = pure logic with
  tests in `tests/`.
- Before a commit: `make check` (test + lint). Check behavior on the
  running laptop with `make run` (notifications and polkit off) or
  `make run-full` (stops the installed service meanwhile).
- The installed service loads from this repo: every saved file goes live.
  Test risky changes in a copy outside the repo
  (`QSHELL_NOTIFICATIONS=1 XDG_STATE_HOME=<tmp> qs -p <copy>`).
- Use Qt 6 tools from `/usr/lib/qt6/bin`; `/usr/bin/qmllint` and
  `/usr/bin/qmlformat` are Qt 5 and pass everything.
- `FileView.reload()` is asynchronous: read `text()` in `onLoaded`.
- Ask before changing anything in `~/work/dots`, stopping waybar or mako,
  or making system changes.
- Conventional commits: `feat(clock): ...`, `fix(tray): ...`.
