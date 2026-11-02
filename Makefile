MAKEFLAGS += --no-print-directory

QT_BIN ?= /usr/lib/qt6/bin
QML_FILES = $(shell find . -name "*.qml" -not -path "./.git/*")

.PHONY: run test lint fmt check

# Run from the repo with hot reload (a second bar appears next to the installed one).
run:
	qs -p .

# Unit tests for lib/*.js. Qt 6 tools live in $(QT_BIN); /usr/bin/qml* may be Qt 5.
# Offscreen: tests need no display; on Wayland the runner sometimes waits ~20 s at startup.
test:
	QT_QPA_PLATFORM=offscreen $(QT_BIN)/qmltestrunner -input tests

lint:
	QMLLINT=$(QT_BIN)/qmllint scripts/lint.sh

fmt:
	$(QT_BIN)/qmlformat -i $(QML_FILES)

check: test lint
