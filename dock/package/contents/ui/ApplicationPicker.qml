// SPDX-License-Identifier: GPL-2.0-or-later
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.ndrco.layandock as Dock

QQC2.ApplicationWindow {
    id: picker
    required property var applications
    signal chosen(string url)

    // A standalone window stays usable when the panel auto-hides.
    transientParent: null
    visible: true
    title: Dock.Language.english ? "Pin an application — Layan Dock" : "Закрепить приложение — Layan Dock"
    width: Kirigami.Units.gridUnit * 23
    height: Kirigami.Units.gridUnit * 26
    minimumWidth: Kirigami.Units.gridUnit * 16
    minimumHeight: Kirigami.Units.gridUnit * 12

    function choose(index) {
        if (index < 0 || index >= results.count) return
        chosen(results.model[index].url)
        close()
    }
    Shortcut {
        sequences: [StandardKey.Cancel]
        onActivated: picker.close()
    }
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: Kirigami.Units.largeSpacing
        Kirigami.SearchField {
            id: search
            Layout.fillWidth: true
            focus: true
            placeholderText: Dock.Language.english ? "Search applications" : "Поиск приложений"
            onAccepted: picker.choose(results.currentIndex)
            Keys.onDownPressed: results.incrementCurrentIndex()
            Keys.onUpPressed: results.decrementCurrentIndex()
        }
        QQC2.ScrollView {
            Layout.fillHeight: true
            Layout.fillWidth: true
            contentWidth: availableWidth
            ListView {
                id: results
                clip: true
                model: {
                    const query = search.text.trim().toLocaleLowerCase()
                    return picker.applications.filter(app =>
                        app.name.toLocaleLowerCase().includes(query) || app.url.toLocaleLowerCase().includes(query))
                }
                onModelChanged: currentIndex = model.length ? 0 : -1
                Keys.onReturnPressed: picker.choose(currentIndex)
                delegate: QQC2.ItemDelegate {
                    required property var modelData
                    required property int index
                    width: ListView.view.width
                    text: modelData.name
                    icon.name: modelData.icon || "application-x-executable"
                    highlighted: ListView.isCurrentItem
                    onClicked: picker.choose(index)
                }
                QQC2.Label {
                    anchors.centerIn: parent
                    visible: results.count === 0
                    text: Dock.Language.english ? "No applications found" : "Приложения не найдены"
                }
            }
        }
        QQC2.Button {
            Layout.alignment: Qt.AlignRight
            text: Dock.Language.english ? "Cancel" : "Отмена"
            onClicked: picker.close()
        }
    }
}
