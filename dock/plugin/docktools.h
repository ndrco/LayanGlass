// SPDX-License-Identifier: GPL-2.0-or-later
#pragma once
#include <QObject>
#include "docksync.h"
#include <QPointer>
#include <QVariantList>
#include <qqmlregistration.h>

namespace Plasma { class Applet; }
namespace PlasmaQuick { class AppletQuickItem; }

namespace LayanDock {
// Shared by every dock and configuration page in this QML engine.
class Language : public QObject {
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(bool english READ english WRITE setEnglish NOTIFY englishChanged)
public:
    explicit Language(QObject *parent = nullptr);
    bool english() const { return m_english; }
    void setEnglish(bool english);
Q_SIGNALS:
    void englishChanged();
private:
    void reload();
    bool m_english = false;
};

class DockTools : public QObject {
    Q_OBJECT
    QML_ELEMENT
    Q_CLASSINFO("D-Bus Interface", "org.ndrco.LayanDock")
    Q_PROPERTY(DockSync *sync READ sync CONSTANT)
    Q_PROPERTY(bool launcherOpen READ launcherOpen NOTIFY launcherOpenChanged)
public:
    explicit DockTools(QObject *parent = nullptr);
    DockSync *sync() const;
    Q_INVOKABLE void connectSync(QObject *config, QObject *panel, int screen);
    Q_INVOKABLE QVariantList applications() const;
    Q_INVOKABLE QVariantList launcherSources() const;
    Q_INVOKABLE QObject *panelWindow(QObject *containment) const;
    Q_INVOKABLE QString launcherIcon(QObject *containment) const;
    Q_INVOKABLE void attachDock(QObject *applet);
    Q_INVOKABLE void syncPanelInput(QObject *window) const;
    Q_INVOKABLE void setSettingsIcon(QObject *window) const;
    Q_INVOKABLE bool isDockSettings(int pid, const QString &title) const;
    Q_INVOKABLE bool openLauncher(QObject *anchor);
    bool launcherOpen() const { return !m_openMenu.isNull(); }
    Q_INVOKABLE void toggleDesktop();
    Q_INVOKABLE QString trashIcon() const;
    Q_INVOKABLE void openTrash() const;
    Q_INVOKABLE bool studioInstalled() const;
    Q_INVOKABLE bool openStudio() const;
public Q_SLOTS:
    Q_SCRIPTABLE bool configure();
Q_SIGNALS:
    void trashChanged();
    void launcherOpenChanged();
private:
    QPointer<Plasma::Applet> m_dock;
    QPointer<PlasmaQuick::AppletQuickItem> m_ownMenu;
    QPointer<PlasmaQuick::AppletQuickItem> m_openMenu;
};
}
