/*
    SPDX-FileCopyrightText: 2012-2013 Eike Hein <hein@kde.org>
    SPDX-License-Identifier: GPL-2.0-or-later
*/
pragma ComponentBehavior: Bound
import QtQuick
import org.kde.plasma.plasmoid

Item {
    id: row
    required property int count
    required property bool vertical
    required property bool lowerDock
    required property bool withTrash
    required property int alignment
    property bool animating: false
    readonly property int rows: vertical ? count : 1
    readonly property int columns: vertical ? 1 : count

    // Only application delegates are children. Keep task indices independent of
    // the launcher and the trailing group (optional trash, then Peek at Desktop).
    readonly property int firstTask: lowerDock ? 1 : 0
    readonly property int trailing: firstTask + count
    readonly property int slotCount: trailing + (lowerDock ? (withTrash ? 2 : 1) : 0)
    readonly property real length: vertical ? height : width
    readonly property real thickness: vertical ? width : height
    readonly property real reflection: lowerDock && Plasmoid.configuration.showReflection
        ? Math.min(12, Math.max(0, thickness - 32)) : 0
    readonly property real inset: Math.min(8, thickness / 6) + reflection
    readonly property real naturalSize: Math.min(Plasmoid.configuration.iconSize,
        Math.max(1, thickness - inset - 8))
    readonly property real naturalSpacing: 4 * Math.max(0, Plasmoid.configuration.iconSpacing)
    readonly property real zoom: Plasmoid.configuration.reduceMotion ? 0
        : Math.max(0, Math.min(Plasmoid.configuration.magnification / 100,
            (thickness - inset - 1) / naturalSize - 1))
    readonly property real amplitude: Math.max(0.1, Plasmoid.configuration.amplitud)
    // The integral plus one peak bounds the sum of the discrete Gaussian.
    readonly property real zoomReserve: naturalSize * zoom * Math.min(slotCount,
        1 + Math.sqrt(2 * Math.PI) * amplitude * naturalSize / (naturalSize + naturalSpacing))
    readonly property real requestedLength: Math.ceil(16 + slotCount * naturalSize
        + Math.max(0, slotCount - 1) * naturalSpacing + (lowerDock ? 16 : 0) + zoomReserve)
    // Plasma may grant more or less space than the preferred layout hint.
    readonly property real fit: Math.max(0, Math.min(1, length / requestedLength))
    readonly property real baseSize: naturalSize * fit
    readonly property real spacing: naturalSpacing * fit
    readonly property real dividerGap: (16 + naturalSpacing) * fit
    readonly property real padding: 8 * fit
    readonly property real glassThickness: Math.min(thickness, baseSize + inset + 8)
    readonly property real restSpan: slotCount * baseSize + Math.max(0, slotCount - 1) * spacing
        + (lowerDock ? dividerGap - spacing : 0)
    readonly property real center: alignment === Qt.AlignLeft ? Math.min(length, requestedLength) / 2
        : alignment === Qt.AlignRight ? length - Math.min(length, requestedLength) / 2
        : length / 2

    property real smoothMouse: -1
    property bool insideDock: false
    Behavior on smoothMouse {
        enabled: row.insideDock
        NumberAnimation { duration: 55; easing.type: Easing.OutQuad }
    }
    property real progress: insideDock ? 1 : 0
    Behavior on progress { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

    // Rest centers are independent of zoom, so resizing a slot cannot feed back
    // into the mouse distance. Compute every offset once, including the glass.
    readonly property var layout: {
        const slots = []
        const sigma = baseSize * amplitude
        const start = center - restSpan / 2
        let span = 0
        for (let i = 0; i < slotCount; ++i) {
            if (i > 0) span += lowerDock && i === trailing ? dividerGap : spacing
            const rest = start + i * (baseSize + spacing) + baseSize / 2
                + (lowerDock && i >= trailing ? dividerGap - spacing : 0)
            const d = sigma > 0 && smoothMouse >= 0 ? (smoothMouse - rest) / sigma : Infinity
            const size = baseSize * (1 + (Math.abs(d) > 3 ? 0 : zoom * progress * Math.exp(-d * d / 2)))
            slots.push({offset: span, size: size, rest: rest})
            span += size
        }
        return {slots: slots, start: center - span / 2, span: span}
    }
    function slot(index: int): var {
        return layout.slots[index] ?? {offset: 0, size: baseSize, rest: 0}
    }
    function position(index: int): real {
        return layout.start + slot(index).offset
    }
}
