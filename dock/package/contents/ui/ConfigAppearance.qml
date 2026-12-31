/*
    SPDX-FileCopyrightText: 2013 Eike Hein <hein@kde.org>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

pragma ComponentBehavior: Bound

import QtQuick
import org.ndrco.layandock as Dock
import QtQuick.Controls as QQC2

import org.kde.kcmutils as KCMUtils
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasmoid
import QtQuick.Layouts

KCMUtils.SimpleKCM {
    id: root

    // Probes whether PulseAudio.qml (which imports org.kde.plasma.private.volume)
    // can load; controls whether the audio-stream config options are enabled.
    Component {
        id: pulseAudioProbe
        PulseAudio {}
    }
    readonly property bool plasmaPaAvailable: pulseAudioProbe.status === Component.Ready
    readonly property bool iconOnly: Plasmoid.pluginName === "org.ndrco.layandock"

    property alias cfg_showToolTips: showToolTips.checked
    property alias cfg_highlightWindows: highlightWindows.checked
    property bool cfg_indicateAudioStreams
    property bool cfg_interactiveMute
    property bool cfg_tooltipControls
    property alias cfg_fill: fill.checked
    property int cfg_iconSpacing: 1
    property alias cfg_iconSize: iconSizeSlider.value
    property alias cfg_magnification: magnificationSlider.value
    property alias cfg_amplitud: amplitudSlider.value
    property alias cfg_taskHoverEffect: taskHoverEffect.checked
    property alias cfg_showReflection: showReflection.checked


    Kirigami.FormLayout {

        // --- Selector de Tamaño de Iconos ---
        RowLayout {
            Kirigami.FormData.label: (Dock.Language.english ? "Icon Size:" : "Размер значков:")
            spacing: Kirigami.Units.smallSpacing

            QQC2.Slider {
                id: iconSizeSlider
                Layout.fillWidth: true

                from: 32
                to: 64
                stepSize: 2
                snapMode: QQC2.Slider.SnapOnRelease

                // El valor inicial vendrá de la configuración de Plasma
                value: Plasmoid.configuration?.iconSize || 44
            }

            QQC2.Label {
                text: Math.floor(iconSizeSlider.value) + (Dock.Language.english ? "px" : " пкс")
                font.family: "Monospace"
                color: Kirigami.Theme.disabledTextColor
                Layout.preferredWidth: Kirigami.Units.gridUnit * 2
            }
        }
        // --- Selector de Tamaño de Zoom ---
        RowLayout {
            Kirigami.FormData.label: (Dock.Language.english ? "Zoom Percentage:" : "Увеличение:")
            spacing: Kirigami.Units.smallSpacing

            QQC2.Slider {
                id: magnificationSlider
                Layout.fillWidth: true
                from: 0
                to: 100
                stepSize: 5
                snapMode: QQC2.Slider.SnapOnRelease
                // El valor inicial viene de la configuración (ej: 90% -> 0.9)
                value: Plasmoid.configuration?.magnification ?? 50
            }
            QQC2.Label {
                text: Math.floor(magnificationSlider.value) + "%"
                font.family: "Monospace"
                color: Kirigami.Theme.disabledTextColor
                Layout.preferredWidth: Kirigami.Units.gridUnit * 2
            }
        }

        // --- Selector de Amplitud ---
        RowLayout {
            Kirigami.FormData.label: (Dock.Language.english ? "Amplitude:" : "Амплитуда:")
            spacing: Kirigami.Units.smallSpacing

            QQC2.Slider {
                id: amplitudSlider
                Layout.fillWidth: true

                from: 1.1
                to: 2.5
                stepSize: 0.1
                snapMode: QQC2.Slider.SnapOnRelease

                // El valor inicial vendrá de la configuración de Plasma
                value: Plasmoid.configuration?.amplitud || 1.8
            }

            QQC2.Label {
                text: amplitudSlider.value.toFixed(1)
                font.family: "Monospace"
                color: Kirigami.Theme.disabledTextColor
                Layout.preferredWidth: Kirigami.Units.gridUnit * 0.2
            }
        }

        QQC2.CheckBox {
            id: showReflection
            Kirigami.FormData.label: (Dock.Language.english ? "Reflection:" : "Отражение:")
            text: (Dock.Language.english ? "Show icon reflection below dock" : "Показывать отражения значков под доком")
        }

        QQC2.CheckBox {
            id: taskHoverEffect
            text: (Dock.Language.english ? "Highlight the icon background on hover" : "Подсвечивать фон значка при наведении")
        }

        QQC2.CheckBox {
            id: showToolTips
            Kirigami.FormData.label: (Dock.Language.english ? "General:" : "Общие:")
            text: (Dock.Language.english ? "Show small window previews when hovering over tasks" : "Показывать миниатюры окон при наведении на задачи")
        }

        QQC2.CheckBox {
            id: highlightWindows
            text: showToolTips.checked ? (Dock.Language.english ? "Hide other windows when hovering over previews" : "Скрывать другие окна при наведении на миниатюры") : (Dock.Language.english ? "Hide other windows when hovering over tooltips" : "Скрывать другие окна при наведении на подсказки")
        }

        QQC2.CheckBox {
            id: indicateAudioStreams
            text: (Dock.Language.english ? "Show an indicator when a task is playing audio" : "Показывать индикатор воспроизведения звука")
            checked: root.cfg_indicateAudioStreams && root.plasmaPaAvailable
            onToggled: root.cfg_indicateAudioStreams = checked
            enabled: root.plasmaPaAvailable
        }

        QQC2.CheckBox {
            id: interactiveMute
            leftPadding: mirrored ? 0 : (indicateAudioStreams.indicator.width + indicateAudioStreams.spacing)
            rightPadding: mirrored ? (indicateAudioStreams.indicator.width + indicateAudioStreams.spacing) : 0
            text: (Dock.Language.english ? "Mute task when clicking indicator" : "Выключать звук щелчком по индикатору")
            checked: root.cfg_interactiveMute && root.plasmaPaAvailable
            onToggled: root.cfg_interactiveMute = checked
            enabled: indicateAudioStreams.checked && root.plasmaPaAvailable
        }

        QQC2.CheckBox {
            id: tooltipControls
            text: (Dock.Language.english ? "Show media and volume controls in tooltip" : "Показывать управление воспроизведением и громкостью в подсказке")
            checked: root.cfg_tooltipControls && root.plasmaPaAvailable
            onToggled: root.cfg_tooltipControls = checked
            enabled: root.plasmaPaAvailable
        }

        QQC2.CheckBox {
            id: fill
            text: (Dock.Language.english ? "Fill free space on panel" : "Занимать свободное место на панели")
        }

        QQC2.ComboBox {
            visible: root.iconOnly
            Kirigami.FormData.label: (Dock.Language.english ? "Spacing between icons:" : "Интервал между значками:")

            textRole: Dock.Language.english ? "en" : "ru"
            model: [
                {
                    en: "Small", ru: "Маленький",
                    "spacing": 0
                },
                {
                    en: "Normal", ru: "Обычный",
                    "spacing": 1
                },
                {
                    en: "Large", ru: "Большой",
                    "spacing": 3
                },
            ]


            currentIndex: {
                switch (root.cfg_iconSpacing) {
                case 0: return 0; // Small
                case 1: return 1; // Normal
                case 3: return 2; // Large
                }
                return 1; // Normal
            }
            onActivated: index => {
                root.cfg_iconSpacing = model[index].spacing;
            }
        }

    }
}
