// SPDX-License-Identifier: GPL-2.0-or-later
pragma ComponentBehavior: Bound
import QtQuick
import Qt5Compat.GraphicalEffects as Effects
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import org.kde.plasma.components as PC3

Item {
    id: root
    property var source
    property alias icon: image
    property bool starting: false
    property real reflection: 0
    property real bounce: 0
    height: width

    // Rasterize once at the maximum zoom. Kirigami's standard size rounding
    // would otherwise turn a 44 px image into 32 px and step through the wave.
    component Artwork: Kirigami.Icon {
        width: 2 * Plasmoid.configuration.iconSize
        height: width
        roundToIconSize: false
        smooth: true
        source: root.source
        transformOrigin: Item.TopLeft
        scale: root.width / width
    }
    Item {
        id: image
        anchors.fill: parent
        Artwork {}
    }
    Loader {
        anchors.fill: parent
        active: root.starting
        sourceComponent: PC3.BusyIndicator { running: true }
    }
    Loader {
        width: root.width
        height: root.reflection
        y: root.height + 1 + root.bounce
        active: height > 0
        clip: true
        opacity: 0.42
        sourceComponent: Item {
            layer.enabled: GraphicsInfo.api !== GraphicsInfo.Software
            layer.effect: Effects.OpacityMask {
                maskSource: Rectangle {
                    width: root.width
                    height: root.reflection
                    gradient: Gradient {
                        GradientStop { position: 0; color: "white" }
                        GradientStop { position: 1; color: "transparent" }
                    }
                }
            }
            Item {
                width: root.width
                height: width
                transform: Scale { origin.y: root.width / 2; yScale: -1 }
                Artwork {}
            }
        }
    }
}
