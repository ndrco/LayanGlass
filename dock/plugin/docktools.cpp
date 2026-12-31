// SPDX-License-Identifier: GPL-2.0-or-later
#include "docktools.h"
#include <KConfig>
#include <KApplicationTrader>
#include <KService>
#include <algorithm>
#include <KDirWatch>
#include <QSettings>
#include <QStandardPaths>
#include <KConfigGroup>
#include <KDirNotify>
#include <KIO/OpenUrlJob>
#include <KNotificationJobUiDelegate>
#include <QAction>
#include <QDBusConnection>
#include <QDBusMessage>
#include <QDBusPendingCallWatcher>
#include <QDBusPendingReply>
#include <QDBusVariant>
#include <QFileInfo>
#include <QGuiApplication>
#include <QIcon>
#include <QProcess>
#include <QUrl>
#include <Plasma/Containment>
#include <Plasma/Corona>
#include <Plasma/PluginLoader>
#include <PlasmaQuick/AppletPopup>
#include <PlasmaQuick/AppletQuickItem>
#include <PlasmaQuick/ConfigView>
#include <PlasmaQuick/ContainmentView>
#include <QQuickWindow>
#include <QQmlEngine>

namespace LayanDock {
static QString settingsPath()
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
        + QStringLiteral("/layan-glass.ini");
}

Language::Language(QObject *parent) : QObject(parent)
{
    auto *watch = new KDirWatch(this);
    watch->addFile(settingsPath());
    connect(watch, &KDirWatch::dirty, this, &Language::reload);
    connect(watch, &KDirWatch::created, this, &Language::reload);
    connect(watch, &KDirWatch::deleted, this, &Language::reload);
    reload();
}

void Language::reload()
{
    QSettings settings(settingsPath(), QSettings::IniFormat);
    settings.sync();
    const bool en = settings.value(QStringLiteral("language")).toString() == QStringLiteral("en");
    if (m_english == en) return;
    m_english = en;
    Q_EMIT englishChanged();
}

void Language::setEnglish(bool english)
{
    QSettings settings(settingsPath(), QSettings::IniFormat);
    settings.setValue(QStringLiteral("language"), english ? QStringLiteral("en") : QStringLiteral("ru"));
    settings.sync();
    reload();
}

DockTools::DockTools(QObject *parent) : QObject(parent)
{
    using Notify = org::kde::KDirNotify;
    auto *watch = new Notify(QString(), QString(), QDBusConnection::sessionBus(), this);
    auto changed = [this](const QStringList &urls) {
        for (const auto &url : urls) {
            if (url.startsWith(QStringLiteral("trash:/"))) {
                Q_EMIT trashChanged();
                break;
            }
        }
    };
    connect(watch, &Notify::FilesAdded, this, [changed](const QString &url) { changed({url}); });
    connect(watch, &Notify::FilesChanged, this, changed);
    connect(watch, &Notify::FilesRemoved, this, changed);
}

QObject *DockTools::panelWindow(QObject *containment) const
{
    // The configuration dialog has its own window. Resolve the real PanelView
    // through this containment, never through the active window or screen id.
    auto *panel = qobject_cast<Plasma::Containment *>(containment);
    if (!panel || panel->containmentType() != Plasma::Containment::Panel
        || !PlasmaQuick::AppletQuickItem::hasItemForApplet(panel)) {
        return nullptr;
    }
    auto *item = PlasmaQuick::AppletQuickItem::itemForApplet(panel);
    auto *window = item ? item->window() : nullptr;
    if (!window || !window->property("visibilityMode").isValid()
        || !window->property("opacityMode").isValid() || !window->property("alignment").isValid()) {
        return nullptr;
    }
    QQmlEngine::setObjectOwnership(window, QQmlEngine::CppOwnership);
    return window;
}

static const QString kickoffId = QStringLiteral("org.kde.plasma.kickoff");

