panels().forEach(function (panel) {
    panel.widgets().forEach(function (widget) {
        if (widget.type === "org.ndrco.layanglass.top" &&
            widget.readConfig("LayanAutoAdded", "") === "yes") {
            widget.remove();
        }
    });
});
