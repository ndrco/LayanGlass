// SPDX-License-Identifier: GPL-2.0-or-later
#include <QApplication>
#include <QIcon>
#include <QQuickWindow>
#include <QTimer>
#include <plasma/corona.h>
#include <plasma/containment.h>
#include <plasmaquick/appletquickitem.h>
#include <plasmaquick/containmentview.h>

struct Shell : Plasma::Corona {
    QRect screenGeometry(int) const override { return {0, 0, 1800, 1080}; }
};

static void dump(QQuickItem *item, int step)
{
    if (!item->isVisible()) return;
    if (item->objectName().startsWith("test_")) {
        const auto r = item->mapRectToScene(item->boundingRect());
        qInfo().noquote() << "POS" << step << item->objectName()
                         << r.x() << r.y() << r.width() << r.height();
    }
    for (auto *child : item->childItems()) dump(child, step);
}

static int testInput(Shell &shell, Plasma::Containment *panel, QQuickItem *item)
{
    PlasmaQuick::ContainmentView window(&shell);
    window.setContainment(panel);
    item->setParentItem(window.contentItem());
    // At login the first input region can be square. Resize the panel
    // without touching the mask, just as Plasma does on Wayland.
    window.resize(102, 102);
    window.setMask(QRect(0, 0, 102, 102));
    window.show();
    QTimer::singleShot(30, [&] { window.resize(899, 102); });
    QTimer::singleShot(100, [&] {
        if (window.mask() != QRegion(0, 0, 899, 102)) {
            qWarning() << "Unexpected panel input region after startup" << window.mask() << window.size();
            return QCoreApplication::exit(8);
        }
        window.setProperty("floating", true);
        window.setMask(QRect(0, 7, 899, 95));
        window.resize(730, 94);
    });
    QTimer::singleShot(180, [&] {
        if (window.mask() != QRegion(0, 7, 730, 87)) {
            qWarning() << "Unexpected floating input region" << window.mask();
            return QCoreApplication::exit(9);
        }
        QCoreApplication::quit();
    });
    return QCoreApplication::exec();
}