static Plasma::Applet *findKickoff(Plasma::Containment *host)
{
    if (!host || !host->corona()) return nullptr;
    // PlasmaShell.activateLauncherMenu can open the Dashboard instead of Kickoff.
    Plasma::Applet *fallback = nullptr;
    const auto panels = host->corona()->containments();
    for (auto *panel : panels) {
        if (panel->containmentType() != Plasma::Containment::Panel || panel->screen() < 0) continue;
        const auto widgets = panel->applets();
        for (auto *widget : widgets) {
            if (widget->pluginName() != kickoffId || widget->destroyed()) continue;
            if (panel->screen() == host->screen()) return widget;
            fallback = widget;
        }
    }
    return fallback;
}

QString DockTools::launcherIcon(QObject *containment) const
{
    if (auto *launcher = findKickoff(qobject_cast<Plasma::Containment *>(containment))) {
        const auto icon = launcher->config().group(QStringLiteral("General")).readEntry("icon", QString());
        if (!icon.isEmpty()) return icon;
    }
    return QIcon::hasThemeIcon(QStringLiteral("start-here-kubuntu"))
        ? QStringLiteral("start-here-kubuntu") : QStringLiteral("start-here-kde");
}

void DockTools::attachDock(QObject *applet)
{
    auto *dock = qobject_cast<Plasma::Applet *>(applet);
    if (!dock || m_dock || dock->pluginName() != QStringLiteral("org.ndrco.layandock")) return;
    m_dock = dock;
    // Export only the settings action of this live widget. Qt removes the
    // registration when the widget's QML object is destroyed.
    const auto path = QStringLiteral("/org/ndrco/LayanDock/widget_%1").arg(dock->id());
    auto bus = QDBusConnection::sessionBus();
    if (bus.isConnected() && !bus.registerObject(path, this, QDBusConnection::ExportScriptableSlots)) {
        qWarning() << "Layan Dock: could not register" << path << bus.lastError().message();
    }
}

DockSync *DockTools::sync() const
{
    static auto *hub = new DockSync(QCoreApplication::instance());
    return hub;
}

void DockTools::connectSync(QObject *config, QObject *panel, int screen)
{
    if (!m_dock || !m_dock->containment() || m_dock->containment()->containmentType() != Plasma::Containment::Panel) return;
    sync()->attach(m_dock->id(), screen, config, panel);
}

bool DockTools::configure()
{
    if (!m_dock || m_dock->destroyed() || !m_dock->containment() || m_dock->containment()->screen() < 0) return false;
    auto *action = m_dock->internalAction(QStringLiteral("configure"));
    if (!action || !action->isEnabled()) return false;
    action->trigger();
    return true;
}

void DockTools::syncPanelInput(QObject *window) const
{
    // On Wayland a fit-content panel can still have the input region of its
    // first, square frame when Plasma has finished resizing the surface.
    // Only repair our dedicated bottom panel, never the desktop or other widgets.
    auto *view = qobject_cast<PlasmaQuick::ContainmentView *>(window);
    if (!view || !m_dock || !view->isVisible() || view->size().isEmpty()) return;
    auto *panel = view->containment();
    if (!panel || panel != m_dock->containment() || panel->containmentType() != Plasma::Containment::Panel
        || panel->location() != Plasma::Types::BottomEdge || panel->applets().size() != 1
        || panel->backgroundHints() != Plasma::Types::NoBackground) return;

    // An empty mask already accepts input everywhere. Keep Plasma's upper
    // margin for floating panels and use logical coordinates at every scale.
    const QRegion mask = view->mask();
    if (mask.rectCount() != 1) return;
    const QRect previous = mask.boundingRect();
    QRect current(QPoint(), view->size());
    if (view->property("floating").toBool()) current.setTop(previous.top());
    if (current.isEmpty() || current == previous) return;
    view->setMask(current);
    view->update();
}

static PlasmaQuick::ConfigView *dockSettingsView(QObject *window)
{
    auto *view = qobject_cast<PlasmaQuick::ConfigView *>(window);
    if (!view || !view->applet() || view->applet()->pluginName() != QStringLiteral("org.ndrco.layandock")) return nullptr;
    return view;
}

void DockTools::setSettingsIcon(QObject *window) const
{
    // Plasma assigns the same "configure" icon to all applet dialogs.
    auto *view = dockSettingsView(window);
    if (!view) return;
    const auto icon = QIcon::fromTheme(view->applet()->icon());
    if (!icon.isNull()) view->setIcon(icon);
}

