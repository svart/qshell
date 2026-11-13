// Experimental diagnostic only: supply an application accessibility root
// with the Qt::Popup exclusion removed. No installed files change.
#include <QAccessibleObject>
#include <QCoreApplication>
#include <QGuiApplication>
#include <QWindow>

static QObjectList roots() {
    QObjectList result;
    for (auto *w : QGuiApplication::topLevelWindows()) {
        if (auto *a = w->accessibleRoot()) {
            // Preserve menus attached below menu items. Include popup roots
            // only when their own accessible parent is the application.
            if (w->type() == Qt::Popup) {
                auto *parent = a->parent();
                if (!parent || parent->object() != QCoreApplication::instance()) continue;
            }
            if (a->object()) result.append(a->object());
        }
    }
    return result;
}
class DiagnosticApplication : public QAccessibleApplication {
public:
    int childCount() const override { return roots().size(); }
    int indexOfChild(const QAccessibleInterface *a) const override {
        return a ? roots().indexOf(a->object()) : -1;
    }
    QAccessibleInterface *child(int i) const override {
        const auto r = roots();
        return i >= 0 && i < r.size() ? QAccessible::queryAccessibleInterface(r.at(i)) : nullptr;
    }
};
static void install() {
    QAccessible::installFactory([](const QString &, QObject *o) -> QAccessibleInterface * {
        return o == QCoreApplication::instance() ? new DiagnosticApplication : nullptr;
    });
}
Q_COREAPP_STARTUP_FUNCTION(install)
