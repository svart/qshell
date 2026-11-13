# Popup accessible roots are omitted from their application parent

Supplementary reproduction for the existing
[QTBUG-110624](https://qt-project.atlassian.net/browse/QTBUG-110624).
Do not file a duplicate issue. Local tracking ID **QT-3** is a qshell identifier.
This text has not been posted.

## Environment

- Qt 6.12.0, Arch Linux, x86_64.
- Application-tree omission reproduced without Quickshell or a compositor
  using `QT_QPA_PLATFORM=offscreen`.
- The same filter is present in QtBase `dev` at
  `0773c28c554b3c4c2242ccf4ccb1b4d42f6c6676` (Qt 6.13.0 development).
- The existing review pair, 783317/1 and 783318/1, was tested on that
  development base: 233 accessibility tests passed, with no failures or
  skips. See [validation and limits](existing-review.md).
- The visible application case is a Quickshell 0.3.2 grabbing popup on
  niri 26.04: its named accessible button cannot be found through AT-SPI
  until the application-root enumeration is corrected.

## Minimal reproduction

This QWidget reproduction exercises the same application enumeration as
Qt Quick, without adding a dependency on Qt Quick. It shows the popup
on the offscreen platform, without compositor input requirements.

Save as `popup.cpp`:

```cpp
#include <QAccessible>
#include <QApplication>
#include <QWidget>
#include <cstdio>

int main(int argc, char **argv)
{
    QApplication app(argc, argv);
    QAccessible::setActive(true);
    QWidget popup(nullptr, Qt::Popup);
    popup.show();
    app.processEvents();

    auto *application = QAccessible::queryAccessibleInterface(&app);
    auto *accessiblePopup = QAccessible::queryAccessibleInterface(&popup);
    std::printf("parentIsApplication=%d children=%d popupIndex=%d\n",
                accessiblePopup->parent() == application,
                application->childCount(),
                application->indexOfChild(accessiblePopup));
}
```

Build and run:

```sh
g++ -std=c++17 -fPIC popup.cpp -o popup $(pkg-config --cflags --libs Qt6Widgets)
QT_QPA_PLATFORM=offscreen ./popup
```

Actual:

```text
parentIsApplication=1 children=0 popupIndex=-1
```

Expected for this isolated app:

```text
parentIsApplication=1 children=1 popupIndex=0
```

The popup names the application as its accessible parent, so the
application must expose it through `childCount()`, `child()` and
`indexOfChild()`.

The exact program above was compiled and run on the offscreen platform:
[installed Qt baseline](evidence/visible-popup-baseline.txt),
[development build with the existing review pair](evidence/visible-popup-existing-pair.txt).

## Root cause and proposed fix

`QAccessibleApplication` uses `topLevelObjects()` in
`src/gui/accessible/qaccessibleobject.cpp`, which excludes every
`Qt::Popup` before consulting its accessible root. Meanwhile,
`QAccessibleQuickWindow::parent()` returns the application's interface.
The QWidget reproduction also exposes this inconsistent relationship.

The existing [popup review](https://codereview.qt-project.org/c/qt/qtbase/+/783318/1)
includes visible standalone popups, checking both their parent and their
children's parent relationships. Its
[prerequisite](https://codereview.qt-project.org/c/qt/qtbase/+/783317/1)
repairs split-tool-button menu ownership. Checking only the popup's parent
is insufficient: combo-box frames and split-button menus can be duplicated.
These changes concern accessibility enumeration and ownership; popup
surfaces and input handling are unchanged.

## Scope

This issue concerns tree traversal. Missing roles/actions in an
application, popup activation without a Wayland input event and
virtual-keyboard routing through popup grabs are separate problems.

Use the existing issue and review for further evidence. The archived
parent-only patch in this directory is insufficient and must not be
attached as the recommended fix.
