// SPDX-License-Identifier: GPL-2.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import org.ndrco.layandock as Dock
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.extras as PlasmaExtras

Item {
    id: divider
    signal addApplication()
    required property TaskList dock
    required property bool dragging
    readonly property bool menuOpen: menu.status === PlasmaExtras.Menu.Open
    x: dock.position(dock.trailing) - width
    width: dock.dividerGap
    height: dock.glassThickness
    anchors.bottom: parent.bottom
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: (Dock.Language.english ? "Layan Dock settings" : "Параметры Layan Dock")
    Accessible.onPressAction: menu.openRelative()
    Keys.onReturnPressed: menu.openRelative()
    Keys.onEnterPressed: menu.openRelative()
    Keys.onSpacePressed: menu.openRelative()

    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: divider.dock.inset + (divider.dock.baseSize - height) / 2
        width: 1
        height: divider.dock.baseSize * 0.74
        color: Kirigami.Theme.textColor
        opacity: hover.hovered ? 0.85 : 0.38
    }
    HoverHandler {
        id: hover
        blocking: false
        cursorShape: Qt.PointingHandCursor
    }
    TapHandler {
        enabled: !divider.dragging
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        gesturePolicy: TapHandler.ReleaseWithinBounds
        onTapped: menu.openRelative()
    }
    PlasmaExtras.Menu {
        id: menu
        visualParent: divider
        placement: PlasmaExtras.Menu.TopPosedLeftAlignedPopup
        PlasmaExtras.MenuItem {
            text: Dock.Language.english ? "Pin an application…" : "Закрепить приложение…"
            icon: "list-add"
            enabled: Plasmoid.immutability !== PlasmaCore.Types.SystemImmutable
            onClicked: divider.addApplication()
        }
        PlasmaExtras.MenuItem {
            text: (Dock.Language.english ? "Configure Layan Dock…" : "Настроить Layan Dock…")
            icon: "layan-glass-dock"
            onClicked: Plasmoid.internalAction("configure")?.trigger()
        }
        PlasmaExtras.MenuItem {
            text: (Dock.Language.english ? "Edit panel…" : "Изменить панель…")
            icon: "document-edit"
            visible: Plasmoid.containment?.pluginName === "org.kde.panel"
            onClicked: Plasmoid.containment.internalAction("configure")?.trigger()
        }
        PlasmaExtras.MenuItem { separator: true }
        PlasmaExtras.MenuItem {
            text: (Dock.Language.english ? "Zoom and bounce" : "Увеличение и подпрыгивание")
            checkable: true
            checked: !Plasmoid.configuration.reduceMotion
            onClicked: Plasmoid.configuration.reduceMotion = !Plasmoid.configuration.reduceMotion
        }
        PlasmaExtras.MenuItem {
            text: (Dock.Language.english ? "Icon reflections" : "Отражения значков")
            checkable: true
            checked: Plasmoid.configuration.showReflection
            onClicked: Plasmoid.configuration.showReflection = !Plasmoid.configuration.showReflection
        }
        PlasmaExtras.MenuItem {
            text: (Dock.Language.english ? "Trash" : "Корзина")
            checkable: true
            checked: Plasmoid.configuration.showTrash
            onClicked: Plasmoid.configuration.showTrash = !Plasmoid.configuration.showTrash
        }
    }
}
