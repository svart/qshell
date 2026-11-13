# Dropdown accessibility investigation

Investigated 2026-11-13. No production source, installed library, service,
or desktop configuration was changed. All GUI input went to a deskctl-owned
nested niri. The reproduction files and selected evidence are saved beside this report.

## Environment and scope

Installed packages: quickshell 0.3.2-1; qt6-base 6.12.0-3;
qt6-declarative 6.12.0-4; qt6-wayland 6.12.0-1; niri 26.04-1.
Upstream source references below use their release tags. niri's Smithay
dependency is pinned to ff5fa7df392cecfba049ffed55cdaa4e98a8e7ef.

This investigates why existing PopupWindow dropdowns cannot consistently
be discovered, activated and given keyboard input. It does not implement
or qualify a production fix, or migrate any dropdown to a layer surface.

## Missing popup roots in Qt

In QtBase, QAccessibleApplication::childCount(), child() and indexOfChild()
all use topLevelObjects(), which explicitly skips windows whose type is
Qt::Popup. In Qt Declarative, QAccessibleQuickWindow::parent() nevertheless
returns the application's accessible object. The popup has an accessible
root and children, but that root cannot be reached by traversing the
application's children. It is a parent/child inconsistency.

Native reproduction using installed Qt, without Quickshell, AT-SPI or a
compositor: [raw.qml.in](repro/raw.qml.in) supplies a normal window, a Qt.Popup window and a
Qt.ToolTip window, each containing a named accessible button. [probe.cpp](repro/probe.cpp)
queries the tree directly through QAccessibleInterface.

- Baseline: application child count = 2; popup's parent is the application,
  but application.indexOfChild(popup) = -1. The popup button exists when
  querying that window directly. The tooltip is included normally.
- Diagnostic replacement of the application accessibility root: child
  count = 3, popup index = 1, and its button appears in the application tree.

Evidence: [raw-baseline.txt](evidence/raw-baseline.txt), [raw-included.txt](evidence/raw-included.txt).

Nested Quickshell reproduction with a pointer-opened grabbing PopupWindow:

- Baseline deskctl a11y find returns no popup button.
- With the diagnostic root, find returns the named popup button, and act
  executes its QML press handler (POPUP ACTION PRESSED in the log).
- The diagnostic changes only accessibility enumeration. It retains the
  popup surface, grabFocus, placement and pointer event path.

Evidence: [cases.json](evidence/cases.json), [baseline-pointer.txt](evidence/baseline-pointer.txt), [fixed-pointer.txt](evidence/fixed-pointer.txt).

### Appropriate fix location

The primary upstream fix belongs in QtBase's application accessibility
enumeration, with Qt Quick coverage. The diagnostic includes a popup
whose accessible root identifies the application as its accessible parent.
That rule alone is insufficient for production: further tests duplicate
combo-box and split-button contents and retain closed context menus.
The [existing Qt review pair](upstream/existing-review.md) checks visibility
and child ownership too, and repairs split-button menu ownership.

[include-popups.cpp](repro/include-popups.cpp) demonstrates this candidate through a custom
QAccessibleApplication factory, loaded into the test process only. This
is a diagnostic, not a proposed permanent LD_PRELOAD deployment.

The QWidget control test [widgets.cpp](repro/widgets.cpp) creates File -> Open. With the
refined diagnostic root, its output is identical to the baseline: the
menu remains below its QAction and is not duplicated under the application.
Evidence: [widgets-baseline.txt](evidence/widgets-baseline.txt), [widgets-fixed.txt](evidence/widgets-fixed.txt). This checks one menu
case, not the full cross-platform Qt accessibility regression suite.

Quickshell could use a scoped custom accessibility root as a temporary
workaround, but the defect also reproduces in plain Qt Quick.

Sources:

- https://github.com/qt/qtbase/blob/v6.12.0/src/gui/accessible/qaccessibleobject.cpp
- https://github.com/qt/qtdeclarative/blob/v6.12.0/src/quick/accessible/qaccessiblequickview.cpp
- https://github.com/qt/qtbase/blob/v6.12.0/src/widgets/accessible/qaccessiblemenu.cpp

## Non-grabbing popups and qshell controls

Quickshell's ProxyPopupWindow::completeWindow() selects Qt::Popup when
grabFocus is true, and Qt::ToolTip otherwise. Both use xdg_popup on Wayland,
but only the first type takes a grab and hits Qt's accessibility filter.

