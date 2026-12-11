# Configuration and files

Use the config file for user preferences, environment variables for
instance settings and feature switches, and `Theme.qml` for the
shell's visual defaults. IPC controls a running instance. QShell uses
state files for items such as launcher usage, wallpaper selection and
notification history. Light and dark mode follow the system setting.

## Config file

`$XDG_CONFIG_HOME/qshell/config.json` (default `~/.config/qshell/config.json`),
or the path in `QSHELL_CONFIG`. Read by `Config.qml`; defaults and checks
in `lib/config.js`.

- No file: every setting has its default. The file is created at the
  first change and then holds only the keys that were set.
- Hand edits apply at once. A file created by hand while the shell runs
  without one applies after a restart (the watch needs an existing file).
- A value that fails its check is logged (`journalctl --user -u qshell`)
  and replaced by its default. A warning threshold past its critical one
  (disk, battery) puts both back to their defaults. A file that is not a JSON object is
  logged; the settings in use stay. Unknown keys stay in the file.
- A `version` other than 1 is ignored as a whole.
- `make run` uses `$XDG_RUNTIME_DIR/qshell-dev/config.json`, so the dev
  instance never changes the real settings.

Every key, its default and its check: `SCHEMA` in `lib/config.js`.

The **Window placement** page saves its settings in `windowPlacement`.
`apps` lists the desktop entry IDs or niri app IDs to track.
`floatingApps` lists the selected apps with **Open floating** enabled.
Both lists start empty. See [Remember window placement](../how-to/configure-niri.md#remember-window-placement).

The **System monitor** page saves `systemMonitor.tiles` (all enabled by
default), `systemMonitor.hiddenGpuEngines` (engine IDs such as `rcs0`,
empty by default), `systemMonitor.diskPaths` (unique absolute paths,
`/` and `/home` by default), and `systemMonitor.barDiskPath` (which of those
paths supplies the bar percentage). If the selected path is empty or absent
from the list, the [disk service](../../services/Disk.qml) uses the first path.

The **Battery** page saves charging limits through the
[power helper](../../contrib/polkit/qshell-power-profile) in
`/etc/tlp.d/99-qshell-battery.conf`. It applies the limits through TLP and
uses the same settings when restoring the limit after Full charge. TLP
reads `/etc/tlp.conf` after the drop-ins, so conflicting settings there or
in a later drop-in can prevent the change. The helper keeps the previous
configuration if TLP rejects the new one. Upgrade an older copy of the
helper with `sudo make install-power-helper`. See [TLP configuration precedence](https://linrunner.de/tlp/settings/introduction.html).

The **Widgets** page saves `widgets.agents.enabled`,
`widgets.internetIp.enabled`, and `widgets.internetIp.intervalSeconds`.
The [Internet IP backend](../../native/internet-ip) uses the checker's
`$XDG_CONFIG_HOME/internet_ip_checker/config.toml` for endpoints and timeout,
and `$XDG_CACHE_HOME/internet_ip_checker/dbip-country-ipv4.mmdb` for country
data (with the usual home-directory defaults). QShell displays the raw IPv4
address. To provide country data on a fresh setup, place the
[DB-IP country IPv4 MMDB](https://github.com/sapics/ip-location-db/releases/latest)
at that cache path. QShell reads the database locally.

The **Wallpaper** page stores the Earth mode in `wallpaper.earth` (off
by default). Set `wallpaper.latitude` to a number from −90 to 90 and
`wallpaper.longitude` from −180 to 180, with north and east positive.
Each defaults to `null`. QShell uses both coordinates together to show the
pin and calculate solar times. `wallpaper.timeZone` defaults to `"local"`
for system time and also accepts an installed IANA time zone name such
as `"America/New_York"`. The desktop and overview use the bundled
[Blue Marble map](https://science.nasa.gov/earth/earth-observatory/blue-marble-next-generation/base-topography-bathymetry/)
from Reto Stöckli, NASA Earth Observatory.

Set `wallpaper.clouds` to `true` to fetch the optional satellite layer
while Earth mode is active. The default is `false`. QShell sends the same
image request for all locations. It keeps one validated image in
`$XDG_CACHE_HOME/qshell/earth-clouds.png` (defaults under `~/.cache`),
checks for a new frame hourly, and retries failed requests every five
minutes. Cached frames expire after 12 hours from the first successful
download of that frame.

The **Appearance** page saves **Interface scale** in
`appearance.scale`. It scales QShell's text, icons, spacing, and window
sizes from 60% to 125% in 5-point steps. Reset restores 100%.
When the new setting is absent, an existing `appearance.compactBar: true`
starts at 80%.

**Show bar on** in **Settings → Monitors** saves to `appearance.barMonitors`.
The default, `null`,
shows the bar on every active monitor. A list such as `[{"name":"eDP-1"}]`
shows it on selected monitors. Entries can also store `model` and `serial`
so a display can match after its connector name changes. If no entry
matches, the first available monitor gets a bar until a selection returns.

## Environment variables

Read once at start (`Features.qml`). Every feature is on unless its
variable is `0`.

| Variable | Turns off | Notes |
|---|---|---|
| `QSHELL_NOTIFICATIONS` | notification daemon, popups, center, bell, DND tile | `make run` sets `0` |
| `QSHELL_POLKIT` | polkit agent and dialog | `make run` sets `0` |
| `QSHELL_OSD` | on-screen display | `make run` sets `0` |
| `QSHELL_WALLPAPER` | wallpaper and backdrop | `make run` sets `0` |
| `QSHELL_WALLPAPER_BACKDROP` | the blurred overview backdrop only | needs the niri layer rule when on |
| `QSHELL_IDLE` | writing `swayidle.conf`, restarting `qshell-idle.service`, and automatic Keep Awake | `make run` sets `0` |
| `QSHELL_BLUETOOTH` | Bluetooth in the status button and control center; blueman's tray icon shows again | — |
| `QSHELL_LAUNCHER` | launcher and its IPC target | `make run` sets `0` |
| `QSHELL_WINDOW_PLACEMENT` | saving and restoring window placement and generating its niri rules | `make run` sets `0` |
| `QSHELL_MONITORS` | Monitors settings and access to its user service | `make run` sets `0` |
| `QSHELL_MONITORS_BINARY` | path to the monitor client and daemon for a scratch setup | defaults to the user-local or packaged binary |
| `QSHELL_NIRI_THEME` | writing `niri.kdl` (the window switcher's theme) | `make run` sets `0` |

Also read: `QSHELL_CONFIG` and `XDG_CONFIG_HOME` (config file, see above), `NIRI_SOCKET` (set by niri; required), `XDG_STATE_HOME`
(default `~/.local/state`), `HOME`.

## Monitor settings

- `$XDG_CONFIG_HOME/qshell/monitors.toml` holds monitor profiles and daemon
  settings. The Rust backend validates and writes it. Saving keeps a
  `monitors.toml.bak` copy of the previous file.
- `$XDG_RUNTIME_DIR/qshell-monitors/` holds the control socket, the output
  lock, and the recovery record for an unconfirmed layout.
- `qshell-monitorsd.service` enablement stores the automatic profile
  preference. A temporary manual worker handles a manual trial while the
  automatic service is off.
- `$XDG_STATE_HOME/qshell/monitors-migration/` is the suggested archive for
  the old installation's profile file and backup.
  [Migration instructions](../how-to/migrate-monitors.md)

## Files qshell writes for other programs

| File | Read by | From | Written by |
|---|---|---|---|
| `$XDG_CONFIG_HOME/qshell/swayidle.conf` | `qshell-idle.service` (`swayidle -w -C`) | `idle` settings | `services/Idle.qml` (`lib/idle.js`), when the text changes; then `systemctl --user restart qshell-idle.service` |
| `$XDG_CONFIG_HOME/qshell/niri.kdl` | niri, through `include optional=true "~/.config/qshell/niri.kdl"` (it reloads on change) | light/dark, `Theme.niriSwitcher*`, and the Window placement opening rules | `services/NiriTheme.qml` (`lib/niritheme.js`), when the text changes |

`swayidle.conf` is qshell's own and always rewritten. It holds one
`timeout` line per action (lock: the lock command below,
screen off `niri msg action power-off-monitors` with resume
`power-on-monitors`, suspend `systemctl suspend-then-hibernate` with ordinary
suspend as a fallback). When the
battery and AC times differ, each line checks for an online external supply under
`/sys/class/power_supply` when it fires. Plugging in or unplugging while
already idle applies to the later timeouts. Then `before-sleep` (if on)
and `lock` (for `loginctl lock-session`), both the lock command.

### Automatic Keep Awake

On a laptop, QShell turns Keep Awake on when AC power and a physical
external monitor are both connected. The tile shows **On (auto)**. While
Keep Awake is on, QShell inhibits idle lock, screen blanking, idle suspend,
and lid-close sleep. Each [idle timeout](../../lib/idle.js) checks QShell's
Awake state before acting so inhibition still works when the lock screen
hides the bar. Normal idle actions run if QShell is unavailable. The Sleep
button still requests sleep explicitly.

Click **Awake** to turn it off even with both connections present. The
launcher command and `keepawake toggle` IPC apply the same manual override.
QShell clears that override when the combined condition changes or QShell
restarts. The [Keep Awake service](../../services/KeepAwake.qml) watches
DRM hotplug events and checks connector status so a blank display still
counts as connected.

### Sleep and hibernation

The [Sleep action](../../services/Session.qml) in the control center and
launcher shares the idle timer's [suspend command](../../lib/idle.js).
It requests suspend-then-hibernate and falls back to ordinary suspend if
the request fails. systemd owns the hibernation policy.

To suspend immediately and hibernate on battery, put these settings in a
local `/etc/systemd/sleep.conf.d/` drop-in.

```ini
[Sleep]
HibernateDelaySec=1h
HibernateOnACPower=no
```

On battery, the system hibernates after one hour, or earlier if the battery
runs low. On AC, it briefly wakes to check power and goes back to sleep
while still plugged in. With systemd 262.2, unplugging during suspend can
lead to hibernation at the next scheduled check, up to an hour later.
See the [systemd sleep implementation](https://github.com/systemd/systemd/blob/v262.2/src/sleep/sleep.c#L379-L543).

For the same sleep action when closing the lid undocked, set both options
in a local `/etc/systemd/logind.conf.d/` drop-in and run
`sudo systemctl reload systemd-logind.service`.

```ini
[Login]
HandleLidSwitch=suspend-then-hibernate
HandleLidSwitchExternalPower=suspend-then-hibernate
```

Logind gives `HandleLidSwitchDocked` priority while it detects a dock or
an external display. The default docked action is `ignore`. See the
[logind lid settings](https://www.freedesktop.org/software/systemd/man/262/logind.conf.html#HandleLidSwitch=).

### Lid close while on AC

systemd-logind handles the lid. Its docked policy can stop applying when
the external monitor blanks on affected versions
([SD-1](third-party-bugs.md#sd-1)). As an alternative AC lid policy, set
`HandleLidSwitchExternalPower=ignore` under
`[Login]` in a local `/etc/systemd/logind.conf.d/` drop-in and reload
`systemd-logind.service`. This keeps the laptop awake on AC when the lid
closes or logind stops detecting the external display while the lid is closed.

## Files qshell reads from other programs

| File | Written by | Read by |
|---|---|---|
| `$XDG_RUNTIME_DIR/deskctl/stop` | the `Mod+Shift+Escape` bind ([Configure niri](../how-to/configure-niri.md)); while it exists, deskctl refuses input on the session | `services/Automation.qml`, every second: the bar's automation indicator shows "forbidden" |
| `$XDG_RUNTIME_DIR/deskctl/session.last` | deskctl, at the start and end of each command on the session (Unix ms) | `services/Automation.qml`, every second: "driving this session" for `Theme.automationActiveMs` (60 s) after it |

## Lock screen

Lock command (swayidle, the Lock button, the niri bind):
`systemctl --user start qshell-lock.service || swaylock -f -c 000000`.

| Path | What |
|---|---|
| `lock.qml` | the lock screen; run as `qs -p ~/.config/quickshell/qshell/lock.qml` by `qshell-lock.service` |
| `$XDG_RUNTIME_DIR/qshell-lock.secure` | written when niri confirms the lock; the unit's `ExecStartPost` waits for it (5 s at most); removed when the unit stops |
| `/etc/security/faillock.conf` | read: `deny`, `unlock_time`, `fail_interval` (pam_faillock's defaults 3, 600, 900 when unset) |
| `faillock --user $USER` | read after each wrong password: the failures that count |

PAM service: `login` (`/etc/pam.d/login`, as swaylock's own file).

## State files

In `$XDG_STATE_HOME/qshell/`, folder mode 700. Outside the repo.

| File | Holds | Written by |
|---|---|---|
| `notifications.json` | the newest 200 notifications, unread flags, Do Not Disturb | `services/Notifications.qml`, 500 ms after a change, atomic |
| `wallpaper.json` | the path set over IPC | `services/Wallpaper.qml`, atomic |
| `launcher.json` | launcher usage (per item a decaying count and the last use; the 300 most used) and the view (`list` or `grid`) | `services/Launcher.qml`, 500 ms after a launch or a view change, atomic |
| `window-placement.json` | last floating position, tiled and floating sizes, and monitor identity per app ID | `services/WindowPlacement.qml`, 250 ms after a change, atomic |

Delete `wallpaper.json` to go back to `Theme.wallpaper`. `appearance.json`
from older versions is no longer read and can be deleted: light/dark is
the system setting below.

## Light and dark

The mode is `org.gnome.desktop.interface color-scheme`: `prefer-dark` is
dark, anything else light. The tile and `appearance` IPC write
`prefer-dark` or `default` (as GNOME's Appearance panel does), and the
shell follows changes from elsewhere. xdg-desktop-portal passes it on as
`org.freedesktop.appearance color-scheme` for Firefox, GTK4/libadwaita
apps and Qt apps with `QT_QPA_PLATFORMTHEME=xdgdesktopportal`. GTK3 apps
need a dark `gtk-theme`, which qshell does not change.

## Installed files

| Path | From | Installed by |
|---|---|---|
| `~/.config/quickshell/qshell` → repo | symlink | `make install` |
| `~/.local/share/systemd/user/qshell.service` | `contrib/systemd/qshell.service` | `make install` |
| `~/.local/share/systemd/user/qshell-idle.service` (enabled, wanted by `niri.service`) | `contrib/systemd/qshell-idle.service` | `make install` |
| `~/.local/share/systemd/user/qshell-lock.service`, `qshell-lock-fallback.service` (static: started by the lock command) | `contrib/systemd/` | `make install` |
| `~/.local/bin/qshell-monitorsd` and `~/.local/share/systemd/user/qshell-monitorsd.service` | `native/monitors/` and `contrib/systemd/` | `make install-monitors` |
| `/usr/bin/qshell-monitorsd` and `/usr/lib/systemd/user/qshell-monitorsd.service` | same Rust binary and unit | Arch package |
| `/usr/local/bin/qshell-power-profile` | `contrib/polkit/qshell-power-profile` | `sudo make install-power-helper` |
| `/etc/polkit-1/rules.d/50-qshell-power-profile.rules` | `contrib/polkit/` | `sudo make install-power-helper` |
| `/usr/share/licenses/qshell/LICENSE` | [MIT License](../../LICENSE) | Arch package |

The service: `ExecStart=/usr/bin/qs -c qshell`, `Restart=on-failure`,
`PartOf=graphical-session.target`, `WantedBy=niri.service`.

The power helper accepts only `low-power`, `balanced`, `performance`,
`fullcharge`, `setcharge`, and refuses `performance` and `fullcharge` on
battery. The polkit rule lets local, active members of `wheel` run it
through `pkexec` without a password.

## Layer namespaces

For niri `layer-rule` matches.

| Namespace | Surface |
|---|---|
| `qshell-bar` | the bar |
| `qshell-notifications` | notification popups |
| `qshell-notification-center` | the center sheet |
| `qshell-notification-center-backdrop` | transparent layer that catches clicks outside the center |
| `qshell-osd` | OSD |
| `qshell-polkit` | polkit dialog |
| `qshell-wallpaper` | wallpaper |
| `qshell-backdrop` | blurred wallpaper for the overview backdrop |
| `qshell-launcher` | launcher (full screen, transparent outside the card) |

## Theme settings

`Theme.qml` is a singleton of read-only constants, grouped by area:
tray, menus, tooltips, palette (accent, glass, text, warning, critical),
bar, dropdowns, swipe, notifications, notification center, polkit, OSD,
wallpaper (default image, backdrop blur and dim), popup timeouts. Colors
switch on `Appearance.dark`; the glass alphas follow the
`appearance.opacity` setting (`lib/appearance.js` `glassAlpha`). See
[How to change the look](../how-to/change-the-look.md).

Fixed in code, not in `Theme.qml`: the window-menu shortcut labels
(`modules/WindowMenu.qml`). The extra time zones, the thresholds and the
glass opacity are settings (`config.json`).

## Time zone data

`services/Time.qml` reads `/usr/share/zoneinfo/zone.tab` (cities) and
`iso3166.tab` (country names) at start. A zone's current UTC offset is
`TZ=<zone> date +%z`, run for the added zones at start, on a change and
every minute, and for every zone when the Add dialog opens. A zone with
no file under `/usr/share/zoneinfo` is logged (`time: no such zone`) and
left out of the bar and the calendar.
