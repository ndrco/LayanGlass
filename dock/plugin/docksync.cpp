// SPDX-License-Identifier: GPL-2.0-or-later
#include "docksync.h"
#include <QFile>
#include <QJsonDocument>
#include <QQmlProperty>
#include <QSaveFile>
#include <QStandardPaths>
#include <QTimer>

namespace LayanDock {
static const QMap<QString, QStringList> groups = {
    {"pins", {"launchers"}},
    {"appearance", {"iconSize", "magnification", "amplitud", "iconSpacing", "showReflection",
                    "showTrash", "taskHoverEffect", "showToolTips", "highlightWindows",
                    "indicateAudioStreams", "interactiveMute", "tooltipControls", "fill"}},
    // showOnlyCurrentScreen belongs to the individual monitor.
    {"behavior", {"reduceMotion", "showOnlyCurrentDesktop", "showOnlyCurrentActivity",
                  "showOnlyMinimized", "unhideOnAttention", "groupingStrategy", "groupedTaskVisualization",
                  "groupPopups", "onlyGroupWhenFull", "groupingAppIdBlacklist", "groupingLauncherUrlBlacklist",
                  "sortingStrategy", "separateLaunchers", "hideLauncherOnStart", "wheelEnabled",
                  "wheelSkipMinimized", "middleClickAction", "minimizeActiveTaskOnClick", "reverseMode"}},
    {"panel", {"alignment", "visibilityMode"}}
};

static QString path()
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) + "/layan-dock-sync.json";
}

DockSync::DockSync(QObject *parent) : QObject(parent)
{
    QFile file(path());
    if (!file.open(QIODevice::ReadOnly)) return;
    const auto data = QJsonDocument::fromJson(file.readAll()).toVariant().toMap();
    for (const auto &id : data.value("members").toList()) m_members.append(id.toInt());
    m_options = data.value("options").toStringList();
    m_source = data.value("source").toInt();
    m_values = data.value("values").toMap();
}

bool DockSync::save() const
{
    const QVariantMap data{{"members", m_members}, {"options", m_options},
                           {"source", m_source}, {"values", m_values}};
    QSaveFile file(path());
    const auto bytes = QJsonDocument::fromVariant(data).toJson();
    return file.open(QIODevice::WriteOnly) && file.setPermissions(QFile::ReadOwner | QFile::WriteOwner)
        && file.write(bytes) == bytes.size() && file.commit();
}

QVariantList DockSync::docks() const
{
    QVariantList result;
    for (auto it = m_peers.cbegin(); it != m_peers.cend(); ++it) {
        result.append(QVariantMap{{"id", it.key()}, {"screen", it->screen}});
    }
    return result;
}

QVariantMap DockSync::read(const Peer &peer) const
{
    QVariantMap result;
    for (const auto &group : m_options) {
        auto *target = group == "panel" ? peer.panel.data() : peer.config.data();
        if (!target) continue;
        for (const auto &key : groups.value(group)) {
            auto value = QQmlProperty::read(target, key);
            if (!value.isValid()) continue;
            if (key == "launchers" || key.endsWith("Blacklist")) value = value.toStringList();
            result.insert(key, value);
        }
    }
    return result;
}

void DockSync::attach(int id, int screen, QObject *config, QObject *panel)
{
    if (!config || id <= 0) return;
    auto &peer = m_peers[id];
    if (peer.config == config && peer.panel == panel && peer.screen == screen) return;
    peer = {screen, config, panel, {}};
    connect(config, &QObject::destroyed, this, [this, id]() {
        if (m_peers.contains(id) && !m_peers[id].config) {
            m_peers.remove(id);
            Q_EMIT docksChanged();
        }
    });
    for (auto it = groups.cbegin(); it != groups.cend(); ++it) {
        QObject *target = it.key() == "panel" ? panel : config;
        if (!target) continue;
        for (const auto &key : it.value()) {
            QQmlProperty(target, key).connectNotifySignal(this, SLOT(changed()));
        }
    }
    // A disconnected monitor may come back with stale local values. Only
    // seed a new group from the selected source, regardless of load order.
    if (m_members.contains(id) && m_values.isEmpty() && id == m_source) {
        m_values = read(peer);
        if (!save()) qWarning("Layan Dock: could not save initial sync state");
        for (const auto &member : m_members) apply(member.toInt());
    } else {
        apply(id);
    }
    Q_EMIT docksChanged();
}

