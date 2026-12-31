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

const dockScript = fs.readFileSync("dock/layout-templates/contents/layout.js", "utf8");
const dockId = "org.ndrco.layandock";
function createDock(target, oldSettings, occupied) {
    const created = [];
    const stored = {};
    const source = {
        type: dockId, configKeys: Object.keys(oldSettings),
        readConfig(key, fallback) { return oldSettings[key] ?? fallback; }
    };
    const env = {
        layanScreen: target, screenCount: 2, currentActivity: () => "work",
        desktopsForActivity: () => [{screen: 1, widgets: () => [source]}],
        panels: () => occupied.concat(created),
        Panel: function() {
            created.push(this);
            this.screen = 0;
            this.widgets = () => this.widget ? [this.widget] : [];
            this.addWidget = type => this.widget = {
                type, writeConfig: (key, value) => { stored[key] = value; }
            };
        },
        print() {}
    };
    vm.runInNewContext(dockScript, env);
    vm.runInNewContext(dockScript, env);
    return {created, stored};
}
const pins = {iconSpacing: 0, showReflection: true, launchers: ["a.desktop", "b.desktop"]};
const result = createDock(null, pins, []);
assert.equal(result.created.length, 1);
const [dock] = result.created;
assert.equal(dock.widget.type, dockId);
assert.equal(dock.screen, 1);
assert.equal(dock.location, "bottom");
assert.equal(dock.alignment, "center");
assert.equal(dock.lengthMode, "fit");
assert.equal(dock.hiding, "windowsgobelow");
assert.equal(dock.opacity, "translucent");
assert.equal(dock.height, 100);
assert.deepEqual(result.stored, pins);
assert.deepEqual(createDock(0, pins, []).stored, {});
assert.equal(createDock(1, pins, [panel("bottom", 1)]).created.length, 0);
assert.equal(createDock(2, pins, []).created.length, 0);
console.log("Dock panel, visibility, copied settings, existing panels and multiple screens OK");

// Plasma picks the initial screen in the Add Panel menu. No studio variables.
function menuDock(screen, occupied, fail) {
    const created = [];
    const env = {
        screenCount: 2, currentActivity: () => "work", desktopsForActivity: () => [],
        panels: () => occupied.concat(created),
        Panel: function() {
            created.push(this);
            this.screen = screen;
            this.remove = () => created.splice(created.indexOf(this), 1);
            this.widgets = () => this.widget ? [this.widget] : [];
            this.addWidget = type => {
                if (fail === "throw") throw Error("load failed");
                return this.widget = fail ? null : {type};
            };
        },
        print() {}
    };
    for (let i = 0; i < 2; ++i) {
        const run = () => vm.runInNewContext(dockScript, env);
        if (fail === "throw") assert.throws(run, /load failed/);
        else run();
    }
    return created.map(p => p.screen);
}
assert.deepEqual(menuDock(1, [panel("bottom", 0)]), [1]);
assert.deepEqual(menuDock(1, [panel("bottom", 1)]), []);
assert.deepEqual(menuDock(0, [], "null"), []);
assert.deepEqual(menuDock(0, [], "throw"), []);
console.log("Plasma menu screen, duplicate prevention and failed panel cleanup OK");
