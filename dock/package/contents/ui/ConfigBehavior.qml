/*
    SPDX-FileCopyrightText: 2013 Eike Hein <hein@kde.org>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import org.ndrco.layandock as Dock
import QtQuick.Controls as QQC2
import QtQuick.Layouts

import org.kde.kcmutils as KCMUtils
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid

import org.kde.plasma.workspace.dbus as DBus
import org.kde.taskmanager as TaskManager

KCMUtils.SimpleKCM {
    id: root

    property int cfg_groupingStrategy
    property int cfg_groupedTaskVisualization
    property alias cfg_groupPopups: groupPopups.checked
    property alias cfg_onlyGroupWhenFull: onlyGroupWhenFull.checked
    property int cfg_sortingStrategy
    property alias cfg_separateLaunchers: separateLaunchers.checked
    property alias cfg_hideLauncherOnStart: hideLauncherOnStart.checked
    property int cfg_middleClickAction
    property int cfg_wheelEnabled
    property alias cfg_wheelSkipMinimized: wheelSkipMinimized.checked
    property alias cfg_showOnlyCurrentScreen: showOnlyCurrentScreen.checked
    property alias cfg_showOnlyCurrentDesktop: showOnlyCurrentDesktop.checked
    property alias cfg_showOnlyCurrentActivity: showOnlyCurrentActivity.checked
    property alias cfg_showOnlyMinimized: showOnlyMinimized.checked
    property alias cfg_minimizeActiveTaskOnClick: minimizeActive.checked
    property alias cfg_unhideOnAttention: unhideOnAttention.checked
    property alias cfg_reverseMode: reverseMode.checked

    headerPaddingEnabled: false
    header: ColumnLayout {
        spacing: Kirigami.Units.smallSpacing

        Kirigami.InlineMessage {
            id: annoyingAppWorkaroundMessage

            Layout.fillWidth: true
            position: Kirigami.InlineMessage.Position.Header

            text: (Dock.Language.english ? "If you're using this setting to work around an application that demands attention too often, first look for a setting in the app to disable that behavior. If you don't find one, consider reporting this as a bug to the app's developer." : "Если приложение слишком часто требует внимания, проверь его настройки. Если отключить уведомления нельзя, сообщи об этом разработчику.")
        }
    }

    DBus.DBusServiceWatcher {
        id: effectWatcher
        busType: DBus.BusType.Session
        watchedService: "org.kde.KWin.Effect.WindowView1"
    }

    Kirigami.FormLayout {
        anchors.left: parent.left
        anchors.right: parent.right

        QQC2.ComboBox {
            id: groupingStrategy
            currentIndex: root.cfg_groupingStrategy
            onActivated: index => root.cfg_groupingStrategy = index
            Kirigami.FormData.label: (Dock.Language.english ? "Group:" : "Группировка:")
            Layout.fillWidth: true
            Layout.minimumWidth: Kirigami.Units.gridUnit * 14
            textRole: Dock.Language.english ? "en" : "ru"
            model: [
                { en: "Do not group", ru: "Не группировать" },
                { en: "By program name", ru: "По названию программы" }
            ]
        }

        QQC2.ComboBox {
            id: groupedTaskVisualization
            currentIndex: root.cfg_groupedTaskVisualization
            onActivated: index => root.cfg_groupedTaskVisualization = index
            Kirigami.FormData.label: (Dock.Language.english ? "Clicking grouped task:" : "Щелчок по группе:")
            Layout.fillWidth: true
            Layout.minimumWidth: Kirigami.Units.gridUnit * 14

            enabled: groupingStrategy.currentIndex !== 0

            textRole: Dock.Language.english ? "en" : "ru"
            model: [
                { en: "Cycles through tasks", ru: "Переключать задачи" },
                { en: "Shows small window previews", ru: "Показывать маленькие миниатюры окон" },
                { en: "Shows large window previews", ru: "Показывать крупные миниатюры окон" },
                { en: "Shows textual list", ru: "Показывать список" },
            ]

            Accessible.name: currentText
            Accessible.onPressAction: root.cfg_groupedTaskVisualization = currentIndex === count - 1 ? 0 : (currentIndex + 1)
        }
        // "You asked for Window View but Window View is not available" message
        Kirigami.InlineMessage {
            Layout.fillWidth: true
            visible: groupedTaskVisualization.currentIndex === 2 && !effectWatcher.registered
            type: Kirigami.MessageType.Warning
            text: (Dock.Language.english ? "The compositor does not support displaying windows side by side, so a textual list will be displayed instead." : "Композитный менеджер не поддерживает показ окон рядом. Будет показан список.")
        }

        Item {
            Kirigami.FormData.isSection: true
        }

        QQC2.CheckBox {
            id: groupPopups
            visible: (Plasmoid.pluginName !== "org.ndrco.layandock")
            text: (Dock.Language.english ? "Combine into single button" : "Объединять в одну кнопку")
            enabled: groupingStrategy.currentIndex > 0
        }

        QQC2.CheckBox {
            id: onlyGroupWhenFull
            visible: (Plasmoid.pluginName !== "org.ndrco.layandock")
            text: (Dock.Language.english ? "Group only when the Task Manager is full" : "Группировать только при нехватке места")
            enabled: groupingStrategy.currentIndex > 0 && groupPopups.checked
            Accessible.onPressAction: toggle()
        }

        Item {
            Kirigami.FormData.isSection: true
            visible: (Plasmoid.pluginName !== "org.ndrco.layandock")
        }

        QQC2.ComboBox {
            id: sortingStrategy
            Kirigami.FormData.label: (Dock.Language.english ? "Sort:" : "Сортировка:")
            Layout.fillWidth: true
            Layout.minimumWidth: Kirigami.Units.gridUnit * 14
            valueRole: "value"
            textRole: Dock.Language.english ? "en" : "ru"
            model: [
                {
                    en: "Do not sort", ru: "Не сортировать",
                    "value": TaskManager.TasksModel.SortDisabled,
                },
                {
                    en: "Manually", ru: "Вручную",
                    "value": TaskManager.TasksModel.SortManual,
                },
                {
                    en: "Alphabetically", ru: "По алфавиту",
                    "value": TaskManager.TasksModel.SortAlpha,
                },
                {
                    en: "By desktop", ru: "По рабочим столам",
                    "value": TaskManager.TasksModel.SortVirtualDesktop,
                },
                {
                    en: "By activity", ru: "По комнатам",
                    "value": TaskManager.TasksModel.SortActivity,
                },
                {
                    en: "By horizontal window position", ru: "По горизонтальному положению окон",
                    "value": TaskManager.TasksModel.SortWindowPositionHorizontal,
                },
            ]
            onActivated: root.cfg_sortingStrategy = currentValue
            currentIndex: model.findIndex(item => item.value === root.cfg_sortingStrategy)
        }

        QQC2.CheckBox {
            id: separateLaunchers
            visible: (Plasmoid.pluginName !== "org.ndrco.layandock")
            text: (Dock.Language.english ? "Keep launchers separate" : "Отделять значки запуска")
            enabled: sortingStrategy.currentValue === TaskManager.TasksModel.SortManual
        }

        QQC2.CheckBox {
            id: hideLauncherOnStart
            visible: (Plasmoid.pluginName !== "org.ndrco.layandock")
            text: (Dock.Language.english ? "Hide launchers after application startup" : "Скрывать значки запуска после запуска приложений")
        }

        Item {
            Kirigami.FormData.isSection: true
            visible: (Plasmoid.pluginName !== "org.ndrco.layandock")
        }

        QQC2.CheckBox {
            id: minimizeActive
            Kirigami.FormData.label: (Dock.Language.english ? "Clicking active task:" : "Щелчок по активной задаче:")
            text: (Dock.Language.english ? "Minimizes the task" : "Сворачивать окно")
        }

        QQC2.ComboBox {
            id: middleClickAction
            currentIndex: root.cfg_middleClickAction
            onActivated: index => root.cfg_middleClickAction = index
            Kirigami.FormData.label: (Dock.Language.english ? "Middle-clicking any task:" : "Щелчок средней кнопкой:")
            Layout.fillWidth: true
            Layout.minimumWidth: Kirigami.Units.gridUnit * 14
            textRole: Dock.Language.english ? "en" : "ru"
            model: [
                { en: "Does nothing", ru: "Ничего не делать" },
                { en: "Closes window or group", ru: "Закрывать окно или группу" },
                { en: "Opens a new window", ru: "Открывать новое окно" },
                { en: "Minimizes/Restores window or group", ru: "Сворачивать или восстанавливать окно или группу" },
                { en: "Toggles grouping", ru: "Переключать группировку" },
                { en: "Brings it to the current virtual desktop", ru: "Переносить на текущий рабочий стол" }
            ]
        }

        Item {
            Kirigami.FormData.isSection: true
        }

        QQC2.ComboBox {
            id: wheelEnabled
            currentIndex: root.cfg_wheelEnabled
            onActivated: index => root.cfg_wheelEnabled = index
            Kirigami.FormData.label: (Dock.Language.english ? "Scrolling behavior:" : "Прокрутка:")
            Layout.fillWidth: true
            Layout.minimumWidth: Kirigami.Units.gridUnit * 14
            textRole: Dock.Language.english ? "en" : "ru"
            model: [
                { en: "Does nothing", ru: "Ничего не делать" },
                { en: "Cycles through all tasks", ru: "Переключать все задачи" },
                { en: "Cycles through the hovered task’s windows", ru: "Переключать окна под указателем" },
                { en: "Adjusts the hovered task’s volume", ru: "Менять громкость задачи под указателем" },
            ]
        }

        QQC2.CheckBox {
            id: wheelSkipMinimized
            leftPadding: mirrored ? 0 : (wheelEnabled.indicator.width + wheelEnabled.spacing)
            rightPadding: mirrored ? (wheelEnabled.indicator.width + wheelEnabled.spacing) : 0
            text: (Dock.Language.english ? "Skip minimized tasks" : "Пропускать свёрнутые окна")
            enabled: wheelEnabled.currentIndex !== 0 // None
        }

        Item {
            Kirigami.FormData.isSection: true
        }

        QQC2.CheckBox {
            id: showOnlyCurrentDesktop
            Kirigami.FormData.label: (Dock.Language.english ? "Show only tasks:" : "Показывать только задачи:")
            text: (Dock.Language.english ? "From the current desktop" : "С текущего рабочего стола")
        }

        QQC2.CheckBox {
            id: showOnlyCurrentActivity
            text: (Dock.Language.english ? "From the current activity" : "Из текущей комнаты")
        }

        QQC2.CheckBox {
            id: showOnlyCurrentScreen
            text: (Dock.Language.english ? "From the current screen" : "С текущего экрана")
        }

        QQC2.CheckBox {
            id: showOnlyMinimized
            text: (Dock.Language.english ? "That are minimized" : "Со свёрнутыми окнами")
        }

        Item {
            Kirigami.FormData.isSection: true
        }

        QQC2.CheckBox {
            id: unhideOnAttention
            Kirigami.FormData.label: (Dock.Language.english ? "When panel is hidden:" : "Когда панель скрыта:")
            text: (Dock.Language.english ? "Unhide when a window wants attention" : "Показывать панель, если окно требует внимания")
            onToggled: {
                annoyingAppWorkaroundMessage.visible = !unhideOnAttention.checked;
            }
        }

        Item {
            Kirigami.FormData.isSection: true
        }


        QQC2.ButtonGroup {
            id: reverseModeRadioButtonGroup
        }

        QQC2.RadioButton {
            Kirigami.FormData.label: (Dock.Language.english ? "New tasks appear:" : "Новые задачи:")
            checked: !reverseMode.checked
            text: {
                if (Plasmoid.formFactor === PlasmaCore.Types.Vertical) {
                    return (Dock.Language.english ? "On the bottom" : "Снизу")
                }
                // horizontal
                if (Application.layoutDirection === Qt.LeftToRight) {
                    return (Dock.Language.english ? "To the right" : "Справа");
                } else {
                    return (Dock.Language.english ? "To the left" : "Слева")
                }
            }
            QQC2.ButtonGroup.group: reverseModeRadioButtonGroup
        }

        QQC2.RadioButton {
            id: reverseMode
            checked: Plasmoid.configuration?.reverseMode === true
            text: {
                if (Plasmoid.formFactor === PlasmaCore.Types.Vertical) {
                    return (Dock.Language.english ? "On the top" : "Сверху")
                }
                // horizontal
                if (Application.layoutDirection === Qt.LeftToRight) {
                    return (Dock.Language.english ? "To the left" : "Слева");
                } else {
                    return (Dock.Language.english ? "To the right" : "Справа");
                }
            }
            QQC2.ButtonGroup.group: reverseModeRadioButtonGroup
        }
    }
}