A fresh minimal Quickshell popup opened through an AT-SPI press with
grabFocus=false was found and its action executed without the diagnostic
root. Escape did not close it. Evidence: [baseline-atspi-nograb.txt](evidence/baseline-atspi-nograb.txt) and
[cases.json](evidence/cases.json).

Therefore statements that all xdg_popup contents are absent from AT-SPI
are too broad. The Qt window type matters; the Wayland surface role alone
does not explain accessibility traversal.

The actual qshell dropdown modules use custom MouseArea controls with no
explicit Accessible roles/actions in CalendarPanel, AgentsPanel,
ControlCenter, WindowMenu and SystemPanel. The bar buttons do provide an
Accessible press path through Menus.accessiblePress(). The contents still
need qshell-level roles, names, actions and keyboard navigation as relevant.
Exposing their window cannot supply these semantics automatically.

Sources:

- https://github.com/quickshell-mirror/quickshell/blob/v0.3.2/src/window/popupwindow.cpp
- [Menus.qml](../../../components/Menus.qml),
  [BarButton.qml](../../../components/BarButton.qml),
  [CalendarPanel.qml](../../../modules/CalendarPanel.qml),
  [AgentsPanel.qml](../../../modules/AgentsPanel.qml),
  [SystemPanel.qml](../../../modules/SystemPanel.qml),
  [ControlCenter.qml](../../../modules/ControlCenter.qml),
  [WindowMenu.qml](../../../modules/WindowMenu.qml).

## Accessibility activation without prior input

In a fresh process with the pointer outside the bar, an AT-SPI press opening
a grabbing popup caused visible true followed by visible false. The log says:

    Failed to create grabbing popup ... parent window has received input.

The Wayland trace has no xdg_popup.grab request for this attempt.

Qt's QWaylandXdgShellIntegration::createShellSurface() rejects a Qt::Popup
when there is no transient parent or no last input device. In this test the
parent exists, so the absent input device triggers the asynchronous close.
This corrects the earlier attribution of all such failures to compositor
rejection. Evidence: [fresh-atspi-grab.txt](evidence/fresh-atspi-grab.txt), [cases.json](evidence/cases.json).

If the app has received previous pointer input, the result can differ:
an earlier control run with the pointer entering the new bar produced a
grab request and left the popup open. A test must start without prior input
to avoid accidentally using existing input state.

Removing Qt's guard alone is not a complete solution: xdg_popup.grab
requires a compositor-issued input-event serial. AT-SPI activation does
not itself supply one. A supported keyboard activation/focus path must be
designed across Quickshell, Qt Wayland and compositor policy; it is not
fixed by changing accessibility enumeration or inventing a serial.

Sources:

- https://github.com/qt/qtbase/blob/v6.12.0/src/plugins/platforms/wayland/plugins/shellintegration/xdg-shell/qwaylandxdgshellintegration.cpp
- https://github.com/qt/qtbase/blob/v6.12.0/src/plugins/platforms/wayland/plugins/shellintegration/xdg-shell/qwaylandxdgshell.cpp
- https://gitlab.freedesktop.org/wayland/wayland-protocols/-/blob/main/stable/xdg-shell/xdg-shell.xml

## Keyboard input

### Parent layer cannot receive keyboard input

The qshell bar does not request layer keyboard focus. niri 26.04's popup
grab handler explicitly withholds the keyboard grab when the root layer
cannot receive keyboard focus, while still setting a pointer grab. Its
comment identifies this as a Waybar/GTK3 compatibility behavior.

In the minimal probe with keyboardFocus=None, the popup sent a pointer
grab request but received no keyboard enter/key events on deskctl Escape.
Evidence: [keyboard-none.txt](evidence/keyboard-none.txt).

This behavior is not specific to accessibility-triggered opening.

### Virtual keyboard events bypass popup-grab input handling

Changing only the probe bar to OnDemand gives its root surface keyboard
focus. The trace then contains a keyboard enter for the bar and key events,
but no enter for the popup and no popup Escape handler execution, even
after clicking the popup button. Evidence: [keyboard-ondemand.txt](evidence/keyboard-ondemand.txt).

deskctl key uses zwp_virtual_keyboard_v1. In niri 26.04's pinned Smithay,
that protocol's Key handler reads the keyboard's internal current focus
and sends wl_keyboard.key directly. It bypasses KeyboardGrab::input().

Smithay's PopupKeyboardGrab::input() is precisely where focus is moved to
the current popup before delivering the key. niri deliberately keeps its
root-layer focus as the base focus while the grab is active. The virtual
keyboard path therefore delivers to the bar instead of performing the
popup focus transition.