int main(int argc, char **argv)
{
    QApplication app(argc, argv);
    const bool input = argc == 2 && QString::fromLatin1(argv[1]) == "--input";
    const bool syncTest = argc == 2 && QString::fromLatin1(argv[1]) == "--sync";
    if (!input && !syncTest && argc < 9) return 1;
    QIcon::setThemeName("breeze");
    Shell shell;
    auto *panel = shell.createContainment("org.kde.panel");
    if (!panel) return 2;
    panel->setFormFactor(Plasma::Types::Horizontal);
    panel->setLocation(!input && !syncTest && atoi(argv[3]) ? Plasma::Types::Floating : Plasma::Types::BottomEdge);
    auto *dock = panel->createApplet("org.ndrco.layandock");
    if (!dock) return 3;
    auto *item = PlasmaQuick::AppletQuickItem::itemForApplet(dock);
    if (!item || dock->failedToLaunch()) {
        qWarning() << dock->launchErrorMessage();
        return 4;
    }

    if (input) return testInput(shell, panel, item);
    if (syncTest) {
        auto *otherPanel = shell.createContainment("org.kde.panel");
        otherPanel->setFormFactor(Plasma::Types::Horizontal);
        otherPanel->setLocation(Plasma::Types::BottomEdge);
        auto *other = PlasmaQuick::AppletQuickItem::itemForApplet(otherPanel->createApplet("org.ndrco.layandock"));
        QQuickWindow a, b;
        item->setParentItem(a.contentItem());
        other->setParentItem(b.contentItem());
        a.show();
        b.show();
        const bool reload = qEnvironmentVariableIsSet("LAYAN_TEST_RELOAD");
        const bool seed = qEnvironmentVariableIsSet("LAYAN_TEST_SEED");
        const int start = seed ? 5 : reload ? 4 : 0;
        for (int step = start; step < (start ? start + 1 : 4); ++step) {
            QTimer::singleShot(200 + 120 * step, [&, step] {
                QVariant ok;
                if (!QMetaObject::invokeMethod(item, "syncTest", Q_RETURN_ARG(QVariant, ok),
                        Q_ARG(QVariant, QVariant::fromValue(other)), Q_ARG(QVariant, step))
                    || !ok.toBool()) return app.exit(10 + step);
                if (step >= 3) app.quit();
            });
        }
        return app.exec();
    }
    const int width = atoi(argv[1]), height = atoi(argv[2]);
    QQuickWindow window;
    window.setColor(QColor("#8581a4"));
    window.resize(width, height);
    item->setParentItem(window.contentItem());
    item->setSize(window.size());
    if (!QMetaObject::invokeMethod(item, "setup", Q_ARG(QVariant, atoi(argv[4])),
            Q_ARG(QVariant, bool(atoi(argv[5]))), Q_ARG(QVariant, bool(atoi(argv[6]))),
            Q_ARG(QVariant, bool(atoi(argv[7]))), Q_ARG(QVariant, atoi(argv[8])))) return 5;
    window.show();
    auto *row = item->property("taskList").value<QQuickItem *>();
    if (!row) return 6;
    auto inspect = [&](int step) {
        dump(item, step);
        auto *frame = item->findChild<QQuickItem *>("test_backgroundItem");
        if (frame) qInfo() << "RADIUS" << frame->property("blurRadius").toReal();
        if (argc > 9) window.grabWindow().save(QString(argv[9]) + QString::number(step) + ".png");
    };
    auto move = [&](int x) {
        QPoint pt(x, height - 28);
        QCursor::setPos(window.mapToGlobal(pt));
        QMouseEvent event(QEvent::MouseMove, pt, window.mapToGlobal(pt),
                          Qt::NoButton, Qt::NoButton, Qt::NoModifier);
        QCoreApplication::sendEvent(&window, &event);
    };
    auto slotCenter = [&](int i) {
        const auto layout = row->property("layout").value<QJSValue>();
        return qRound(layout.property("slots").property(i).property("rest").toNumber());
    };
    const bool dragFocus = atoi(argv[8]) > 4 && !atoi(argv[5]);
    QTimer::singleShot(30, [&] { move(-20); });
    QTimer::singleShot(330, [&] { inspect(0); move(slotCenter(dragFocus ? 5 : atoi(argv[8]) ? 3 : 0)); });
    QTimer::singleShot(650, [&] {
        inspect(1);
        if (dragFocus) {
            // Release before the async drag image is ready. This exercises the
            // actual gesture without starting a platform drag in the test.
            QQuickItem *frame = nullptr;
            for (auto *delegate : row->childItems()) {
                frame = delegate->findChild<QQuickItem *>("test_focus");
                if (frame) break;
            }
            if (!frame) return app.exit(14);
            const auto center = frame->mapToScene(frame->boundingRect().center());
            auto send = [&](QEvent::Type type, int dx) {
                const auto pt = center + QPointF(dx, 0);
                QMouseEvent event(type, pt, window.mapToGlobal(pt),
                    type == QEvent::MouseMove ? Qt::NoButton : Qt::LeftButton,
                    type == QEvent::MouseButtonRelease ? Qt::NoButton : Qt::LeftButton, Qt::NoModifier);
                QCoreApplication::sendEvent(&window, &event);
            };
            send(QEvent::MouseButtonPress, 0);
            send(QEvent::MouseMove, -12);
            send(QEvent::MouseMove, -15);
            qInfo() << "DRAG" << frame->property("testDragging").toBool();
            send(QEvent::MouseButtonRelease, -15);
        }
        move(slotCenter(row->property("slotCount").toInt() - 1));
    });
    QTimer::singleShot(980, [&] { inspect(2); move(width + 20); });
    QTimer::singleShot(1310, [&] {
        inspect(3);
        auto *divider = item->findChild<QQuickItem *>("test_divider");
        if (!divider) return app.exit(7);
        move(qRound(divider->x() + divider->width() / 2));
    });
    QTimer::singleShot(1960, [&] {
        auto *divider = item->findChild<QQuickItem *>("test_divider");
        qInfo() << "HOVER" << divider->property("menuOpen").toBool();
        const auto pt = divider->mapToScene(divider->boundingRect().center());
        const auto button = atoi(argv[6]) ? Qt::LeftButton : Qt::RightButton;
        for (auto type : {QEvent::MouseButtonPress, QEvent::MouseButtonRelease}) {
            QMouseEvent event(type, pt, window.mapToGlobal(pt), button,
                              type == QEvent::MouseButtonPress ? button : Qt::NoButton, Qt::NoModifier);
            QCoreApplication::sendEvent(&window, &event);
        }
    });
    QTimer::singleShot(2150, [&] {
        qInfo() << "CLICK" << item->findChild<QQuickItem *>("test_divider")->property("menuOpen").toBool();
        if (atoi(argv[8]) == 0) {
            auto *divider = item->findChild<QQuickItem *>("test_divider");
            QMetaObject::invokeMethod(divider, "addApplication");
            for (auto *w : QGuiApplication::allWindows()) {
                if (!w->title().contains("Layan Dock")) continue;
                qInfo() << "PICKER" << w->isVisible();
                w->close();
                break;
            }
        }
        app.quit();
    });
    return app.exec();
}
