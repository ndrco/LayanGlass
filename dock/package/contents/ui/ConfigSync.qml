// SPDX-License-Identifier: GPL-2.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCMUtils
import org.kde.plasma.plasmoid
import org.ndrco.layandock as Dock

KCMUtils.SimpleKCM {
    id: page
    Dock.DockTools { id: tools }
    readonly property bool en: Dock.Language.english
    readonly property var hub: tools.sync
    readonly property var available: Array.from(hub.docks)
    property var selected: []
    property var options: []
    property bool linked: false
    property bool dirty: false
    property bool failed: false
    readonly property var sources: available.filter(row => selected.includes(row.id))
    readonly property bool valid: !linked || (selected.length >= 2 && options.length > 0 && source.currentIndex >= 0)
    readonly property bool unsavedChanges: dirty && valid

    function label(row) {
        return (en ? "Screen " : "Экран ") + row.screen + " · Layan Dock №" + row.id
    }
    function reset() {
        linked = hub.members.length > 0
        selected = linked ? Array.from(hub.members) : available.map(row => row.id)
        options = linked ? Array.from(hub.options) : ["pins", "order", "appearance"]
        const here = sources.findIndex(row => row.id === Plasmoid.id)
        source.currentIndex = here >= 0 ? here : (sources.length ? 0 : -1)
        dirty = false
        failed = false
    }
    function toggle(list, value, checked) {
        dirty = true
        return checked ? [...list, value] : list.filter(item => item !== value)
    }
    function saveConfig() {
        if (!unsavedChanges) return
        const ok = linked ? hub.configure(selected, options, sources[source.currentIndex].id)
                          : hub.configure([], [], 0)
        failed = !ok
        dirty = !ok
    }
    Component.onCompleted: reset()
    Connections {
        target: page.hub
        function onSettingsChanged() { page.reset() }
        function onDocksChanged() { Qt.callLater(page.reset) }
    }
    ColumnLayout {
        spacing: Kirigami.Units.smallSpacing
        QQC2.CheckBox {
            text: page.en ? "Link dock panels" : "Связать панели Layan Dock"
            checked: page.linked
            onToggled: { page.linked = checked; page.dirty = true }
        }
        QQC2.Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: page.en ? "Unlinking keeps each dock’s current settings. The current-screen window filter always stays local."
                          : "При отключении у каждого дока останутся его текущие настройки. Фильтр окон текущего экрана всегда настраивается отдельно."
        }
        ColumnLayout {
            enabled: page.linked
            Layout.fillWidth: true
            Repeater {
                model: page.available
                QQC2.CheckBox {
                    required property var modelData
                    text: page.label(modelData)
                    checked: page.selected.includes(modelData.id)
                    onToggled: page.selected = page.toggle(page.selected, modelData.id, checked)
                }
            }
            QQC2.Label { text: page.en ? "Copy settings from" : "Взять настройки из" }
            QQC2.ComboBox {
                id: source
                Layout.fillWidth: true
                model: page.sources
                displayText: currentIndex >= 0 && currentIndex < page.sources.length ? page.label(page.sources[currentIndex]) : ""
                delegate: QQC2.ItemDelegate {
                    required property var modelData
                    width: source.width
                    text: page.label(modelData)
                }
                onActivated: page.dirty = true
            }
            QQC2.Label {
                Layout.fillWidth: true
                wrapMode: Text.WordWrap
                text: page.en ? "Apply replaces the selected settings on the other linked docks. Later changes sync both ways."
                              : "После применения выбранные параметры заменят настройки остальных связанных доков. Дальше изменения передаются в обе стороны."
            }
            Repeater {
                model: [
                    { key: "pins", en: "Pinned applications", ru: "Закреплённые приложения" },
                    { key: "order", en: "Pin order", ru: "Порядок закреплений" },
                    { key: "appearance", en: "Appearance", ru: "Внешний вид" },
                    { key: "behavior", en: "Behavior", ru: "Поведение" },
                    { key: "panel", en: "Panel alignment and visibility", ru: "Выравнивание и видимость панели" }
                ]
                QQC2.CheckBox {
                    required property var modelData
                    text: page.en ? modelData.en : modelData.ru
                    enabled: modelData.key !== "order" || page.options.includes("pins")
                    checked: page.options.includes(modelData.key)
                    onToggled: {
                        let next = page.toggle(page.options, modelData.key, checked)
                        if (!checked && modelData.key === "pins") next = next.filter(key => key !== "order")
                        page.options = next
                    }
                }
            }
        }
        QQC2.Label {
            visible: !page.valid || page.failed
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: page.failed ? (page.en ? "Could not save synchronization settings." : "Не удалось сохранить параметры синхронизации.")
                : (page.en ? "Choose at least two docks and one setting." : "Выбери хотя бы два дока и один параметр.")
        }
    }
}
