# qshell

A personal desktop shell for [niri](https://github.com/YaLTeR/niri), written
in [Quickshell](https://quickshell.org) (QML). It replaces waybar (the bar)
and mako (notifications: macOS-style popups, a notification center with
history, Do Not Disturb), is the session's polkit agent (password dialog
for apps that need admin rights), shows a volume/brightness/microphone
OSD, has a control center (Wi-Fi, Bluetooth, power mode, brightness,
volume, media, session; blueman stays installed as the pairing agent),
and draws the wallpaper, with a blurred copy in niri's overview backdrop. See [docs/SPEC.md](docs/SPEC.md).

### niri config

The volume, brightness and mic-mute binds change the value themselves and
then ask for the OSD, e.g.
`spawn "sh" "-c" "pactl set-sink-volume @DEFAULT_SINK@ +5% && qs -c qshell ipc call osd volume"`.

Two layer rules make the effects look right (niri 26.04):

```kdl
// Blurred wallpaper copy in the overview backdrop (without it, the copy
// would cover the wallpaper; or set QSHELL_WALLPAPER_BACKDROP=0).
layer-rule {
    match namespace="^qshell-backdrop$"
    place-within-backdrop true
}

// Frosted surfaces blur the windows below, not only the wallpaper
// (niri's default "xray" blur).
layer-rule {
    match namespace="^qshell-(notifications|notification-center|osd|polkit)$"
    background-effect {
        xray false
    }
}
```

Tested with: quickshell 0.3.2, Qt 6.12, niri 26.04, Arch Linux.

## Install

Needs `quickshell`, plus the tools the modules call: `iw`, `iproute2`,
`busctl` and `udevadm` (systemd), `brightnessctl`, `pactl`, `gsettings`,
`swaylock`, iwd, blueman (pairing agent and `blueman-manager`), and the
apps opened on click (`pavucontrol`, `iwgtk`, `gnome-calendar`,
`alacritty` with `htop`). The power mode switch needs the helper and
polkit rule: `sudo make install-power-helper`.

```sh
make install                                 # links this repo as the Quickshell config "qshell",
                                             # installs ~/.local/share/systemd/user/qshell.service
systemctl --user enable --now qshell.service # start now and with every niri session
```

The installed config is a link to this repo, so saving a file reloads the
running bar. Stop other bars first (`systemctl --user disable --now
waybar.service`), or two bars stack. qshell is the notification daemon:
stop and mask any other one, or D-Bus activation may start it first and
keep `org.freedesktop.Notifications` (`systemctl --user mask --now
mako.service`).

`make uninstall` removes the link and the unit (disable the unit first).

## Develop

```sh
make run      # qs -p . : a second bar from the working tree, hot reload,
              # notifications, polkit, OSD and wallpaper off (the service keeps them)
make run-full # every feature: stops the
              # service meanwhile, starts it again on exit
make check    # unit tests (lib/) and qmllint
qs -c qshell ipc show                         # IPC targets of the running shell
qs -c qshell ipc call powerprofile refresh    # e.g. after switching the profile
qs -c qshell ipc call notifications toggle    # center (also open, close, clear, toggleDnd)
qs -c qshell ipc call appearance setMode light # dark (default), auto (system color scheme), toggle
qs -c qshell ipc call wallpaper set ~/Pictures/walls/x.jpg     # saved; also: get
qs -c qshell ipc call osd volume              # OSD for niri key binds (also brightness, mic)
journalctl --user -u qshell -f                # logs of the service
```

## Documentation

- [docs/SPEC.md](docs/SPEC.md): goals, behavior, decisions, accepted differences from waybar
- [tasks/plan.md](tasks/plan.md), [tasks/todo.md](tasks/todo.md): plan and task status
- [AGENTS.md](AGENTS.md): conventions for code changes
