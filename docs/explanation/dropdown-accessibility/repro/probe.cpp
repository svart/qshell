#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QAccessible>
#include <QQuickWindow>
#include <QTimer>
#include <QKeyEvent>
#include <QDebug>
#include <cstdio>

class Events : public QObject {
    bool eventFilter(QObject *o, QEvent *e) override {
        if (e->type() == QEvent::KeyPress)
            qInfo() << "KEY" << o->objectName() << static_cast<QKeyEvent *>(e)->key();
        return false;
    }
};

static void dump(QAccessibleInterface *a, int depth = 0) {
    if (!a || depth > 5) return;
    qInfo().noquote() << QString(depth * 2, ' ') << a->object()->metaObject()->className()
        << a->text(QAccessible::Name) << "children=" << a->childCount();
    for (int i = 0; i < a->childCount(); ++i) dump(a->child(i), depth + 1);
}

int main(int argc, char **argv) {
    qInstallMessageHandler([](QtMsgType, const QMessageLogContext &, const QString &s) {
        fprintf(stderr, "%s\n", s.toLocal8Bit().constData());
    });
    QGuiApplication app(argc, argv);
    app.setApplicationName("Popup root cause probe");
    Events events;
    app.installEventFilter(&events);
    QAccessible::setActive(true);
    QQmlApplicationEngine engine;
    engine.load(QUrl::fromLocalFile(app.arguments().at(1)));
    if (engine.rootObjects().isEmpty()) return 1;
    QTimer timer;
    QObject::connect(&timer, &QTimer::timeout, [&] {
        auto *application = QAccessible::queryAccessibleInterface(&app);
        qInfo() << "APPLICATION TREE";
        dump(application);
        for (auto *window : app.topLevelWindows()) {
            auto *a = window->accessibleRoot();
            qInfo() << "DIRECT WINDOW" << window->title() << window->type()
                << "visible=" << window->isVisible() << "root=" << bool(a)
                << "parentIsApplication=" << (a && a->parent() == application)
                << "indexInApplication=" << (a ? application->indexOfChild(a) : -99);
            dump(a);
        }
    });
    timer.start(3000);
    if (app.arguments().contains("--once")) QTimer::singleShot(3500, &app, &QCoreApplication::quit);
    return app.exec();
}
