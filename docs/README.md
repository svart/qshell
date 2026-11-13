# qshell documentation

The documents follow [Diátaxis](https://diataxis.fr/): each one has one
job. Pick the column that matches what you need now.

| I want to… | Kind | Start with |
|---|---|---|
| learn how qshell code fits together, by building something | Tutorial | [Your first bar widget](tutorial/first-widget.md) |
| get a specific job done | How-to guide | [list below](#how-to-guides) |
| look up a fact (a command, a click, a file, a service) | Reference | [list below](#reference) |
| understand why it is built this way | Explanation | [list below](#explanation) |

## Tutorial

- [Your first bar widget](tutorial/first-widget.md): add an uptime value
  to the bar in a safe copy of the repo: pure logic with a test, a
  service, a module.

## How-to guides

- [How to configure niri for qshell](how-to/configure-niri.md): key binds,
  layer rules for blur and the overview backdrop.
- [How to develop and test a change](how-to/develop-and-test.md): dev
  instance, full instance, an isolated scratch copy, checks without a
  keyboard (deskctl in a nested niri, IPC, previews to images), the lock
  screen in a nested niri, generated files, checks, logs.
- [How to add a widget](how-to/add-a-widget.md): the checklist for a new
  data source and its visual.
- [How to add an IPC command](how-to/add-an-ipc-command.md)
- [How to add an optional feature](how-to/add-an-optional-feature.md):
  a `QSHELL_*` switch.
- [How to change the look](how-to/change-the-look.md): colors, sizes,
  fonts, icons, light and dark.
- [How to fix common problems](how-to/troubleshoot.md)
- [How to check a new Quickshell release](how-to/upgrade-quickshell.md):
  what to run after an update, and every workaround to re-check.

## Reference

- [User interface](reference/ui.md): every element, what it shows, what
  each click and scroll does.
- [Commands](reference/commands.md): `make` targets and IPC calls.
- [Configuration and files](reference/configuration.md): environment
  variables, state files, installed files, settings in `Theme.qml`.
- [Code map](reference/code-map.md): every directory, service and module,
  with its data source and update method.
- [Dependencies](reference/dependencies.md): runtime tools, who needs
  them, tested versions, Qt tooling facts.
- [Third-party bugs](reference/third-party-bugs.md): defects found in
  Firefox, Quickshell, Qt and others, the workaround in qshell, how to
  re-check them and report them upstream.

## Explanation

- [Architecture](explanation/architecture.md): the layers, data flow,
  the `qs` module, dropdowns and menus, the two running instances.
- [Design decisions](explanation/decisions.md): native first, key binds
  outside the shell, iwd, the power helper, testing.
- [Notifications](explanation/notifications.md): lifecycle, popups vs the
  center, history and privacy.
- [Dropdown accessibility investigation](explanation/dropdown-accessibility/README.md):
  Qt popup-tree filtering, qshell control semantics, activation constraints
  and virtual-keyboard routing; reproductions and evidence.

## Project

- [SPEC.md](SPEC.md): objective, scope, requirements, native-vs-external
  sources, known limits, code style, boundaries.
- [../tasks/plan.md](../tasks/plan.md), [../tasks/todo.md](../tasks/todo.md):
  work planning and task status.
- [../AGENTS.md](../AGENTS.md): rules for coding agents.

## Keep the docs true

Code is the truth for behavior. Docs describe it without copying it. When
a change lands, update the page that describes the changed fact:

| You changed… | Update |
|---|---|
| a click, scroll, label or threshold users see | [reference/ui.md](reference/ui.md) |
| an `IpcHandler` or a `make` target | [reference/commands.md](reference/commands.md) |
| a `QSHELL_*` variable, a state file, an installed file | [reference/configuration.md](reference/configuration.md) |
| a new or removed service, module, or `lib/` file | [reference/code-map.md](reference/code-map.md) |
| a new external command or package | [reference/dependencies.md](reference/dependencies.md), README install line |
| a layer namespace or a niri action | [how-to/configure-niri.md](how-to/configure-niri.md) |
| a workaround for a Quickshell gap (added or removed) | [how-to/upgrade-quickshell.md](how-to/upgrade-quickshell.md#checklist) |
| a bug found in another project, or its upstream status | [reference/third-party-bugs.md](reference/third-party-bugs.md) |
| the layering rules or a cross-cutting mechanism | [explanation/architecture.md](explanation/architecture.md) |
| a requirement, the scope, or a known limit | [SPEC.md](SPEC.md) |

Do not paste QML or JS from the repo into docs: link to the file. Short
illustrative snippets in the tutorial and how-to guides are fine.
