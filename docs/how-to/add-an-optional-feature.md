# How to add an optional feature

A feature that takes a system role (a D-Bus name, an agent slot, a shared
state file, a full-screen layer) must have an off switch. Then `make run`
can start a second instance that does not fight the installed service.

1. Add a property to `Features.qml`, on by default:
   `readonly property bool example: Quickshell.env("QSHELL_EXAMPLE") !== "0"`.
2. Create the feature only when the switch is on:
   - a surface: wrap it in a `LazyLoader { active: Features.example }` in
     `shell.qml`;
   - a part of the bar or control center: use a `Loader` with
     `active: Features.example`.

   With the switch off, nothing may reference the feature's service:
   referencing a singleton creates it.
3. Decide what the dev instances do. Add `QSHELL_EXAMPLE=0` to the `run`
   target in the `Makefile` if the feature takes a system role, and
   `QSHELL_EXAMPLE=1` to `run-full`.
4. Add a row to
   [Configuration and files](../reference/configuration.md#environment-variables).
