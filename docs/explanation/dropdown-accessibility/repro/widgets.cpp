#include <QApplication>
#include <QAccessible>
#include <QMainWindow>
#include <QMenuBar>
#include <QMenu>
#include <QTimer>
#include <cstdio>

static void dump(QAccessibleInterface *a, int depth = 0) {
    if (!a || depth > 8) return;
    fprintf(stderr, "%*s%s [%s] children=%d\n", depth * 2, "",
            a->object() ? a->object()->metaObject()->className() : "virtual",
            a->text(QAccessible::Name).toLocal8Bit().constData(), a->childCount());
    for (int i = 0; i < a->childCount(); ++i) dump(a->child(i), depth + 1);
}
int main(int argc, char **argv) {
    QApplication app(argc, argv);
    QAccessible::setActive(true);
    QMainWindow main;
    main.setWindowTitle("Widget main");
    main.resize(400, 300);
    auto *menu = main.menuBar()->addMenu("File");
    menu->addAction("Open");
    main.show();
    menu->popup(QPoint(30, 30));
    QTimer::singleShot(1000, [&] {
        dump(QAccessible::queryAccessibleInterface(&app));
        auto *a = QAccessible::queryAccessibleInterface(menu);
        fprintf(stderr, "MENU parent=%s applicationIndex=%d\n",
                a->parent()->object()->metaObject()->className(),
                QAccessible::queryAccessibleInterface(&app)->indexOfChild(a));
        app.quit();
    });
    return app.exec();
}
