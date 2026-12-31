// SPDX-License-Identifier: LGPL-2.0-or-later
(function () {
    var plugin = "org.ndrco.layandock";
    var fromStudio = typeof layanScreen !== "undefined";
    var english = typeof layanLanguage !== "undefined" && layanLanguage === "en";
    var desktops = desktopsForActivity(currentActivity());
    var existing = panels();
    function dockOn(container) {
        return container.widgets().find(function (widget) { return widget.type === plugin; });
    }
    function message(ru, en) { print(english ? en : ru); }
    function available(screen) {
        if (screen < 0 || screen >= screenCount) {
            message("Экран не найден.", "Screen not found.");
            return false;
        }
        var same = existing.filter(function (p) { return p.screen === screen; });
        if (same.some(dockOn)) {
            message("На экране " + screen + " уже есть панель Layan Dock.",
                    "Screen " + screen + " already has a Layan Dock panel.");
            return false;
        }
        if (same.some(function (p) { return p.location === "bottom"; })) {
            message("Нижний край экрана " + screen + " занят. Сначала перемести существующую панель.",
                    "The bottom edge of screen " + screen + " is occupied. Move the existing panel first.");
            return false;
        }
        return true;
    }

    var screen;
    if (fromStudio) {
        var old = desktops.find(dockOn);
        screen = layanScreen !== null ? layanScreen : (old ? old.screen : 0);
        if (!available(screen)) return;
    }
    // Plasma's Add Panel menu supplies the target through the new panel.
    // Snapshot existing panels above so we never count the new panel itself.
    var panel = new Panel();
    var ready = false;
    try {
        if (!fromStudio) {
            screen = panel.screen;
            if (!available(screen)) return;
        } else if (panel.screen !== screen) {
            panel.screen = screen;
            if (panel.screen !== screen) {
                message("Не удалось выбрать экран.", "Could not select the screen.");
                return;
            }
        }
        panel.location = "bottom";
        panel.alignment = "center";
        panel.lengthMode = "fit";
        panel.height = 88;
        panel.hiding = "windowsgobelow";
        panel.opacity = "translucent";
        panel.floating = false;
        var dock = panel.addWidget(plugin);
        if (!dock || dock.type !== plugin) {
            message("Не удалось загрузить виджет Layan Dock.", "Could not load Layan Dock.");
            return;
        }
        ready = true;
    } finally {
        if (!ready) panel.remove();
    }
    var desktop = desktops.find(function (d) { return d.screen === panel.screen; });
    var source = desktop && dockOn(desktop);
    if (source) {
        // Copy the active desktop's dock only. Never move or remove user widgets.
        source.currentConfigGroup = ["General"];
        if (source.readConfig("showReflection", false)) panel.height = 100;
        dock.currentConfigGroup = ["General"];
        var lists = ["launchers", "groupingAppIdBlacklist", "groupingLauncherUrlBlacklist"];
        source.configKeys.forEach(function (key) {
            var value = source.readConfig(key, lists.indexOf(key) >= 0 ? [] : "");
            dock.writeConfig(key, value);
        });
    }
    if (fromStudio) {
        message("Создана панель Layan Dock на экране " + screen + "."
                + (source ? " Настройки скопированы. Прежний виджет оставлен на рабочем столе." : ""),
                "Created Layan Dock on screen " + screen + "."
                + (source ? " Settings copied. The original widget is still on the desktop." : ""));
    }
})();
