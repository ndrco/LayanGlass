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
    readonly property bool unsavedChanges: panelSettings.changed
    function saveConfig() { panelSettings.apply() }
    property alias cfg_showTrash: trash.checked
    property alias cfg_reduceMotion: reduced.checked
    property var cfg_launchers: []
    property var sources: tools.launcherSources()
    readonly property var selected: chooser.currentIndex >= 0 && chooser.currentIndex < sources.length
        ? sources[chooser.currentIndex].pins : []
    property string note: ""
    Dock.DockTools { id: tools }
    Connections {
        target: Dock.Language
        function onEnglishChanged() { page.note = "" }
    }
    onWindowChanged: if (Window.window) tools.setSettingsIcon(Window.window)

    function stagePins() {
        if (!selected.length) return
        const updated = Array.from(selected)
        if (merge.checked) {
            for (const pin of cfg_launchers) {
                if (!updated.includes(pin)) updated.push(pin)
            }
        }
        cfg_launchers = updated
        note = Dock.Language.english
            ? "Pinned apps ready: " + updated.length + ". Click Apply or Cancel."
            : "Подготовлено закреплений — " + updated.length + ". Нажми «Применить» или «Отмена»."
    }
    ColumnLayout {
        spacing: Kirigami.Units.smallSpacing
        RowLayout {
            QQC2.Label { text: Dock.Language.english ? "Language" : "Язык" }
            QQC2.ComboBox {
                model: ["Русский", "English"]
                currentIndex: Dock.Language.english ? 1 : 0
                onActivated: index => Dock.Language.english = index === 1
            }
        }
        Kirigami.Heading { level: 3; text: (Dock.Language.english ? "Bottom panel" : "Нижняя панель") }
        PanelSettings {
            id: panelSettings
            Layout.fillWidth: true
            panel: tools.panelWindow(Plasmoid.containment)
            visible: !!panel
        }
        QQC2.Label {
            visible: !panelSettings.panel
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: (Dock.Language.english ? "Windows can cover a desktop widget. Add a dedicated Layan Dock panel via the configurator or the Add Panel menu." : "Виджет на рабочем столе перекрывается окнами. Добавь отдельную панель Layan Dock через конфигуратор или меню «Добавить панель».")
        }
        QQC2.CheckBox {
            id: trash
            text: (Dock.Language.english ? "Show Trash to the right of applications" : "Корзина справа от приложений")
        }
        QQC2.CheckBox {
            id: reduced
            text: (Dock.Language.english ? "Disable zoom and bounce (RDP)" : "Без увеличения и подпрыгивания (RDP)")
        }
        QQC2.Button {
            visible: tools.studioInstalled()
            icon.name: "layan-glass-configurator"
            text: (Dock.Language.english ? "Open Layan Glass Configurator" : "Открыть конфигуратор Layan Glass")
            onClicked: if (!tools.openStudio()) page.note = (Dock.Language.english ? "Could not start the configurator." : "Не удалось запустить конфигуратор.")
        }
        Kirigami.Separator { Layout.fillWidth: true; Layout.topMargin: Kirigami.Units.smallSpacing }
        Kirigami.Heading { level: 3; text: (Dock.Language.english ? "Pinned applications" : "Закреплённые приложения") }
        QQC2.Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: page.sources.length ? (Dock.Language.english ? "Select a standard Plasma panel. Its settings will stay unchanged." : "Выбери штатную панель Plasma. Её настройки останутся прежними.")
                : (Dock.Language.english ? "No standard panel with pinned applications was found in the saved Plasma layout. You can pin applications manually." : "В сохранённой раскладке Plasma нет штатных панелей со списком закреплений. Можно закрепить приложения вручную.")
        }
        RowLayout {
            Layout.fillWidth: true
            QQC2.ComboBox {
                id: chooser
                visible: page.sources.length > 0
                Layout.fillWidth: true
                textRole: Dock.Language.english ? "en" : "ru"
                model: page.sources.map(row => ({
                    en: "Panel #" + row.panel + " · widget #" + row.widget
                        + (row.screen >= 0 ? " · screen " + row.screen : "") + " · " + row.pins.length + " items",
                    ru: "Панель №" + row.panel + " · виджет №" + row.widget
                        + (row.screen >= 0 ? " · экран " + row.screen : "") + " · " + row.pins.length + " шт."
                }))
                onActivated: page.note = ""
            }
            QQC2.Button {
                text: (Dock.Language.english ? "Refresh" : "Обновить")
                icon.name: "view-refresh"
                onClicked: { page.sources = tools.launcherSources(); page.note = "" }
            }
        }
        QQC2.Label {
            Layout.fillWidth: true
            visible: page.selected.length > 0
            textFormat: Text.PlainText
            wrapMode: Text.Wrap
            text: Array.from(page.selected, p => p.replace(/^applications:/, "").replace(/\.desktop$/, "")).join("  ·  ")
        }
        QQC2.CheckBox {
            id: merge
            visible: page.selected.length > 0
            checked: true
            text: (Dock.Language.english ? "Keep additional Layan Dock pins at the end" : "Сохранить дополнительные закрепления Layan Dock в конце")
        }
        QQC2.Label {
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            visible: page.selected.length > 0 && !merge.checked
            text: (Dock.Language.english ? "Applying this list will replace the current pins on this dock." : "После применения выбранный список заменит текущие закрепления этого дока.")
        }
        QQC2.Button {
            visible: page.selected.length > 0
            text: (Dock.Language.english ? "Copy pinned applications" : "Скопировать закрепления")
            icon.name: "edit-copy"
            onClicked: page.stagePins()
        }
        QQC2.Label {
            Layout.fillWidth: true
            visible: text.length > 0
            wrapMode: Text.WordWrap
            text: page.note
        }
    }
}