This belongs in Smithay/niri's virtual input/grab integration. It should
not be treated as proof that popup surfaces inherently cannot take keys.
Physical-key behavior was not tested in the user's session. OnDemand is
not established as a complete fix for accessibility-triggered opening.

Sources:

- https://github.com/niri-wm/niri/blob/v26.04/src/handlers/xdg_shell.rs#L364-L405
- https://github.com/niri-wm/niri/blob/v26.04/src/niri.rs#L1151-L1165
- https://github.com/niri-wm/niri/blob/v26.04/Cargo.toml#L28-L31
- https://github.com/Smithay/smithay/blob/ff5fa7df392cecfba049ffed55cdaa4e98a8e7ef/src/wayland/virtual_keyboard/virtual_keyboard_handle.rs#L90-L124
- https://github.com/Smithay/smithay/blob/ff5fa7df392cecfba049ffed55cdaa4e98a8e7ef/src/desktop/wayland/popup/grab.rs#L437-L462

## Recommended order

The [upstream preparation package](upstream/README.md) now identifies
existing Qt reviews 783318 and 783317 for QTBUG-110624. Their pair passed
233 accessibility tests and the separate combo-box/split-button checks
in an isolated Linux/offscreen build. The original two-file candidate is
archived as insufficient. A comment offering rebase and validation help
was posted as `svart` on 2026-11-13. Waiting for a reply; see
[resumption steps](upstream/existing-review.md#progress-and-resumption).
No patch set has been uploaded and no fix is installed on the laptop.

1. Add qshell control semantics while retaining PopupWindow.
2. Follow up on the existing QtBase review when the author/reviewer replies;
   prepare a rebase and qualify it with Qt Quick/AT-SPI lifecycle tests.
3. Investigate a supported focus path for programmatic accessibility opening.
   Keep this independent from tree enumeration and pointer-click behavior.
4. Address virtual-keyboard grab routing in Smithay/niri so automation tests
   actually exercise the popup's keyboard route.

Do not accept an extra click to activate another window as an incidental
accessibility regression. Layer surfaces/backdrops are a workaround choice,
not a requirement established by these findings.

## Reproducing the tests

The files in [repro/](repro/) are diagnostic fixtures, not production
code or installed workarounds. QML fixtures end in `.qml.in` so repository
QML lint/format checks do not treat them as shell components. Copy them
into a scratch directory before running them. From the repository root:

```sh
report_dir="$PWD/docs/explanation/dropdown-accessibility"
probe_dir=$(mktemp -d)
cp "$report_dir"/repro/*.cpp "$report_dir"/repro/run-cases.py "$probe_dir/"
for fixture in "$report_dir"/repro/*.qml.in; do
    name=$(basename "$fixture" .in)
    cp "$fixture" "$probe_dir/$name"
done
cd "$probe_dir"
g++ -std=c++17 -fPIC -o probe probe.cpp $(pkg-config --cflags --libs Qt6Gui Qt6Quick Qt6Qml)
g++ -std=c++17 -fPIC -shared -o include-popups.so include-popups.cpp $(pkg-config --cflags --libs Qt6Gui)
g++ -std=c++17 -fPIC -o widgets widgets.cpp $(pkg-config --cflags --libs Qt6Widgets)
QT_QPA_PLATFORM=offscreen ./probe "$PWD/raw.qml" --once
QT_QPA_PLATFORM=offscreen LD_PRELOAD="$PWD/include-popups.so" ./probe "$PWD/raw.qml" --once
QT_QPA_PLATFORM=offscreen ./widgets
QT_QPA_PLATFORM=offscreen LD_PRELOAD="$PWD/include-popups.so" ./widgets
```

For the nested cases, use [deskctl in a nested niri](../../how-to/develop-and-test.md#check-without-a-keyboard-or-mouse),
then run `python run-cases.py` from the scratch directory in the host
session's environment. The script uses `deskctl` from `PATH`, starts only
its own probes in the existing nested compositor, and stops each probe.
It records trees, action results and protocol traces in `cases.json` and
per-case logs in the scratch directory. Stop the nested compositor when
done. The two keyboard-focus fixtures can also be launched separately;
stop one before launching the other so their bars do not overlap.

Saved [evidence/](evidence/) contains the native outputs, AT-SPI trees and
selected protocol/log lines from the investigation. Full renderer traces
and machine-specific runtime state are not tracked.

The diagnostic is deliberately limited: no Qt library rebuild, upstream
submission, full screen-reader qualification or production keyboard-focus
fix was performed.
