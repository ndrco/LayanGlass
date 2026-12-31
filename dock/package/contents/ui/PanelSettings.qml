// SPDX-License-Identifier: GPL-2.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import org.ndrco.layandock as Dock
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    id: form
    required property var panel
    // Plasma 6.6 PanelView::VisibilityMode and OpacityMode, in enum order.
    readonly property var alignments: [Qt.AlignLeft, Qt.AlignCenter, Qt.AlignRight]
    property int alignment: panel?.alignment ?? Qt.AlignCenter
    property int visibilityMode: panel?.visibilityMode ?? 3
    property int translucency: panel?.opacityMode ?? 2
    readonly property bool changed: !!panel && (alignment !== panel.alignment
        || visibilityMode !== panel.visibilityMode || translucency !== panel.opacityMode)

    function apply() {
        if (!panel) return
        if (panel.alignment !== alignment) panel.alignment = alignment
        if (panel.visibilityMode !== visibilityMode) panel.visibilityMode = visibilityMode
        if (panel.opacityMode !== translucency) panel.opacityMode = translucency
    }

    QQC2.ComboBox {
        Kirigami.FormData.label: (Dock.Language.english ? "Alignment" : "Выравнивание")
        textRole: Dock.Language.english ? "en" : "ru"
        model: [{ en: "Left", ru: "Слева" },
            { en: "Center", ru: "По центру" },
            { en: "Right", ru: "Справа" }]
        currentIndex: form.alignments.indexOf(form.alignment)
        onActivated: index => form.alignment = form.alignments[index]
    }
    QQC2.ComboBox {
        Kirigami.FormData.label: (Dock.Language.english ? "Visibility" : "Видимость")
        textRole: Dock.Language.english ? "en" : "ru"
        model: [{ en: "Always visible", ru: "Всегда видима" },
            { en: "Auto-hide", ru: "Автоматически скрывать" },
            { en: "Dodge windows", ru: "Уклоняться от окон" },
            { en: "Windows go below", ru: "Окна под панелью" }]
        currentIndex: form.visibilityMode
        onActivated: index => form.visibilityMode = index
    }
    QQC2.ComboBox {
        Kirigami.FormData.label: (Dock.Language.english ? "Opacity" : "Полупрозрачность")
        textRole: Dock.Language.english ? "en" : "ru"
        model: [{ en: "Adaptive", ru: "Адаптивно" },
            { en: "Opaque", ru: "Непрозрачно" },
            { en: "Translucent", ru: "Полупрозрачно" }]
        currentIndex: form.translucency
        onActivated: index => form.translucency = index
    }
}