bool DockTools::isDockSettings(int pid, const QString &title) const
{
    // On Wayland the task model uses plasmashell.desktop for every widget's
    // configuration window. Match the actual view, including its localized title.
    if (pid != QCoreApplication::applicationPid() || title.isEmpty()) return false;
    const auto windows = QGuiApplication::allWindows();
    for (auto *window : windows) {
        if (window->title() == title && dockSettingsView(window)) return true;
    }
    return false;
}

static PlasmaQuick::AppletPopup *popupFor(PlasmaQuick::AppletQuickItem *item)
{
    if (!item) return nullptr;
    const auto windows = QGuiApplication::allWindows();
    for (auto *window : windows) {
        auto *popup = qobject_cast<PlasmaQuick::AppletPopup *>(window);
        if (popup && popup->appletInterface() == item) return popup;
    }
    return nullptr;
}

bool DockTools::openLauncher(QObject *anchor)
{
    using Item = PlasmaQuick::AppletQuickItem;
    auto *button = qobject_cast<QQuickItem *>(anchor);
    if (!button || !button->window() || !m_dock || !m_dock->containment()) return false;
    if (m_openMenu) {
        m_openMenu->setExpanded(false);
        return true;
    }

    // Reuse the native menu (including the user's favorites). Its popup has
    // its own visual parent, independent of the applet's place on the panel.
    auto *launcher = findKickoff(m_dock->containment());
    auto *item = launcher && Item::hasItemForApplet(launcher) ? Item::itemForApplet(launcher) : nullptr;
    auto *popup = popupFor(item);
    if (!popup) {
        if (!m_ownMenu) {
            // A standalone Kickoff is only needed when the layout lacks one.
            // Resolve its standalone config before parenting it to the dock so
            // it never becomes a second widget in the panel's Applets group.
            auto *local = Plasma::PluginLoader::self()->loadApplet(kickoffId, m_dock->id());
            if (!local || local->pluginName() != kickoffId || local->failedToLaunch()) {
                delete local;
                return false;
            }
            local->config();
            local->setParent(m_dock);
            local->init();
            m_ownMenu = Item::itemForApplet(local);
            if (!m_ownMenu || local->failedToLaunch()) {
                delete local;
                return false;
            }
            m_ownMenu->setVisible(false);
            m_ownMenu->setParentItem(button);
        }
        item = m_ownMenu;
        popup = popupFor(item);
    }
    if (!popup) return false;
    if (item->isExpanded()) item->setExpanded(false);

    // Restore the original button and edge even on Escape, focus loss or
    // dock removal. The other panel's widget and its shortcut stay intact.
    auto *session = new QObject(this);
    QPointer<QQuickItem> previous = popup->visualParent();
    const auto direction = popup->popupDirection();
    connect(session, &QObject::destroyed, popup, [window = QPointer(popup), previous, direction] {
        if (!window) return;
        window->setVisualParent(previous);
        window->setPopupDirection(direction);
    });
    connect(popup, &QObject::destroyed, session, [session] { delete session; });
    connect(button, &QObject::destroyed, session, [menu = QPointer(item)] {
        if (menu) menu->setExpanded(false);
    });
    connect(item, &Item::expandedChanged, session, [session](bool expanded) {
        if (!expanded) delete session;
    });
    connect(session, &QObject::destroyed, this, [this] {
        m_openMenu.clear();
        Q_EMIT launcherOpenChanged();
    });
    popup->setVisualParent(button);
    popup->setPopupDirection(Qt::TopEdge);
    m_openMenu = item;
    Q_EMIT launcherOpenChanged();
    item->setExpanded(true);
    return item->isExpanded();
}

