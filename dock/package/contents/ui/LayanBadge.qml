// SPDX-License-Identifier: GPL-2.0-or-later
import QtQuick
import QtQuick.Controls as QQC2
import org.kde.kirigami as Kirigami
QQC2.Label {
    padding: 2
    leftPadding: padding + 2
    rightPadding: padding + 2
    horizontalAlignment: Text.AlignHCenter
    verticalAlignment: Text.AlignVCenter
    color: "white"
    font: Kirigami.Theme.smallFont
    background: Rectangle {
        implicitWidth: parent.contentHeight + 2 * parent.padding
        radius: height / 2
        color: "#5657f5"
    }
}
