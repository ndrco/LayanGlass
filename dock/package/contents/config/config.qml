/*
    SPDX-FileCopyrightText: 2013 Eike Hein <hein@kde.org>

    SPDX-License-Identifier: GPL-2.0-or-later
*/

import QtQuick
import org.ndrco.layandock as Dock

import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: "Layan Glass"
        icon: "layan-glass-configurator"
        source: "ConfigLayan.qml"
    }
    ConfigCategory {
         name: (Dock.Language.english ? "Appearance" : "Внешний вид")
         icon: "preferences-desktop-color"
         source: "ConfigAppearance.qml"
    }
    ConfigCategory {
         name: (Dock.Language.english ? "Behavior" : "Поведение")
         icon: "preferences-desktop"
         source: "ConfigBehavior.qml"
    }
    ConfigCategory {
        name: Dock.Language.english ? "Synchronization" : "Синхронизация"
        icon: "view-refresh"
        source: "ConfigSync.qml"
    }
}
