# How to configure niri for qshell

This guide shows the niri config that qshell expects, in
`~/.config/niri/config.kdl`. Check a change with `niri validate`; niri
reloads its config by itself.

## Start qshell with the session

`make install` puts `qshell.service` in `~/.local/share/systemd/user`
with `WantedBy=niri.service`. Enable it once:

```sh
systemctl --user enable --now qshell.service
```

## Bind the volume, brightness and mic keys

The keys must work when the shell is down, so niri changes the value
itself and only then asks qshell to show the OSD. One bind per kind:

```kdl
XF86AudioRaiseVolume  allow-when-locked=true { spawn "sh" "-c" "pactl set-sink-volume @DEFAULT_SINK@ +5% && qs -c qshell ipc call osd volume"; }
XF86AudioLowerVolume  allow-when-locked=true { spawn "sh" "-c" "pactl set-sink-volume @DEFAULT_SINK@ -5% && qs -c qshell ipc call osd volume"; }
XF86AudioMute         allow-when-locked=true { spawn "sh" "-c" "pactl set-sink-mute @DEFAULT_SINK@ toggle && qs -c qshell ipc call osd volume"; }
XF86AudioMicMute      allow-when-locked=true { spawn "sh" "-c" "pactl set-source-mute @DEFAULT_SOURCE@ toggle && qs -c qshell ipc call osd mic"; }
XF86MonBrightnessDown allow-when-locked=true { spawn "sh" "-c" "brightnessctl set 5%- && qs -c qshell ipc call osd brightness"; }
XF86MonBrightnessUp   allow-when-locked=true { spawn "sh" "-c" "brightnessctl set +5% && qs -c qshell ipc call osd brightness"; }
```

The OSD functions are listed in
[Commands](../reference/commands.md#ipc).

## Bind the lock key

The same command as swayidle and the Lock button: qshell's lock screen,
swaylock if it cannot start.

```kdl
Super+Alt+L { spawn "sh" "-c" "systemctl --user start qshell-lock.service || swaylock -f -c 000000"; }
```

## Bind the notification center

```kdl
Mod+N       { spawn "qs" "-c" "qshell" "ipc" "call" "notifications" "toggle"; }
Mod+Shift+N { spawn "qs" "-c" "qshell" "ipc" "call" "notifications" "toggleDnd"; }
```

## Bind the launcher

```kdl
Mod+D { spawn "sh" "-c" "qs -c qshell ipc call launcher toggle || wofi -S drun"; }
```

If the shell is down, the IPC call fails and wofi opens instead (like the
lock bind's swaylock fallback). Drop the `|| wofi …` part if wofi is not
installed.

## Bind the automation stop key

[deskctl](../reference/dependencies.md#testing-tools) drives the desktop for coding
agents. While `$XDG_RUNTIME_DIR/deskctl/stop` exists it refuses all input
on the session, and the bar's automation indicator shows a crossed-out
pointer. One key toggles the file:

```kdl
Mod+Shift+Escape allow-inhibiting=false hotkey-overlay-title="Forbid/allow automation" { spawn "sh" "-c" r#"f="$XDG_RUNTIME_DIR/deskctl/stop"; if [ -e "$f" ]; then rm -f "$f"; else mkdir -p "${f%/*}" && : > "$f"; fi"#; }
```

## Remember window placement

Open **Settings → Window placement** and use **Add app** to search
installed or open apps by name. Qshell remembers placement for the apps
on this list. Windows that share a niri app ID share its saved placement.
Use the trash button to remove an app.

Turn on **Open floating** next to an app to have future windows open
floating. Niri reads these rules from the same
[generated include](#theme-the-window-switcher) as the switcher theme.
Move any app-wide floating rule for that app out of your niri config
so the switch can control its opening mode. Title-specific rules, such
as Firefox Picture-in-Picture, can stay in niri.

Qshell remembers the last floating position and size for each app when
you move or resize its window. When a new window starts floating or
first switches from tiling to floating, qshell restores that geometry.
Niri handles subsequent switches back to floating for the same window.

Qshell also remembers the monitor and size in tiling mode. If a saved
monitor is unavailable, qshell uses the monitor where the window already
is and scales the saved geometry to fit. On the first switch to tiling
with no saved tiled geometry, qshell requests 50% width and 70% height.
Niri centers the active column horizontally and sets the vertical
position. A column shared with other windows keeps its existing size.

## Theme the window switcher

niri's recent-windows switcher (Alt+Tab, Mod+Tab) keeps its live window
previews; qshell gives its highlight the shell's accent and corners and
switches it with light/dark. qshell writes `~/.config/qshell/niri.kdl`
(`services/NiriTheme.qml`); include it last in the niri config, so it
wins over anything set above:

```kdl
include optional=true "~/.config/qshell/niri.kdl"
```

`optional=true` (niri 26.04) lets niri start before qshell first writes
the file. niri reloads the file on every change. Why not a qshell
switcher: [decisions](../explanation/decisions.md#the-window-switcher-stays-niris).

## Float the settings window

The settings window is a normal window; without a rule niri tiles it.

```kdl
window-rule {
    match app-id=r#"^org\.quickshell$"# title="^qshell settings$"
    open-floating true
}
```

The title is `Theme.settingsTitle`. To open it from a key, bind
`qs -c qshell ipc call settings toggle`.

## Turn on blur and the overview backdrop

qshell asks niri to blur behind its surfaces. Two layer rules make the
result right (niri 26.04):

```kdl
// Blurred wallpaper copy in the overview backdrop. Without this rule the
// copy covers the wallpaper; or start qshell with QSHELL_WALLPAPER_BACKDROP=0.
layer-rule {
    match namespace="^qshell-backdrop$"
    place-within-backdrop true
}

// Frosted surfaces blur the windows below, not only the wallpaper
// (niri's default blur is "xray").
layer-rule {
    match namespace="^qshell-(notifications|notification-center|osd|polkit|launcher)$"
    background-effect {
        xray false
    }
}
```

All layer namespaces are in
[Configuration and files](../reference/configuration.md#layer-namespaces).

## Keep the window menu shortcuts in sync

The window menu (right click on an app icon) shows the user's niri
shortcuts next to each action. They are written in
`modules/WindowMenu.qml`. If you change those binds in niri, change the
labels there too.
