# How to add a widget

This guide is the checklist for a new piece of the shell: a data source
and its visual. For a guided first run, do the
[tutorial](../tutorial/first-widget.md) first.

## 1. Choose the data path

Prefer a native Quickshell API. Use an external process only when there is
no native API or the native path needs a system change. Common choices:

| Data | Use |
|---|---|
| a file in `/proc` or `/sys` | `FileView` + `Timer` (these files send no change events) |
| a D-Bus service with a Quickshell module (UPower, PipeWire, MPRIS, BlueZ, tray, notifications, polkit) | that module |
| a stream of events from a tool | a long-running `Process` with `SplitParser` |
| niri state | `Services.Niri` (one event stream for the whole shell) |
| a one-shot command | `Process` + `StdioCollector` |

See [Design decisions](../explanation/decisions.md#native-first) for the
reasoning, and [Code map](../reference/code-map.md#services) for how the
existing services do it.

## 2. Put parsing and formatting in `lib/`

- New file `lib/<name>.js` with `.pragma library` and no QML imports.
- New test `tests/tst_<name>.qml` (`TestCase`, `compare`). Feed it real
  sample output from the tool or file, including empty and broken input.
- `make test`.

## 3. Write the service

- `services/<Name>.qml`, `pragma Singleton`, root `Singleton`.
- Expose raw values (numbers, states) as properties and actions as plain
  functions. No visuals, no display strings.
  Read `Theme` only for a timing or a default value, never for a look.
- With `FileView`, read the text in `onLoaded`: `reload()` is
  asynchronous.
- A long-running `Process` must restart itself when it exits (see the
  monitors in `services/Backlight.qml` or `Appearance.qml`).
- A first line comment says what the service reads and how often.

## 4. Write the module

- `modules/<Name>.qml` (or a component in `components/` if several
  modules share it).
- `import qs` (Theme, Features), `import qs.components`,
  `import qs.services as Services`. The prefix matters: a service and a
  module may have the same name.
- No literal colors, fonts or sizes: add them to `Theme.qml`.
- For a bar button use `components/BarButton.qml`; for a dropdown use
  `components/Dropdown.qml` and open it with `Menus.toggle(…)` from the
  click handler.
- Give everything clickable an accessibility role, name and press action
  (`Accessible.role`, `Accessible.name`, `Accessible.onPressAction`; on a
  `BarButton` set `accessibleName`). A press action on a bar item that
  opens a menu goes through `Menus.accessiblePress(…)`.
  [UI reference: Accessibility](../reference/ui.md#accessibility).

## 5. Place it

- On the bar: add it to the left, center or right part of `Bar.qml`.
- In the control center: add it to `modules/ControlCenter.qml`.
- A whole new surface (its own window): load it from `shell.qml`, behind a
  feature switch if it owns a system role
  ([How to add an optional feature](add-an-optional-feature.md)).

## 6. Check and document

- `make check`, then check it in a running shell against the real data
  source (same value, same update speed).
- Update [reference/ui.md](../reference/ui.md),
  [reference/code-map.md](../reference/code-map.md), and
  [reference/dependencies.md](../reference/dependencies.md) if you added
  an external tool.
