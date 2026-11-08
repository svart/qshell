# Design decisions

The reasons behind choices that are not obvious from the code. The full
per-function table of native versus external sources is in
[SPEC.md](../SPEC.md#native-vs-external-sources).

## Native first

qshell uses a Quickshell native module where it gives a real gain: fewer
processes, events instead of polling, one theme for everything. It keeps
an external tool where Quickshell has no API, or where the native path
needs a system change.

So battery comes from UPower (events, instant plug and unplug) and audio
from PipeWire, but disk use comes from `df`, because QML has no
`statvfs`. Backlight is read from sysfs and written with `brightnessctl`,
because QML has no udev or logind API to write it.

The rule has a cost in one place: the wallpaper with its blurred overview
copy uses about 225 MB, mostly GPU buffers for the blur. Turn the
backdrop off with `QSHELL_WALLPAPER_BACKDROP=0` to save most of it.

## Key binds stay in niri

Volume, brightness, mic mute and lock keys run their tools directly from
niri, and only then call qshell to show the OSD. If the shell crashes,
the keys still work. The cost: changes from the control center or apps
show no OSD, because qshell cannot tell a key from any other change.

## The lock screen is a separate process

The lock screen is written in QML (`lock.qml`) for one look with the bar:
blurred wallpaper, `*` per character, Caps Lock and layout, attempts left.
No existing locker shows all of that (swaylock has a ring; hyprlock shows
Caps Lock only as a color and brings the Hyprland libraries).

It does not run in the bar's process. `qshell-lock.service` starts its own
Quickshell instance, with file watching off, so an edit or a bar crash
never touches a locked screen. If the lock process dies while locked, niri
keeps the session locked (ext-session-lock) and the unit's `OnFailure=`
starts swaylock, which niri accepts as the new locker ("replacing existing
dead lock"). If the unit cannot start at all, every caller falls back to
swaylock: they all run the same command, `systemctl --user start
qshell-lock.service || swaylock -f -c 000000`.

`systemctl start` returns only after the lock is in place
(`ExecStartPost` waits for a file that `lock.qml` writes when the
compositor confirms the lock), so swayidle's `before-sleep` really locks
before the laptop sleeps. Starting it while locked does nothing.

Attempts left and the wait come from pam_faillock's own data
(`faillock --user`, `/etc/security/faillock.conf`): the user owns the
tally file, so no root and no counting of our own.

## Idle settings live in the shell, the timers do not

The settings window edits the idle times, but qshell only writes
`swayidle.conf` for `qshell-idle.service`, its own systemd unit. With the
shell down the timers keep running.

swayidle has no idea of battery or AC. Instead of rewriting the file and
restarting swayidle on every plug or unplug (which would also reset the
idle clock, and needs the shell), each timeout that differs between the
two checks `AC/online` when it fires. A check costs one `grep` per
timeout.

## iwd, not NetworkManager

Quickshell's networking module needs NetworkManager. qshell targets a
system with iwd alone. It reads route and signal from `/proc`, the SSID
from `iw`, and drives iwd over D-Bus with `busctl`. It connects to known
and open networks itself; networks that need a passphrase go to iwgtk,
which has the agent for it. A full Wi-Fi picker inside the shell would
need NetworkManager.

## Bluetooth pairing through blueman

Quickshell's Bluetooth module has no pairing agent. blueman's applet
provides one (PIN and passkey prompts), so blueman stays installed and
qshell hides its tray icon while qshell's own Bluetooth controls are on.

## Time zones as fixed offsets

QML's JavaScript engine has no `Intl`, and `toLocaleString` ignores
`timeZone`. So the shell asks the system: the city list is tzdata's
`zone.tab`, and each zone's current offset is `TZ=<zone> date +%z`.
`services/Time.qml` reads the added zones' offsets every minute (one
`sh` running a few `date`s, about 5 ms), so zones with daylight saving
time work; a change shows within a minute. Within the minute a zone's
time is local time plus a fixed offset (`lib/tz.js`).

Changed 2026-11-06: first the zones were a fixed list of cities without
DST; a list from the system needs no upkeep when tzdata changes and
allows every zone.

## Light and dark is the system setting

Apps that follow the system (Firefox, GTK4/libadwaita, Qt through the
portal) read `org.gnome.desktop.interface color-scheme`, which
xdg-desktop-portal passes on as `org.freedesktop.appearance
color-scheme`. So the shell keeps no mode of its own: the Theme tile
writes that setting, and the shell follows it like any other app. One
switch changes everything, and a change from a script or a scheduler
shows in the shell. Light is written as `default`, as GNOME does.

Changed 2026-11-06: before, the mode (dark, light, or "auto" following
the setting) was in `appearance.json` and other apps did not follow it.

## The power helper

Writing the ACPI platform profile and TLP's charge thresholds needs root.
The control center runs `/usr/local/bin/qshell-power-profile` through
`pkexec`, and a polkit rule lets active local `wheel` users run it with no
password.

The helper is small on purpose. It accepts five fixed words, passes no
argument through to another program, and refuses `performance` and
`fullcharge` on battery. It writes the profile to sysfs directly because
`tlp performance` selects TLP's AC settings group, not the platform
profile of that name. Sysfs has no change event for the profile, so the
service reads it every second; TLP's own changes on plug and unplug show
within a second.

## The launcher starts apps through niri

`Quickshell.execDetached` and `DesktopEntry.execute()` start a process
inside `qshell.service`'s cgroup. A restart of the shell (a crash, or
`systemctl --user restart qshell`) would then kill every app opened from
the launcher. `niri msg action spawn` puts each app in its own systemd
scope (`app-niri-<name>-<pid>.scope`), as niri's own key binds do. wofi
had the problem in a smaller form: every app it started shared wofi's
scope.

The launcher is part of the shell, not an external program, for one
look with live light/dark (no second copy of the palette), the blur
qshell already asks niri for, and no start-up time: `Mod+D` only shows a
surface in a running process.

## The window switcher stays niri's

niri's recent-windows switcher shows live previews of the windows. A
qshell switcher could only show icons and titles: niri offers no protocol
to capture one window (it has `zwlr_screencopy` for whole outputs, no
toplevel capture source). It would also have to redo what niri already
does right: most-recent order, the Alt release, scopes and app filters.

So qshell only themes it. niri can style the switcher's highlight (color,
corner radius, padding) but has no light/dark of its own; qshell writes
those values into `~/.config/qshell/niri.kdl` on every mode change and
the niri config includes that file. Fonts and the backdrop stay niri's.

## The settings window's state is a service

Which page is open, and whether the window is, lives in
`services/Settings.qml`, not in the window. The launcher's Commands are a
service (a provider) and must not reach into a module; with the state in
a service, the control center, the launcher and IPC all open the same
window on any page the same way.

## Menus drawn in QML

Qt platform menus ignore the shell's font, and Wayland ignores
`QT_FONT_DPI`. qshell draws D-Bus tray menus itself
(`components/Menu.qml`), in the same palette as every other popup.

## Testing what can be tested

Unit tests cover `lib/` only. Everything that needs the compositor
(clicks, popups, blur) is checked by hand in a running shell, against the
real data source. There are no screenshot tests: the look changes too
often for them to pay off. Lint runs with zero warnings allowed, so QML
problems that tests cannot reach still fail `make check`.
