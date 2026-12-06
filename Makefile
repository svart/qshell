MAKEFLAGS += --no-print-directory

QT_BIN ?= /usr/lib/qt6/bin

# Install: the repo is linked as the Quickshell config "qshell" (so edits
# hot-reload the running shell) and its user units are installed in
# ~/.local/share/systemd/user.
CONFIG_HOME ?= $(HOME)/.config
DATADIR ?= $(HOME)/.local/share
SYSTEMDUSERUNITDIR ?= $(DATADIR)/systemd/user
QS_CONFIG := $(CONFIG_HOME)/quickshell/qshell
QML_FILES = $(shell find . -name "*.qml" -not -path "./.git/*" -not -path "./.build/*")

.PHONY: build-gpu-monitor build-internet-ip run run-full test lint fmt check install uninstall install-power-helper uninstall-power-helper
.PHONY: build-monitors check-monitors install-monitors

# The optional Internet IP widget links to the Rust checker source.
build-internet-ip:
	cmake -S native/internet-ip -B .build/internet-ip
	cmake --build .build/internet-ip --parallel

build-gpu-monitor:
	cmake -S native/gpu-monitor -B .build/gpu-monitor
	cmake --build .build/gpu-monitor --parallel

MONITORS_CARGO = CARGO_TARGET_DIR="$(CURDIR)/.build/monitors" cargo
MONITORS_MANIFEST = native/monitors/Cargo.toml

build-monitors:
	$(MONITORS_CARGO) build --release --locked --manifest-path $(MONITORS_MANIFEST)

check-monitors:
	cargo fmt --check --manifest-path $(MONITORS_MANIFEST)
	$(MONITORS_CARGO) test --locked --manifest-path $(MONITORS_MANIFEST)
	$(MONITORS_CARGO) clippy --locked --all-targets --manifest-path $(MONITORS_MANIFEST) -- -D warnings

MONITORS_BINDIR ?= $(HOME)/.local/bin

install-monitors:
	install -Dm755 .build/monitors/release/qshell-monitorsd "$(DESTDIR)$(MONITORS_BINDIR)/qshell-monitorsd"
	install -Dm644 native/monitors/LICENSE "$(DESTDIR)$(DATADIR)/licenses/qshell/niri-monitors-MIT"
	install -dm755 "$(DESTDIR)$(SYSTEMDUSERUNITDIR)"
	sed 's|^ExecStart=.*|ExecStart="$(MONITORS_BINDIR)/qshell-monitorsd"|' contrib/systemd/qshell-monitorsd.service > "$(DESTDIR)$(SYSTEMDUSERUNITDIR)/qshell-monitorsd.service"
	@if [ -z "$(DESTDIR)" ]; then systemctl --user daemon-reload; fi

# Run from the repo with hot reload (a second bar appears next to the installed one).
# Without notifications, polkit agent, OSD, wallpaper and launcher: the installed
# service owns them. Window placement is off for the same reason.
# Settings go to a scratch file, not the real config.
run:
	QSHELL_NOTIFICATIONS=0 QSHELL_POLKIT=0 QSHELL_OSD=0 QSHELL_WALLPAPER=0 QSHELL_IDLE=0 QSHELL_LAUNCHER=0 QSHELL_NIRI_THEME=0 QSHELL_WINDOW_PLACEMENT=0 QSHELL_MONITORS=0 QSHELL_CONFIG=$${XDG_RUNTIME_DIR:-/tmp}/qshell-dev/config.json qs -p .

# With every feature: stops the installed service while it runs and starts
# it again on exit (also after Ctrl-C).
run-full:
	systemctl --user stop qshell.service
	trap 'systemctl --user start qshell.service' EXIT INT TERM; QSHELL_NOTIFICATIONS=1 QSHELL_POLKIT=1 QSHELL_OSD=1 QSHELL_BLUETOOTH=1 QSHELL_WALLPAPER=1 QSHELL_LAUNCHER=1 qs -p .

# Unit tests for lib/*.js. Qt 6 tools live in $(QT_BIN); /usr/bin/qml* may be Qt 5.
# Offscreen: tests need no display; on Wayland the runner sometimes waits ~20 s at startup.
test:
	QT_QPA_PLATFORM=offscreen $(QT_BIN)/qmltestrunner -input tests

lint:
	QMLLINT=$(QT_BIN)/qmllint scripts/lint.sh

fmt:
	$(QT_BIN)/qmlformat -i $(QML_FILES)

check: test lint

# Refuses to replace anything at $(QS_CONFIG) that is not our own link.
install:
	@if [ -e "$(QS_CONFIG)" ] && [ "$$(readlink "$(QS_CONFIG)")" != "$(CURDIR)" ]; then \
		echo "$(QS_CONFIG) exists and is not a link to $(CURDIR); move it away first" >&2; exit 1; fi
	install -dm755 "$(CONFIG_HOME)/quickshell" "$(SYSTEMDUSERUNITDIR)"
	ln -sfn "$(CURDIR)" "$(QS_CONFIG)"
	install -m644 contrib/systemd/qshell.service "$(SYSTEMDUSERUNITDIR)/qshell.service"
	install -m644 contrib/systemd/qshell-idle.service "$(SYSTEMDUSERUNITDIR)/qshell-idle.service"
	install -m644 contrib/systemd/qshell-lock.service "$(SYSTEMDUSERUNITDIR)/qshell-lock.service"
	install -m644 contrib/systemd/qshell-lock-fallback.service "$(SYSTEMDUSERUNITDIR)/qshell-lock-fallback.service"
	systemctl --user daemon-reload
	systemctl --user enable qshell-idle.service

uninstall:
	@if [ -L "$(QS_CONFIG)" ]; then rm "$(QS_CONFIG)"; fi
	-systemctl --user disable --now qshell-idle.service
	rm -f "$(SYSTEMDUSERUNITDIR)/qshell.service" "$(SYSTEMDUSERUNITDIR)/qshell-idle.service" \
		"$(SYSTEMDUSERUNITDIR)/qshell-lock.service" "$(SYSTEMDUSERUNITDIR)/qshell-lock-fallback.service"
	systemctl --user daemon-reload

# Power mode and full charge in the control center (needs root: sudo make ...).
install-power-helper:
	install -Dm755 contrib/polkit/qshell-power-profile /usr/local/bin/qshell-power-profile
	install -Dm644 contrib/polkit/50-qshell-power-profile.rules /etc/polkit-1/rules.d/50-qshell-power-profile.rules

uninstall-power-helper:
	rm -f /usr/local/bin/qshell-power-profile /etc/polkit-1/rules.d/50-qshell-power-profile.rules

