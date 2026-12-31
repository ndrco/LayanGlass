"""Instrument a disposable copy of the packaged applet, never the source."""
from pathlib import Path

ui = Path("stage/usr/share/plasma/plasmoids/org.ndrco.layandock/contents/ui")


def patch(name, edits):
    path = ui / (name + ".qml")
    contents = path.read_text()
    for before, after in edits.items():
        assert contents.count(before) == 1, (name, before)
        contents = contents.replace(before, after)
    path.write_text(contents)


patch("main", {
    # Exercise the Wayland resize handler with a real, offscreen panel view.
    "KWindowSystem.isPlatformWayland && tasks.onPanel": "tasks.onPanel",
    "id: tasks\n": """id: tasks
    property int testCount: 11
    readonly property var testConfig: Plasmoid.configuration
    readonly property int testId: Plasmoid.id
    function syncTest(other, stage) {
        const hub = tools.sync
        const ids = [testId, other.testId]
        const local = Plasmoid.configuration
        const remote = other.testConfig
        const first = "applications:org.kde.dolphin.desktop"
        const second = "applications:org.kde.konsole.desktop"
        const third = "applications:org.kde.kate.desktop"
        console.log("SYNC", stage, JSON.stringify(hub.docks), local.iconSize, remote.iconSize,
                    JSON.stringify(local.launchers), JSON.stringify(remote.launchers))
        if (stage === 5) {
            return hub.members.length === 2 && remote.iconSize === local.iconSize
                && remote.launchers.join() === local.launchers.join()
        }
        if (stage === 4) {
            if (remote.launchers.join() !== [third, first].join() || remote.iconSize !== 56) return false
            return hub.configure([], [], 0)
        }
        if (stage === 0) {
            local.launchers = [first, second]
            remote.launchers = [third]
            local.iconSize = 48
            remote.iconSize = 54
            remote.showOnlyCurrentScreen = true
            remote.reduceMotion = true
            if (!hub.configure(ids, ["pins","order","appearance"], testId)) return false
            if (remote.iconSize !== 48 || !remote.reduceMotion || !remote.showOnlyCurrentScreen
                || remote.launchers.join() !== [first, second].join()) return false
            remote.launchers = [second, first, third]
            local.iconSize = 52
        } else if (stage === 1) {
            if (local.launchers.join() !== [second, first, third].join() || remote.iconSize !== 52) return false
            if (!hub.configure(ids, ["pins","behavior"], other.testId) || !local.reduceMotion
                || local.showOnlyCurrentScreen) return false
            local.launchers = [first, second]
            remote.iconSize = 44
        } else if (stage === 2) {
            if (remote.launchers.join() !== [second, first].join() || local.iconSize !== 52) return false
            if (!hub.configure([], [], 0)) return false
            remote.launchers = [third]
        } else {
            if (local.launchers.join() !== [first, second].join()) return false
            local.launchers = [third, first]
            local.iconSize = 56
            if (!hub.configure(ids, ["pins","order","appearance"], testId)) return false
        }
        return true
    }
    function setup(spacing, reflection, trash, rdp, count) {
        Plasmoid.configuration.iconSpacing = spacing
        Plasmoid.configuration.showReflection = reflection
        Plasmoid.configuration.showTrash = trash
        Plasmoid.configuration.reduceMotion = rdp
        testCount = count
    }
""",
    "taskRepeater.model = tasksModel;": "",
    "model: tasksModel\n": "model: tasks.testCount\n",
    "id: taskItem\n": """id: taskItem
        model: ({IsActive: index===4, IsLauncher:index<2, IsWindow:index>2,
            IsStartup:index===2, IsGroupParent:false, IsDemandingAttention:false,
            IsMinimized:false, AppId:"demo.desktop", display:"Test", AppName:"Demo",
            AppPid:0, ChildCount:0, decoration:["preferences-system", "folder",
                "utilities-terminal", "internet-web-browser", "mail-client",
                "applications-graphics", "telegram", "accessories-calculator",
                "system-software-install", "multimedia-video-player", "text-editor"][index],
            LauncherUrlWithoutIcon:"applications:systemsettings.desktop",
            LauncherUrl:"applications:systemsettings.desktop", HasLauncher:true,
            IsClosable:true, WinIdList:[], GenericName:"Demo", IsOnAllVirtualDesktops:true,
            VirtualDesktops:[], Activities:[]})
""",
    **{f"id: {key}\n": f'id: {key}\n            objectName: "test_{key}"\n'
       for key in ("backgroundItem", "launcher", "desktop", "bin", "divider")},
})
patch("DockIcon", {
    "        Artwork {}\n    }\n    Loader {": '        Artwork { objectName: "test_image" }\n    }\n    Loader {',
    "PC3.BusyIndicator {": 'PC3.BusyIndicator { objectName: "test_ring";',
    "active: height > 0": 'objectName: active ? "test_mirror" : ""\n        active: height > 0',
})
patch("Task", {
    "id: frame\n": '''id: frame
        objectName: isHovered ? "test_highlight" : basePrefix === "focus" ? "test_focus" : ""
        readonly property bool testDragging: dragHandler.active
''',
})
