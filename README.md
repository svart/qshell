# qshell

A personal desktop shell for [niri](https://github.com/YaLTeR/niri),
written in [Quickshell](https://quickshell.org) (QML). One process gives
the session:

- **a bar** on every screen: workspaces as groups of app icons, date and
  time, tray, keyboard layout, CPU/memory/temperature/disk, a status
  button, a notification bell;
- **dropdowns**: calendar, system activity, and a control center (Wi-Fi,
  Bluetooth, power mode, brightness, volume and output, media, battery
  full charge, lock/sleep/restart/shut down);
- **notifications**: the notification daemon, popups, a center with saved
  entries, Do Not Disturb;
- **a polkit agent**: the password dialog for apps that need admin rights;
- **an OSD** for volume, brightness and microphone keys;
- **the wallpaper**, with a blurred copy in niri's overview;
- **a launcher** for applications, commands and files, ranked by match
  and usage.

qshell targets one setup: Arch Linux, niri, iwd, PipeWire, TLP, and a
laptop with one battery. It is not a general product. Requirements:
[Dependencies](docs/reference/dependencies.md).

Tested with quickshell 0.3.2, Qt 6.12, niri 26.04.

## How it works

```text
 shell.qml ─► Bar (one per screen) + optional surfaces (notifications, OSD, polkit, wallpaper)
                 │
  modules/       │  visuals: what you see and click; look from Theme.qml
                 ▼
  services/      data singletons: one per source, no visuals
                 │                          lib/  pure parsing and formatting, unit-tested
                 ▼
  niri socket · PipeWire · UPower · BlueZ · D-Bus · /proc · /sys · a few CLI tools
```

Data flows up from the system through a service to a module; a click
flows down as a service call. A restyle changes only `modules/` and
`Theme.qml`. Details: [Architecture](docs/explanation/architecture.md).

## Install

For a pacman-managed installation, [build the Arch package](contrib/arch/README.md).

You need an Arch Linux system with a niri session started through
systemd (`niri-session`, or the niri entry of a display manager).

1. Install the packages:

   ```sh
   sudo pacman -S git make niri quickshell pipewire pipewire-pulse wireplumber \
       upower iwd bluez blueman tlp polkit iw iproute2 brightnessctl \
       libpulse glib2 gsettings-desktop-schemas xkeyboard-config swaylock swayidle \
       pavucontrol gnome-calendar python-gobject alacritty htop adwaita-fonts adwaita-icon-theme
   ```

   For the launcher's Files tab, install `localsearch tinysparql python-gobject xdg-utils`
   and run LocalSearch in your user session.
   Satellite clouds and named solar time zones in the Earth wallpaper use
   `python` and `coreutils`. Named zones use the system `tzdata`.
   The calendar agenda uses `python-gobject` with GNOME Calendar's
   `evolution-data-server` dependency.
   `iwgtk` (for Wi-Fi networks that need a passphrase) is in the AUR.
   What each package is for: [Dependencies](docs/reference/dependencies.md).

2. Clone this repository into `~/qshell` using the URL under **Code**.
   From a terminal inside niri, try the bar:

   ```sh
   cd ~/qshell
   make run
   ```

   The preview runs in the foreground. It uses a separate settings file
   and leaves notifications, the polkit agent, wallpaper, launcher and
   idle integration off. Press Ctrl+C to exit.

3. On the supported iwd, BlueZ and TLP setup, enable their services:

   ```sh
   sudo systemctl enable --now iwd bluetooth tlp
   ```

4. Install QShell for your user and start it:

   ```sh
   make install
   systemctl --user enable --now qshell.service
   ```

   The service starts with every niri session. `make install` also
   installs and enables `qshell-idle.service` (swayidle: idle lock, screen
   off, suspend; times in the settings window).

5. For the power mode switch and full charge in the control center,
   install the helper and its polkit rule:

   ```sh
   sudo make install-power-helper
   ```

   The rule lets active local members of `wheel` run QShell's power
   helper without a password.

6. Add the key binds and layer rules to the niri config:
   [How to configure niri](docs/how-to/configure-niri.md).

7. Pick a wallpaper (saved across restarts):

   ```sh
   qs -c qshell ipc call wallpaper set ~/Pictures/wallpaper.jpg
   ```

The installed config is a link to the repo: every saved file reloads the
running shell. To remove: `systemctl --user disable --now qshell`, then
`make uninstall` (and `sudo make uninstall-power-helper`).

For the **GPU Engines** chart, install `cmake`, `gcc`, and
`qt6-declarative`, then run `make build-gpu-monitor` and restart QShell.

For **Settings → Monitors**, build and install the Rust service with
`make build-monitors` and `make install-monitors`. The user unit starts
when you enable automatic profiles in Settings.
[Installation and migration](docs/how-to/migrate-monitors.md)
See [GPU engine monitoring](docs/reference/dependencies.md#gpu-engine-monitoring)
for the supported counter and permissions.

For the optional **Internet IP** widget, install the build dependencies
(`cmake`, `gcc`, `rust`, `qt6-declarative`, and `noto-fonts-emoji` for flag
rendering). Run `make build-internet-ip`, then enable it in **Settings → Widgets**.
Cargo fetches the pinned checker source from GitHub on the first build.
See the [GeoIP cache location](docs/reference/configuration.md#config-file) for
country flag data.

## Use

- **Click** any bar element; scroll over workspaces to switch them.
  Right click an app icon for the window menu, the bell for Do Not
  Disturb. Every input: [User interface](docs/reference/ui.md).
- **Keys** (from the niri config): volume, brightness and mic keys show
  the OSD; `Mod+D` opens the launcher; `Mod+N` opens the notification
  center, `Mod+Shift+N` toggles Do Not Disturb.
- **Scripts** talk to the running shell over IPC:

  ```sh
  qs -c qshell ipc show                                   # what is available
  qs -c qshell ipc call appearance setMode light          # dark or light; or toggle
  qs -c qshell ipc call notifications toggle
  ```

  All calls: [Commands](docs/reference/commands.md).
- **Logs**: `journalctl --user -u qshell -f`.
- **Turn a feature off** with an environment variable, e.g.
  `QSHELL_WALLPAPER=0`:
  [Configuration and files](docs/reference/configuration.md).

## Documentation

The docs follow [Diátaxis](https://diataxis.fr/). Start at
**[docs/README.md](docs/README.md)**, or jump in:

| You want to… | Read |
|---|---|
| learn the code by building a small widget | [Tutorial: your first bar widget](docs/tutorial/first-widget.md) |
| do a task: develop, extend, restyle, fix | [How-to guides](docs/README.md#how-to-guides) |
| look up a click, command, file or service | [Reference](docs/README.md#reference) |
| understand the design | [Architecture](docs/explanation/architecture.md), [Design decisions](docs/explanation/decisions.md), [Notifications](docs/explanation/notifications.md) |
| see goals, scope and requirements | [SPEC.md](docs/SPEC.md) |
| change code as an agent | [AGENTS.md](AGENTS.md) |

## Develop

```sh
make run      # second bar from the working tree; notifications, polkit, OSD, wallpaper off
make run-full # every feature; stops the service meanwhile
make check    # unit tests + lint; run before every commit
```

More: [How to develop and test a change](docs/how-to/develop-and-test.md).

## License

QShell's original code is available under the [MIT License](LICENSE).

- The nested niri icon is [GPL-3.0-or-later](icons/README.md).
- The [QtBase accessibility patch](docs/explanation/dropdown-accessibility/upstream/README.md#qtbase-patch-license)
  is GPL-3.0-only.
- The [Blue Marble map](docs/reference/configuration.md#config-file) is
  credited to Reto Stöckli, NASA Earth Observatory.
