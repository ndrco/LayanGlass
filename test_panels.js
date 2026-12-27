const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");
const plugin = "org.ndrco.layanglass.top";
const all = [];
function panel(location, screen) {
    const widgets = [];
    const panel = {
        location, screen, widgets: () => widgets.slice(),
        addWidget(type) {
            const config = {};
            const widget = {
                type,
                readConfig: (key, fallback) => config[key] ?? fallback,
                writeConfig: (key, value) => { config[key] = value; },
                remove: () => widgets.splice(widgets.indexOf(widget), 1)
            };
            widgets.push(widget);
            return widget;
        }
    };
    all.push(panel);
    return panel;
}
function run(file) {
    vm.runInNewContext(fs.readFileSync("packaging/" + file + ".js", "utf8"), {
        panels: () => all
    });
}
run("layan-glass-top");
const top = panel("top", 0);
const clock = top.addWidget("clock");
const second = panel("top", 1);
const manual = panel("top", 2);
const existing = manual.addWidget(plugin);
const other = ["bottom", "left", "right"].map(edge => panel(edge, 0));
run("layan-glass-top");
run("layan-glass-top");
assert.deepEqual(top.widgets().map(w => w.type), ["clock", plugin]);
assert.deepEqual(second.widgets().map(w => w.type), [plugin]);
assert.deepEqual(manual.widgets(), [existing]);
other.forEach(p => assert.deepEqual(p.widgets(), []));
run("remove-top");
assert.deepEqual(top.widgets(), [clock]);
assert.deepEqual(second.widgets(), []);
assert.deepEqual(manual.widgets(), [existing]);
console.log("Top panels, repeated install, manual widgets and removal OK");
