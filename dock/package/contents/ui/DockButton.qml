// SPDX-License-Identifier: GPL-2.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami

Item {
    id: button
    required property TaskList dock
    required property int slotIndex
    required property string title
    property bool showToolTip: true
    property alias source: icon.source
    signal clicked()
    signal entered()

    x: dock.position(slotIndex)
    width: dock.slot(slotIndex).size
    height: width + dock.inset
    anchors.bottom: parent.bottom
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: title
    Accessible.onPressAction: clicked()
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    Keys.onSpacePressed: clicked()

    DockIcon {
        id: icon
        width: button.width
        reflection: button.dock.reflection
    }
    TapHandler { onTapped: button.clicked() }
    HoverHandler {
        id: hit
        blocking: false
        onHoveredChanged: if (hovered) button.entered()
    }
    QQC2.ToolTip.visible: showToolTip && hit.hovered
    QQC2.ToolTip.delay: Kirigami.Units.toolTipDelay
    QQC2.ToolTip.text: title
}
