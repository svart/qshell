# Your first bar widget

In this tutorial you add a small value to the bar: the time since boot,
`up 3h 12m`. On the way you make each of the three layers of qshell once:
pure logic with a unit test, a data service, and a visual module.

You work in a copy of the repo, so the installed bar does not change while
you learn. At the end you delete the copy.

You need: qshell installed and running ([README](../../README.md#install)),
and a terminal.

## 1. Make a copy and start it

The installed service loads its files from the repo, so every save in the
repo goes live. A copy keeps your experiments away from it.

```sh
cp -r ~/qshell ~/qshell-tutorial    # your clone of the repo
cd ~/qshell-tutorial
make run
```

A second bar appears below the first one. This is your copy. Keep the
terminal open: it shows the log, and the bar reloads when you save a file.

## 2. Write the logic and its test

Logic that turns raw text into display text goes into `lib/`, as plain
JavaScript. It has no QML, so a test can run it without a compositor.

Create `lib/uptime.js`:

```js
// Uptime: parse /proc/uptime and format it for the bar.
.pragma library

// "/proc/uptime" holds two numbers; the first is seconds since boot.
function parse(text) {
    const seconds = parseFloat(text);
    return isNaN(seconds) ? 0 : Math.floor(seconds);
}

// 59 -> "0m", 3720 -> "1h 2m", 93600 -> "1d 2h".
function format(seconds) {
    const days = Math.floor(seconds / 86400);
    const hours = Math.floor(seconds % 86400 / 3600);
    const minutes = Math.floor(seconds % 3600 / 60);
    if (days > 0)
        return days + "d " + hours + "h";
    if (hours > 0)
        return hours + "h " + minutes + "m";
    return minutes + "m";
}
```

Create `tests/tst_uptime.qml`:

```qml
import QtQuick
import QtTest
import "../lib/uptime.js" as Uptime

TestCase {
    name: "Uptime"

    function test_parse() {
        compare(Uptime.parse("3720.55 12000.10\n"), 3720);
        compare(Uptime.parse(""), 0, "empty file");
    }

    function test_format() {
        compare(Uptime.format(59), "0m");
        compare(Uptime.format(3720), "1h 2m");
        compare(Uptime.format(93600), "1d 2h");
    }
}
```

Run the tests in a second terminal:

```sh
cd ~/qshell-tutorial
make test
```

The output ends with `0 failed`, and the list has
`PASS : qmltestrunner::Uptime::test_format()`.

## 3. Write the service

A service is a singleton that holds data and has no visuals. This one
reads `/proc/uptime` once a minute.

Create `services/Uptime.qml`:

```qml
// Time since boot from /proc/uptime, read every minute.
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../lib/uptime.js" as UptimeLib

Singleton {
    id: root

    property int seconds: 0

    FileView {
        id: file
        path: "/proc/uptime"
        onLoaded: root.seconds = UptimeLib.parse(text())
    }

    Timer {
        interval: 60000
        running: true
        repeat: true
        onTriggered: file.reload()
    }
}
```

Notice two things. The service holds the raw number, not display text:
how it looks is the module's job. And the new value is read in
`onLoaded`: `reload()` only starts the read; the text is not there yet
when `reload()` returns.

## 4. Write the module

A module is the visual. It reads the service and takes every color and
size from `Theme`.

Create `modules/UptimeValue.qml`:

```qml
// Time since boot in the bar.
import QtQuick
import QtQuick.Layouts
import qs
import qs.components
import qs.services as Services
import "../lib/uptime.js" as UptimeLib

UiText {
    Layout.alignment: Qt.AlignVCenter
    text: "up " + UptimeLib.format(Services.Uptime.seconds)
    color: Theme.textSecondary
    tabular: true
}
```

`import qs` gives `Theme`, `qs.components` gives `UiText`, the services
come in under the `Services` name, and the module formats the number
with the function you tested.

## 5. Put it on the bar

Open `Bar.qml`. Find the `RowLayout` on the right side and add the module
before `SystemValues {}`:

```qml
        UptimeValue {}

        SystemValues {}
```

Save. The bar of your copy reloads, and `up …` shows to the left of the
CPU value. The log in the first terminal shows no warnings.

## 6. Run the checks

```sh
make check
```

It runs the tests and `qmllint`. Both pass with no output from the lint.

## 7. Clean up

Stop `make run` with Ctrl-C, then remove the copy:

```sh
rm -rf ~/qshell-tutorial
```

## What you made

```text
/proc/uptime ─► services/Uptime.qml ─► modules/UptimeValue.qml ─► Bar.qml
                  (parse)  │                  │ (format)
                           └── lib/uptime.js ◄┘ ◄── tests/tst_uptime.qml
```

Every widget in qshell has this shape. Next:

- [How to add a widget](../how-to/add-a-widget.md): the same steps as a
  checklist, for real changes.
- [Architecture](../explanation/architecture.md): why the layers are split.