void DockTools::toggleDesktop()
{
    // Use KWin's state even after a keyboard shortcut, a focus change or
    // a click on another panel. Never block the shell while querying it.
    const auto service = QStringLiteral("org.kde.KWin");
    const auto path = QStringLiteral("/KWin");
    auto query = QDBusMessage::createMethodCall(service, path, QStringLiteral("org.freedesktop.DBus.Properties"), QStringLiteral("Get"));
    query << service << QStringLiteral("showingDesktop");
    auto *pending = new QDBusPendingCallWatcher(QDBusConnection::sessionBus().asyncCall(query), this);
    connect(pending, &QDBusPendingCallWatcher::finished, this, [service, path](QDBusPendingCallWatcher *watcher) {
        QDBusPendingReply<QDBusVariant> reply = *watcher;
        watcher->deleteLater();
        if (reply.isError()) {
            qWarning() << "Layan Dock: cannot query KWin" << reply.error().message();
            return;
        }
        auto toggle = QDBusMessage::createMethodCall(service, path, service, QStringLiteral("showDesktop"));
        toggle << !reply.value().variant().toBool();
        QDBusConnection::sessionBus().send(toggle);
    });
}

QVariantList DockTools::applications() const
{
    auto apps = KApplicationTrader::query([](const KService::Ptr &app) {
        return app->isApplication() && !app->noDisplay() && app->showInCurrentDesktop()
            && !app->menuId().isEmpty();
    });
    std::sort(apps.begin(), apps.end(), [](const auto &a, const auto &b) {
        return QString::localeAwareCompare(a->name(), b->name()) < 0;
    });
    QVariantList result;
    for (const auto &app : apps) {
        QUrl url;
        url.setScheme(QStringLiteral("applications"));
        url.setPath(app->menuId());
        result.append(QVariantMap{{QStringLiteral("name"), app->name()},
                                  {QStringLiteral("icon"), app->icon()},
                                  {QStringLiteral("url"), url.toString()}});
    }
    return result;
}

QVariantList DockTools::launcherSources() const
{
    // One snapshot from disk. Never write into a running shell's config file.
    KConfig cfg(QStringLiteral("plasma-org.kde.plasma.desktop-appletsrc"), KConfig::SimpleConfig);
    const auto panels = cfg.group(QStringLiteral("Containments"));
    QVariantList result;
    for (const auto &id : panels.groupList()) {
        const auto panel = panels.group(id);
        if (panel.readEntry("plugin", QString()) != QStringLiteral("org.kde.panel")) continue;
        const auto apps = panel.group(QStringLiteral("Applets"));
        for (const auto &appId : apps.groupList()) {
            const auto app = apps.group(appId);
            const auto type = app.readEntry("plugin", QString());
            if (type != QStringLiteral("org.kde.plasma.icontasks")
                && type != QStringLiteral("org.kde.plasma.taskmanager")) continue;
            const auto general = app.group(QStringLiteral("Configuration")).group(QStringLiteral("General"));
            auto pins = general.readEntry("launchers", QStringList{});
            pins.removeAll(QString());
            if (pins.isEmpty()) continue;
            QVariantMap row;
            row.insert(QStringLiteral("panel"), id);
            row.insert(QStringLiteral("widget"), appId);
            row.insert(QStringLiteral("screen"), panel.readEntry("lastScreen", -1));
            row.insert(QStringLiteral("pins"), pins);
            result.append(row);
        }
    }
    return result;
}
QString DockTools::trashIcon() const
{
    KConfig cfg(QStringLiteral("trashrc"), KConfig::SimpleConfig);
    return cfg.group(QStringLiteral("Status")).readEntry("Empty", true)
        ? QStringLiteral("user-trash") : QStringLiteral("user-trash-full");
}
void DockTools::openTrash() const
{
    auto *job = new KIO::OpenUrlJob(QUrl(QStringLiteral("trash:/")), QStringLiteral("inode/directory"));
    job->setUiDelegate(new KNotificationJobUiDelegate(KJobUiDelegate::AutoHandlingEnabled));
    job->start();
}
bool DockTools::studioInstalled() const
{
    return QFileInfo(QStringLiteral("/usr/bin/layan-glass-configurator")).isExecutable();
}
bool DockTools::openStudio() const
{
    return studioInstalled() && QProcess::startDetached(QStringLiteral("/usr/bin/layan-glass-configurator"), QStringList{});
}
}
#include "moc_docktools.cpp"