bool DockSync::configure(QVariantList ids, QStringList options, int source)
{
    if (!ids.isEmpty() && (ids.size() < 2 || !m_peers.contains(source)
        || !ids.contains(source) || options.isEmpty())) return false;
    if (!options.contains("pins")) options.removeAll("order");
    for (const auto &option : options) if (!groups.contains(option) && option != "order") return false;
    for (auto &id : ids) {
        id = id.toInt();
        if (!m_peers.contains(id.toInt()) && !m_members.contains(id)) return false;
    }
    const auto previousMembers = m_members;
    const auto previousOptions = m_options;
    const auto previousValues = m_values;
    const int previousSource = m_source;
    m_members = ids;
    m_options = ids.isEmpty() ? QStringList{} : options;
    m_source = ids.isEmpty() ? 0 : source;
    m_values = ids.isEmpty() ? QVariantMap{} : read(m_peers[source]);
    if ((!ids.isEmpty() && m_values.isEmpty()) || !save()) {
        m_members = previousMembers;
        m_options = previousOptions;
        m_values = previousValues;
        m_source = previousSource;
        return false;
    }
    for (const auto &member : m_members) apply(member.toInt());
    Q_EMIT settingsChanged();
    return true;
}

void DockSync::apply(int id)
{
    if (!m_members.contains(id) || !m_peers.contains(id)) return;
    auto &peer = m_peers[id];
    const auto local = read(peer);
    for (auto it = local.cbegin(); it != local.cend(); ++it) {
        const auto key = it.key();
        if (!m_values.contains(key)) continue;
        QVariant value = m_values.value(key);
        if (key == "launchers" || key.endsWith("Blacklist")) value = value.toStringList();
        if (key == "launchers" && !m_options.contains("order")) {
            // Keep the relative order of surviving local pins. Append new ones.
            const auto pins = value.toStringList();
            QStringList result;
            for (const auto &pin : it->toStringList()) if (pins.contains(pin)) result.append(pin);
            for (const auto &pin : pins) if (!result.contains(pin)) result.append(pin);
            value = result;
        }
        if (it.value() == value) continue;
        auto *target = groups.value("panel").contains(key) ? peer.panel.data() : peer.config.data();
        if (target && !QQmlProperty::write(target, key, value))
            qWarning() << "Layan Dock: failed to synchronize" << key;
    }
    peer.previous = read(peer);
}

void DockSync::changed()
{
    if (m_pending || m_members.isEmpty() || m_values.isEmpty()) return;
    m_pending = true;
    QTimer::singleShot(0, this, &DockSync::flush);
}

void DockSync::flush()
{
    m_pending = false;
    // Merge only changed keys so edits to different settings in the same
    // event-loop turn cannot undo each other. Echoes compare equal.
    QVariantMap next = m_values;
    for (const auto &member : m_members) {
        const auto it = m_peers.constFind(member.toInt());
        if (it == m_peers.cend() || !it->config) continue;
        const auto current = read(*it);
        for (auto k = current.cbegin(); k != current.cend(); ++k)
            if (it->previous.value(k.key()) != k.value()) next.insert(k.key(), k.value());
    }
    if (next == m_values) return;
    m_values = next;
    if (!save()) qWarning("Layan Dock: could not persist synchronization");
    for (const auto &member : m_members) apply(member.toInt());
}
}

#include "moc_docksync.cpp"
