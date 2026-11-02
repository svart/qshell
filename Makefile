MAKEFLAGS += --no-print-directory

QT_BIN ?= /usr/lib/qt6/bin

# Install: the repo is linked as the Quickshell config "qshell" (so edits
# hot-reload the running shell) and the user unit goes next to
# niri-monitors' in ~/.local/share/systemd/user.
CONFIG_HOME ?= $(HOME)/.config
DATADIR ?= $(HOME)/.local/share
SYSTEMDUSERUNITDIR ?= $(DATADIR)/systemd/user
QS_CONFIG := $(CONFIG_HOME)/quickshell/qshell
QML_FILES = $(shell find . -name "*.qml" -not -path "./.git/*")

.PHONY: run run-notifications test lint fmt check install uninstall

# Run from the repo with hot reload (a second bar appears next to the installed one).
run:
	qs -p .

# Also run the notification daemon (in development, off in the service).
# mako must not own org.freedesktop.Notifications meanwhile; after this exits,
# the next notification starts mako again through D-Bus activation.
run-notifications:
	systemctl --user stop mako.service
	QSHELL_NOTIFICATIONS=1 qs -p .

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
	systemctl --user daemon-reload

uninstall:
	@if [ -L "$(QS_CONFIG)" ]; then rm "$(QS_CONFIG)"; fi
	rm -f "$(SYSTEMDUSERUNITDIR)/qshell.service"
	systemctl --user daemon-reload
