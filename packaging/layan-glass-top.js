// Run in plasmashell on package configuration and as a per-user Plasma update.
(function () {
    var plugin = "org.ndrco.layanglass.top";
    panels().forEach(function (panel) {
        if (panel.location !== "top" || panel.widgets().some(function (w) {
            return w.type === plugin;
        })) {
            return;
        }
        var widget = panel.addWidget(plugin);
        if (widget && widget.type === plugin) {
            widget.writeConfig("LayanAutoAdded", "yes");
        }
    });
})();
