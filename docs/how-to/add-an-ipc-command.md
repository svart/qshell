# How to add an IPC command

IPC lets scripts and niri binds call into the running shell:
`qs -c qshell ipc call <target> <function> [args]`.

1. Put the `IpcHandler` in the service that owns the state, not in a
   module. A module may not exist (feature off, screen gone).
2. Reuse the service's target if it has one; give a new service a short
   lowercase target named after it.
3. Declare argument and return types. Quickshell only exposes typed
   functions:

   ```qml
   IpcHandler {
       target: "example"

       function set(value: string): string { return root.set(value); }
       function refresh(): void { root.refresh(); }
   }
   ```

4. Do not name a function `show`: `qs ipc show` is a built-in command.
   The OSD uses `volume`, `brightness`, `mic` for this reason.
5. Check input in the function. IPC is a public entry point for any
   process of the user.
6. Try it on a dev instance: `qs -p . ipc show`, then
   `qs -p . ipc call example refresh`.
7. Add a row to [Commands](../reference/commands.md#ipc).
