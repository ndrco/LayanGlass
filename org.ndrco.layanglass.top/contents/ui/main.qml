import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.ksvg as KSvg

PlasmoidItem {
    id: root
    Layout.minimumWidth: 0
    Layout.preferredWidth: 0
    Layout.maximumWidth: 0
    preferredRepresentation: fullRepresentation
    fullRepresentation: Item {}

    readonly property var panel: Plasmoid.containment
    KSvg.Svg {
        id: artwork
        imagePath: "widgets/panel-background"
        property bool clearTop: false
        function refresh() {
            clearTop = hasElement("layan-clear-top")
        }
        Component.onCompleted: refresh()
        onRepaintNeeded: refresh()
    }

    // Plasma treats an empty blur mask as a request to blur the entire panel.
    Binding {
        target: root.panel
        property: "backgroundHints"
        when: artwork.clearTop && Plasmoid.location === PlasmaCore.Types.TopEdge
              && root.panel !== null
        value: PlasmaCore.Types.NoBackground
        restoreMode: Binding.RestoreBindingOrValue
    }
}
