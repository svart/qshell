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

Use a copy outside the repo and a temporary state folder, so the daily
shell and its notification history stay safe:

```sh
cp -r ~/qshell /tmp/qshell-try      # your clone of the repo
tmp=$(mktemp -d)
QSHELL_NOTIFICATIONS=1 XDG_STATE_HOME=$tmp qs -p /tmp/qshell-try
```

Only one process can own `org.freedesktop.Notifications`. To test the
daemon in the copy, stop the service first
(`systemctl --user stop qshell`) and start it again after.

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
   ([table](../README.md#keep-the-docs-true)) and ticked the task in
   `tasks/todo.md` if there is one.
4. Conventional commit: `feat(clock): …`, `fix(tray): …`, `docs: …`.
