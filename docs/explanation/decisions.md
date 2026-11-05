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

The same thinking keeps swaylock as the lock screen. A lock screen inside
the shell would leave no way to unlock if the shell crashed while locked.

## Lock and idle settings live in the shell, the work does not

The settings window edits the lock options and the idle times, but qshell
only writes files from them: `~/.config/swaylock/config`, which every
`swaylock` call reads (the niri bind, swayidle, the Lock button), and
`swayidle.conf` for `qshell-idle.service`, its own systemd unit. With the
shell down, the lock looks the same
and the idle timers keep running. One file for the lock options also means
one place: every caller runs plain `swaylock -f`, since options on the
command line override the file.

qshell writes the swaylock file only when it has qshell's first line, so a
hand-written one is never lost.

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
`timeZone`. Moscow (+3) and Shanghai (+8) have no daylight saving time,
so fixed offsets in `services/Time.qml` are exact. A zone with DST would
need a different approach.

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
