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
  running laptop with `make run` (notifications and polkit off) or
  `make run-full` (stops the installed service meanwhile).
- The installed service loads from this repo: every saved file goes live.
  Test risky changes in a copy outside the repo
  (`QSHELL_NOTIFICATIONS=1 XDG_STATE_HOME=<tmp> qs -p <copy>`).
- Use Qt 6 tools from `/usr/lib/qt6/bin`; `/usr/bin/qmllint` and
  `/usr/bin/qmlformat` are Qt 5 and pass everything.
- `FileView.reload()` is asynchronous: read `text()` in `onLoaded`.
- Ask before changing anything in `~/work/dots`, stopping or masking user
  services, or making system changes.
- Conventional commits: `feat(clock): ...`, `fix(tray): ...`.
