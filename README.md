# qshell

A personal desktop shell for [niri](https://github.com/YaLTeR/niri), written
in [Quickshell](https://quickshell.org) (QML). It replaces waybar today and
mako next (see [tasks/plan.md](tasks/plan.md)).

Tested with: quickshell 0.3.2, Qt 6.12, niri 26.04, Arch Linux.

## Install

Needs `quickshell`, plus the tools the modules call: `iw`, `iproute2`,
`brightnessctl`, `udevadm` (systemd), and the apps opened on click
(`pavucontrol`, `iwgtk`, `gnome-calendar`).

```sh
make install                                 # links this repo as the Quickshell config "qshell",
                                             # installs ~/.local/share/systemd/user/qshell.service
systemctl --user enable --now qshell.service # start now and with every niri session
```

The installed config is a link to this repo, so saving a file reloads the
running bar. Stop other bars first (`systemctl --user disable --now
waybar.service`), or two bars stack.

`make uninstall` removes the link and the unit (disable the unit first).

## Develop

```sh
make run      # qs -p . : a second bar from the working tree, hot reload
make run-notifications   # same, plus the notification daemon (in development);
                         # stops mako, which D-Bus starts again afterwards
make check    # unit tests (lib/) and qmllint
qs -c qshell ipc show                         # IPC targets of the running shell
qs -c qshell ipc call powerprofile refresh    # e.g. after switching the profile
journalctl --user -u qshell -f                # logs of the service
```

## Documentation

- [docs/SPEC.md](docs/SPEC.md): goals, behavior, decisions, accepted differences from waybar
- [tasks/plan.md](tasks/plan.md), [tasks/todo.md](tasks/todo.md): plan and task status
- [AGENTS.md](AGENTS.md): conventions for code changes
