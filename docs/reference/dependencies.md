# Dependencies

## Tested with

quickshell 0.3.2, Qt 6.12, niri 26.04, Arch Linux.

qshell runs only under niri: it needs `$NIRI_SOCKET`.

## Hardware assumptions

| Path or device | Used for |
|---|---|
| `/sys/firmware/acpi/platform_profile`, or TLP with three profiles | power mode |
| battery `BAT0` (UPower; TLP thresholds) | battery line and health, charge limits and full charge |
| `/sys/class/power_supply/*/online` | power helper and idle AC checks |
| the `/sys/class/thermal` zone of type `x86_pkg_temp` (Intel CPU package; zone 0 if none) | temperature |
| a device in `/sys/class/backlight` | brightness |
| `/proc/acpi/button/lid/LID/state` | [disable the brightness slider while the lid is closed](../../services/Backlight.qml); systems without this file leave the slider enabled |
| a wireless interface managed by iwd | Wi-Fi |

These paths are fixed in the services. On hardware without them, the
matching value or control does not work.

## Runtime services

| Service | Needed for |
|---|---|
| niri | workspaces, keyboard layout, window actions, blur |
| QShell monitor service | automatic monitor profile application |
| PipeWire (with `pipewire-pulse`) | volume, output device, microphone |
| UPower | battery |
| iwd | Wi-Fi page (NetworkManager is not used) |
| BlueZ + blueman | Bluetooth; blueman is the pairing agent |
| TLP | charge thresholds (full charge); the helper writes the firmware profile or selects a TLP profile |
| polkit | polkit agent; power helper without password |
| LocalSearch (`localsearch`, optional) | Files tab in the launcher, via the session D-Bus index |

## Commands

| Command | Package (Arch) | Used by |
|---|---|---|
| `qs` | `quickshell` | everything |
| `timeout`, `tail`, `sh` | `coreutils`, `bash` | `Services.Automation`: bounded nested-desktop title queries; `Services.KeepAwake`: the lid inhibitor lives only as long as the shell |
| `niri msg` | `niri` | `Services.Niri` actions; the launcher starts apps with `niri msg action spawn` |
| `python3`, `timeout`, IANA time zone files | `python`, `coreutils`, `tzdata` | Optional Earth wallpaper cloud downloads and named solar time zones |
| `python3`, `xdg-open` | `python-gobject`, `tinysparql`, `xdg-utils` | Files tab; the helper queries LocalSearch through TinySPARQL, and niri spawns `xdg-open` for the selected path |
| `iw` | `iw` | `Services.Network` (SSID, signal) |
| `ip` | `iproute2` | `Services.Network` (change events) |
| `df` | `coreutils` | `Services.Disk` |
| `ps`, `readlink`, `sh` | `procps-ng`, `coreutils`, `bash` | `Services.Agents` (agent processes and their directories) |
| `kill` | `util-linux` | `Services.Agents` (the × in the AI agents dropdown: SIGTERM) |
| `find`, `sh` | `findutils`, `bash` | `Services.IconFiles` (installed app icons) |
| `date`, `sh` | `coreutils`, `bash` | `Services.Time` (zone offsets; reads `tzdata`'s `/usr/share/zoneinfo`) |
| `grep` | `grep` | `Services.Temperature` (finds the zone at start) |
| `busctl`, `udevadm`, `systemctl`, `systemd-inhibit` | `systemd` | Wi-Fi (iwd D-Bus), backlight and DRM hotplug events, session actions, Keep Awake (lid) |
| `brightnessctl` | `brightnessctl` | `Services.Backlight` (set) |
| `pactl` | `libpulse` | default output device |
| `gsettings` | `glib2` | light/dark (reads, watches and writes `color-scheme`) |
| `pkexec` | `polkit` | power helper |
| `tlp` | `tlp` | power helper for full charge, restoring and setting charge limits |
| `swaylock` | `swaylock` | fallback when the qshell lock screen cannot start or dies |
| `faillock` | `pam` | lock screen: attempts left, lock-out wait |
| `swayidle` | `swayidle` | `qshell-idle.service`: idle lock, screen off, suspend |
| Python GI bindings for EDS | `python-gobject`, `evolution-data-server` | clock dropdown agenda and event markers |
| `pavucontrol`, `iwgtk`, `blueman-manager`, `gnome-calendar`, `alacritty` + `htop` | same names (`iwgtk` from the AUR; `blueman-manager` in `blueman`) | opened on click; `alacritty` also runs `Terminal=true` apps from the launcher |

Fonts and icons: Adwaita Sans (`adwaita-fonts`), the Adwaita icon theme
(`adwaita-icon-theme`).
The agent marks (Anthropic, OpenAI, OpenCode, DeepSeek, Qwen) in
`lib/iconpaths.js` are path data copied from
[Simple Icons](https://simpleicons.org) (CC0; the marks stay their
owners' trademarks).

## Testing tools

- **[deskctl](https://github.com/svart/deskctl)**: drives a
  nested niri for checks that need clicks, typing and screenshots
  ([How to develop and test](../how-to/develop-and-test.md#check-without-a-keyboard-or-mouse)).
  Uses `niri` and `grim`. qshell does not run it; `Services.Automation`
  only reads the files it writes.

## GPU engine monitoring

Run `make build-gpu-monitor` with CMake, a C++ compiler, and the Qt 6
declarative development files, then restart QShell. The
[sampler](../../native/gpu-monitor/GpuCounter.cpp) opens the available Intel
i915 engine busy counters directly in the Quickshell process. Access to
system-wide perf events may require `CAP_PERFMON` on that process.
Quickshell package upgrades can replace a binary that has a file capability.

## Internet IP widget

Building the optional plugin requires Cargo and Rust (edition 2024), CMake,
a C++ compiler, and Qt 6 declarative and concurrent development files. Cargo
fetches the [pinned internet_ip_checker dependency](../../native/internet-ip/Cargo.toml)
source. Country flags use an emoji font such as `noto-fonts-emoji`
and the [local GeoIP database](configuration.md#config-file).

## Monitor settings

The monitor backend builds with Rust and Cargo. It talks to niri over JSON
IPC and uses the systemd user manager for the automatic service and
temporary manual trials. Build it with `make build-monitors` or use the
bundled Arch package build.

## Qt tooling

- Use the Qt 6 tools in `/usr/lib/qt6/bin`. `/usr/bin/qmllint` and
  `/usr/bin/qmlformat` belong to Qt 5 and pass everything.
- Qt 6 `qmllint` exits 0 on warnings unless given `--max-warnings 0`.
- The `qs` and `qs.<dir>` modules exist only as qmldir files generated in
  Quickshell's runtime file system. `scripts/lint.sh` lints a temporary
  copy with the same qmldir files, and passes files by absolute path
  (with relative paths qmllint ignores the file's own qmldir).
- Lint disables one check, `uncreatable-type`: a false positive on
  `PanelWindow`.
- Quickshell writes `.qmlls.ini` (git-ignored) on run; it gives `qmlls`
  the import paths for editor support.
- `qmltestrunner` on Wayland sometimes waits ~20 s at start; `make test`
  runs it offscreen.
