/*
    SPDX-FileCopyrightText: 2012-2016 Eike Hein <hein@kde.org>

    SPDX-License-Identifier: GPL-2.0-or-later
*/
pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts

import org.kde.plasma.plasmoid
import org.kde.kwindowsystem
import org.kde.plasma.core as PlasmaCore
import org.kde.ksvg as KSvg
import org.kde.plasma.private.mpris as Mpris
import org.kde.kirigami as Kirigami

import org.kde.plasma.workspace.trianglemousefilter

import org.kde.taskmanager as TaskManager
import org.ndrco.layandock as TaskManagerApplet
import org.kde.plasma.workspace.dbus as DBus

import "code/LayoutMetrics.js" as LayoutMetrics
import "code/TaskTools.js" as TaskTools

PlasmoidItem {
    id: tasks

    // For making a bottom to top layout since qml flow can't do that.
    // We just hang the task manager upside down to achieve that.
    // This mirrors the tasks and group dialog as well, so we un-rotate them
    // to fix that (see Task.qml and GroupDialog.qml).
    rotation: Plasmoid.configuration.reverseMode && Plasmoid.formFactor === PlasmaCore.Types.Vertical ? 180 : 0

    // Horizontal Floating and BottomEdge both use the lower glass surface.
    readonly property bool lowerDock: !vertical && !isTopPanel
    readonly property bool onPanel: Plasmoid.containment?.pluginName === "org.kde.panel"
    readonly property bool withTrash: Plasmoid.configuration.showTrash && lowerDock
    readonly property bool shouldShrinkToZero: tasksModel.count === 0 && !lowerDock
    readonly property bool vertical: Plasmoid.formFactor === PlasmaCore.Types.Vertical
    readonly property bool iconsOnly: Plasmoid.pluginName === "org.ndrco.layandock"

    property Task toolTipOpenedByClick
    property Task toolTipAreaItem

    readonly property Component contextMenuComponent: Qt.createComponent("ContextMenu.qml")
    readonly property Component pulseAudioComponent: Qt.createComponent("PulseAudio.qml")

    property alias taskList: taskList
    property alias taskRepeater: taskRepeater
    property alias dockTools: tools

    readonly property bool isTopPanel: Plasmoid.location === PlasmaCore.Types.TopEdge
    readonly property bool isLeftPanel: Plasmoid.location === PlasmaCore.Types.LeftEdge

    preferredRepresentation: fullRepresentation

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    Binding {
        target: Plasmoid.containment
        property: "backgroundHints"
        when: tasks.onPanel
        value: PlasmaCore.Types.NoBackground
        restoreMode: Binding.RestoreBindingOrValue
    }

    readonly property bool isZoomActive: taskList.progress > 0 && taskList.zoom > 0
    onIsZoomActiveChanged: {
        if (!isZoomActive) {
            // Restore the minimize targets after the magnified row settles.
            Qt.callLater(tasks.republishAllIconGeometries)
            zoomGeometrySettleTimer.restart()
        }
    }

    Plasmoid.onUserConfiguringChanged: {
        if (Plasmoid.userConfiguring && groupDialog !== null) {
            groupDialog.visible = false;
        }
    }

    Layout.fillWidth: vertical ? true : Plasmoid.configuration.fill
    Layout.fillHeight: !vertical ? true : Plasmoid.configuration.fill
    Layout.minimumWidth: {
        if (shouldShrinkToZero) {
            return Kirigami.Units.gridUnit; // For edit mode
        }
        return vertical ? 0 : LayoutMetrics.preferredMinWidth();
    }
    Layout.minimumHeight: {
        if (shouldShrinkToZero) {
            return Kirigami.Units.gridUnit; // For edit mode
        }
        return !vertical ? 0 : LayoutMetrics.preferredMinHeight();
    }

    Layout.preferredWidth: {
        if (shouldShrinkToZero) {
            return 0.01;
        }
        if (vertical) {
            return Kirigami.Units.gridUnit * 10;
        }
        return taskList.requestedLength
    }
    Layout.preferredHeight: {
        if (shouldShrinkToZero) {
            return 0.01;
        }
        if (vertical) {
            return taskList.requestedLength
        }
        return 88;
    }

    property Item dragSource

    signal requestLayout

    onDragSourceChanged: {
        if (dragSource === null) {
            tasksModel.syncLaunchers();
        }
    }

    function windowsHovered(winIds: var, hovered: bool): DBus.DBusPendingReply {
        if (!Plasmoid.configuration.highlightWindows) {
            return;
        }
        return DBus.SessionBus.asyncCall({service: "org.kde.KWin.HighlightWindow", path: "/org/kde/KWin/HighlightWindow", iface: "org.kde.KWin.HighlightWindow", member: "highlightWindows", arguments: [hovered ? winIds : []], signature: "(as)"});
    }

    function cancelHighlightWindows(): DBus.DBusPendingReply {
        return DBus.SessionBus.asyncCall({service: "org.kde.KWin.HighlightWindow", path: "/org/kde/KWin/HighlightWindow", iface: "org.kde.KWin.HighlightWindow", member: "highlightWindows", arguments: [[]], signature: "(as)"});
    }

    function activateWindowView(winIds: var): DBus.DBusPendingReply {
        if (!effectWatcher.registered) {
            return;
        }
        cancelHighlightWindows();
        return DBus.SessionBus.asyncCall({service: "org.kde.KWin.Effect.WindowView1", path: "/org/kde/KWin/Effect/WindowView1", iface: "org.kde.KWin.Effect.WindowView1", member: "activate", arguments: [winIds.map(s => String(s))], signature: "(as)"});
    }

    function publishIconGeometry(task: Task, modelIndex: var): void {
        if (!task || !task.model || task.model.IsLauncher || task.model.IsStartup) {
            return;
        }
        const idx = (modelIndex !== undefined && modelIndex !== null) ? modelIndex : task.modelIndex();
        // On horizontal docks publish the icon box (it follows the zoom) rather
        // than the full slot, whose top edge sits in the dock padding above the icon.
        const geometryItem = (!tasks.vertical && task.iconFrame) ? task.iconFrame : task;
        tasksModel.requestPublishDelegateGeometry(idx, backend.globalRect(geometryItem), geometryItem);
    }

    function publishIconGeometries(taskItems: /*list<Item>*/var): void {
        if (TaskTools.taskManagerInstanceCount >= 2) {
            return;
        }
        for (let i = 0; i < taskItems.length - 1; ++i) {
            const task = taskItems[i];
            if (task) {
                publishIconGeometry(task, tasksModel.makeModelIndex(task.index));
            }
        }
    }

    function republishAllIconGeometries(): void {
        for (let i = 0; i < taskRepeater.count; ++i) {
            const task = taskRepeater.itemAt(i) as Task;
            if (task) {
                publishIconGeometry(task, tasksModel.makeModelIndex(i));
            }
        }
    }

    readonly property TaskManager.TasksModel tasksModel: TaskManager.TasksModel {
        id: tasksModel

        readonly property int logicalLauncherCount: {
            if (Plasmoid.configuration.separateLaunchers) {
                return launcherCount;
            }

            let startupsWithLaunchers = 0;

            for (let i = 0; i < taskRepeater.count; ++i) {
                const item = taskRepeater.itemAt(i) as Task;

                // During destruction required properties such as item.model can go null for a while,
                // so in paths that can trigger on those moments, they need to be guarded
                if (item?.model?.IsStartup && item.model.HasLauncher) {
                    ++startupsWithLaunchers;
                }
            }

            return launcherCount + startupsWithLaunchers;
        }

        screenGeometry: Plasmoid.containment.screenGeometry
        activity: activityInfo.currentActivity

        virtualDesktop: virtualDesktopInfo.currentDesktop
        filterByVirtualDesktop: Plasmoid.configuration.showOnlyCurrentDesktop
        filterByScreen: Plasmoid.configuration.showOnlyCurrentScreen
        filterByActivity: Plasmoid.configuration.showOnlyCurrentActivity
        filterNotMinimized: Plasmoid.configuration.showOnlyMinimized

        hideActivatedLaunchers: tasks.iconsOnly || Plasmoid.configuration.hideLauncherOnStart
        sortMode: sortModeEnumValue(Plasmoid.configuration.sortingStrategy)
        launchInPlace: tasks.iconsOnly && Plasmoid.configuration.sortingStrategy === 1
        separateLaunchers: {
            if (!tasks.iconsOnly && !Plasmoid.configuration.separateLaunchers
                && Plasmoid.configuration.sortingStrategy === 1) {
                return false;
            }

            return true;
        }

        groupMode: groupModeEnumValue(Plasmoid.configuration.groupingStrategy)
        groupInline: !Plasmoid.configuration.groupPopups && !tasks.iconsOnly
        groupingWindowTasksThreshold: (Plasmoid.configuration.onlyGroupWhenFull && !tasks.iconsOnly
            ? LayoutMetrics.optimumCapacity(tasks.width, tasks.height) + 1 : -1)

        onLauncherListChanged: {
            Plasmoid.configuration.launchers = launcherList;
        }

        onGroupingAppIdBlacklistChanged: {
            Plasmoid.configuration.groupingAppIdBlacklist = groupingAppIdBlacklist;
        }

        onGroupingLauncherUrlBlacklistChanged: {
            Plasmoid.configuration.groupingLauncherUrlBlacklist = groupingLauncherUrlBlacklist;
        }

        function sortModeEnumValue(index: int): /*TaskManager.TasksModel.SortMode*/ int {
            switch (index) {
            case 0:
                return TaskManager.TasksModel.SortDisabled;
            case 1:
                return TaskManager.TasksModel.SortManual;
            case 2:
                return TaskManager.TasksModel.SortAlpha;
            case 3:
                return TaskManager.TasksModel.SortVirtualDesktop;
            case 4:
                return TaskManager.TasksModel.SortActivity;
            // 5 is SortLastActivated, skipped
            case 6:
                return TaskManager.TasksModel.SortWindowPositionHorizontal;
            default:
                return TaskManager.TasksModel.SortDisabled;
            }
        }

        function groupModeEnumValue(index: int): /*TaskManager.TasksModel.GroupMode*/ int {
            switch (index) {
            case 0:
                return TaskManager.TasksModel.GroupDisabled;
            case 1:
                return TaskManager.TasksModel.GroupApplications;
            }
        }

        Component.onCompleted: {
            launcherList = Plasmoid.configuration.launchers;
            groupingAppIdBlacklist = Plasmoid.configuration.groupingAppIdBlacklist;
            groupingLauncherUrlBlacklist = Plasmoid.configuration.groupingLauncherUrlBlacklist;

            // Only hook up view only after the above churn is done.
            taskRepeater.model = tasksModel;
        }
    }

    readonly property TaskManagerApplet.Backend backend: TaskManagerApplet.Backend {
        id: backend

        screen: Plasmoid.containment?.screen ?? -1
        hasActiveTask: tasksModel.count > 0 && tasksModel.activeTask.valid
        showsOnlyCurrentScreen: Plasmoid.configuration.showOnlyCurrentScreen

        onAddLauncher: url => {
            tasks.addLauncher(url);
        }

        onActivateTaskAtIndexRequested: index => {
            tasks.activateTaskAtIndex(index);
        }

        onActivatePreviousTaskRequested: () => {
            tasks.activatePreviousTask();
        }

        onActivateNextTaskRequested: () => {
            tasks.activateNextTask();
        }

        onMoveActiveTaskBackwardRequested: () => {
            tasks.moveActiveTaskBackward();
        }

        onMoveActiveTaskForwardRequested: () => {
            tasks.moveActiveTaskForward();
        }
    }

    DBus.DBusServiceWatcher {
        id: effectWatcher
        busType: DBus.BusType.Session
        watchedService: "org.kde.KWin.Effect.WindowView1"
    }

    Timer {
        id: zoomGeometrySettleTimer
        interval: 250
        repeat: false
        onTriggered: tasks.republishAllIconGeometries()
    }

    readonly property Component taskInitComponent: Component {
        Timer {
            interval: 200
            running: true

            onTriggered: {
                const task = parent as Task;
                if (task) {
                    tasks.publishIconGeometry(task);
                }
                destroy();
            }
        }
    }

    Connections {
        target: Plasmoid

        function onLocationChanged(): void {
            if (TaskTools.taskManagerInstanceCount >= 2) {
                return;
            }
            // This is on a timer because the panel may not have
            // settled into position yet when the location prop-
            // erty updates.
            iconGeometryTimer.start();
        }
    }

    Connections {
        target: Plasmoid.containment

        function onScreenGeometryChanged(): void {
            iconGeometryTimer.start();
        }
    }

    Mpris.Mpris2Model {
        id: mpris2Source
    }

    Item {
        anchors.fill: parent

        TaskManager.VirtualDesktopInfo {
            id: virtualDesktopInfo
        }

        TaskManager.ActivityInfo {
            id: activityInfo
            readonly property string nullUuid: "00000000-0000-0000-0000-000000000000"
        }

        Loader {
            id: pulseAudio
            sourceComponent: tasks.pulseAudioComponent
            active: tasks.pulseAudioComponent.status === Component.Ready
        }

        Timer {
            id: iconGeometryTimer

            interval: 500
            repeat: false

            onTriggered: {
                tasks.publishIconGeometries(taskList.children);
            }
        }

        Binding {
            target: Plasmoid
            property: "status"
            value: {
                if (tools.launcherOpen) return PlasmaCore.Types.RequiresAttentionStatus
                if (divider.menuOpen) return PlasmaCore.Types.NeedsAttentionStatus
                if (tasksModel.anyTaskDemandsAttention && Plasmoid.configuration.unhideOnAttention) {
                    return PlasmaCore.Types.NeedsAttentionStatus;
                }
                return PlasmaCore.Types.PassiveStatus;
            }
            restoreMode: Binding.RestoreBinding
        }

        Connections {
            target: Plasmoid.configuration

            function onLaunchersChanged(): void {
                tasksModel.launcherList = Plasmoid.configuration.launchers
            }
            function onGroupingAppIdBlacklistChanged(): void {
                tasksModel.groupingAppIdBlacklist = Plasmoid.configuration.groupingAppIdBlacklist;
            }
            function onGroupingLauncherUrlBlacklistChanged(): void {
                tasksModel.groupingLauncherUrlBlacklist = Plasmoid.configuration.groupingLauncherUrlBlacklist;
            }
        }

        // Save drag data
        Item {
            id: dragHelper

            Drag.dragType: Drag.Automatic
            Drag.supportedActions: Qt.CopyAction | Qt.MoveAction | Qt.LinkAction
            Drag.onDragFinished: dropAction => {
                tasks.dragSource = null;
            }
        }

        KSvg.FrameSvgItem {
            id: taskFrame

            visible: false

            imagePath: "widgets/tasks"
            prefix: TaskTools.taskPrefix("normal", Plasmoid.location)
        }

        MouseHandler {
            id: mouseHandler

            anchors.fill: parent

            target: taskList
            anchors.rightMargin: tasks.lowerDock ? Math.max(0, parent.width - divider.x) : 0

            onUrlsDropped: urls => {
                // If all dropped URLs point to application desktop files, we'll add a launcher for each of them.
                const createLaunchers = urls.every(item => tasks.backend.isApplication(item));

                if (createLaunchers) {
                    urls.forEach(item => tasks.addLauncher(item));
                    return;
                }

                if (!hoveredItem) {
                    return;
                }

                // Otherwise we'll just start a new instance of the application with the URLs as argument,
                // as you probably don't expect some of your files to open in the app and others to spawn launchers.
                tasksModel.requestOpenUrls((hoveredItem as Task).modelIndex(), urls);
            }
        }

        ToolTipDelegate {
            id: openWindowToolTipDelegate
            visible: false
        }

        ToolTipDelegate {
            id: pinnedAppToolTipDelegate
            visible: false
        }

        // The SVG shadow has a fixed cutout, independent of the configured
        // radius. Use the actual frame corner for the compositor instead.
        KSvg.Svg {
            id: panelArtwork
            imagePath: backgroundItem.imagePath
            property real corner: 0
            function refresh() {
                corner = elementSize("topleft").width
                Qt.callLater(backgroundItem.updateBlur)
            }
            Component.onCompleted: refresh()
            onRepaintNeeded: refresh()
        }
        KSvg.FrameSvgItem {
            id: backgroundItem
            readonly property bool opaque: !!(Plasmoid.containment?.containmentDisplayHints
                & PlasmaCore.Types.ContainmentPrefersOpaqueBackground)
            imagePath: opaque ? "solid/widgets/panel-background" : "widgets/panel-background"
            readonly property real span: taskList.layout.span + 2 * taskList.padding
            readonly property real start: taskList.layout.start - taskList.padding
            width: tasks.vertical ? taskList.glassThickness : span
            height: tasks.vertical ? span : taskList.glassThickness
            x: tasks.vertical ? (tasks.isLeftPanel ? 0 : parent.width - width) : start
            y: tasks.vertical ? start : (tasks.isTopPanel ? 0 : parent.height - height)

            readonly property real blurRadius: Math.min(width / 2, height / 2,
                panelArtwork.corner || fixedMargins.left || 15)
            function updateBlur() {
                const win = Window.window
                // Never change blur for the whole desktop or an unrelated window.
                if (!tasks.onPanel || !win?.visible || width <= 0 || height <= 0) return
                const pos = mapToItem(null, 0, 0)
                backend.setBlurBehind(win, !opaque, Math.round(pos.x), Math.round(pos.y),
                    Math.round(width), Math.round(height), Math.round(blurRadius))
            }
            onWidthChanged: Qt.callLater(updateBlur)
            onHeightChanged: Qt.callLater(updateBlur)
            onXChanged: Qt.callLater(updateBlur)
            onYChanged: Qt.callLater(updateBlur)
            onWindowChanged: Qt.callLater(updateBlur)
            onVisibleChanged: Qt.callLater(updateBlur)
            onOpaqueChanged: Qt.callLater(updateBlur)
            Connections {
                target: backgroundItem.Window.window
                function onVisibleChanged() { Qt.callLater(backgroundItem.updateBlur) }
            }
        }

        TaskManagerApplet.DockTools {
            id: tools
            readonly property int screenNumber: Plasmoid.containment?.screen ?? -1
            readonly property var host: tasks.Window.window
            function registerSync() {
                if (tasks.onPanel && host)
                    connectSync(Plasmoid.configuration, panelWindow(Plasmoid.containment), screenNumber)
            }
            onHostChanged: Qt.callLater(registerSync)
            onScreenNumberChanged: Qt.callLater(registerSync)
            Component.onCompleted: {
                attachDock(Plasmoid)
                Qt.callLater(registerSync)
                Qt.callLater(panelInput.sync)
            }
            onTrashChanged: bin.source = tools.trashIcon()
        }

        Connections {
            id: panelInput
            target: KWindowSystem.isPlatformWayland && tasks.onPanel && tasks.lowerDock ? tasks.Window.window : null
            function sync() {
                if (target) tools.syncPanelInput(target)
            }
            function onWidthChanged() { Qt.callLater(sync) }
            function onHeightChanged() { Qt.callLater(sync) }
            function onVisibleChanged() { Qt.callLater(sync) }
            function onScreenChanged() { Qt.callLater(sync) }
        }

        TriangleMouseFilter {
            id: tmf
            anchors.fill: parent
            filterTimeOut: 300
            active: false
            blockFirstEnter: false
            edge: tasks.vertical ? (tasks.isLeftPanel ? Qt.RightEdge : Qt.LeftEdge)
                : (tasks.isTopPanel ? Qt.BottomEdge : Qt.TopEdge)

            HoverHandler {
                id: dockHoverHandler
                blocking: false
                onPointChanged: taskList.smoothMouse = tasks.vertical ? point.position.y : point.position.x
                onHoveredChanged: {
                    if (hovered) {
                        exitTimer.stop()
                        taskList.insideDock = true
                    } else {
                        exitTimer.restart()
                    }
                }
            }
            Timer {
                id: exitTimer
                interval: 40
                onTriggered: if (!dockHoverHandler.hovered) taskList.insideDock = false
            }

            DockButton {
                id: launcher
                visible: tasks.lowerDock
                dock: taskList
                slotIndex: 0
                title: (TaskManagerApplet.Language.english ? "Application launcher" : "Меню запуска приложений")
                source: tools.launcherIcon(Plasmoid.containment)
                showToolTip: !tools.launcherOpen
                onClicked: if (!tools.openLauncher(launcher)) console.warn("Layan Dock: could not open Kickoff")
            }
            TaskList {
                id: taskList
                anchors.fill: parent
                count: taskRepeater.count
                onWidthChanged: iconGeometryTimer.restart()
                onHeightChanged: iconGeometryTimer.restart()
                onRequestedLengthChanged: iconGeometryTimer.restart()
                onAlignmentChanged: iconGeometryTimer.restart()
                vertical: tasks.vertical
                lowerDock: tasks.lowerDock
                withTrash: tasks.withTrash
                alignment: tasks.onPanel && tasks.Window.window?.alignment !== undefined
                    ? tasks.Window.window.alignment : Qt.AlignCenter

                Repeater {
                    id: taskRepeater
                    model: tasksModel

                    delegate: Task {
                        id: taskItem
                        tasksRoot: tasks
                        dockRef: taskList
                        // Reverse application order only. Keep both controls at their edges.
                        readonly property int slotIndex: taskList.firstTask
                            + (!tasks.vertical && Plasmoid.configuration.reverseMode
                                ? taskList.count - 1 - index : index)
                        readonly property real iconSize: taskList.slot(slotIndex).size
                        x: tasks.vertical ? 0 : taskList.position(slotIndex)
                        y: tasks.vertical ? taskList.position(slotIndex) : 0
                        width: tasks.vertical ? taskList.width : iconSize
                        height: tasks.vertical ? iconSize : taskList.height
                    }
                }
            }
            Loader {
                id: picker
                active: false
                sourceComponent: ApplicationPicker {
                    applications: tools.applications().filter(app => !tasks.hasLauncher(app.url))
                    onChosen: url => tasks.addLauncher(url)
                    onClosing: Qt.callLater(() => picker.active = false)
                }
            }
            DockDivider {
                id: divider
                onAddApplication: {
                    picker.active = true
                    if (picker.item) picker.item.requestActivate()
                }
                visible: tasks.lowerDock
                dock: taskList
                dragging: !!tasks.dragSource
            }
            DockButton {
                id: bin
                visible: tasks.withTrash
                dock: taskList
                slotIndex: taskList.trailing
                title: (TaskManagerApplet.Language.english ? "Open Trash" : "Открыть корзину")
                source: tools.trashIcon()
                onEntered: source = tools.trashIcon()
                onClicked: tools.openTrash()
            }
            DockButton {
                id: desktop
                visible: tasks.lowerDock
                dock: taskList
                slotIndex: taskList.slotCount - 1
                title: KWindowSystem.showingDesktop ? (TaskManagerApplet.Language.english ? "Restore windows" : "Вернуть окна") : (TaskManagerApplet.Language.english ? "Peek at desktop" : "Взглянуть на рабочий стол")
                source: "user-desktop-symbolic"
                onClicked: tools.toggleDesktop()
            }
        }
    }

    readonly property Component groupDialogComponent: Qt.createComponent("GroupDialog.qml")
    property GroupDialog groupDialog

    readonly property bool supportsLaunchers: true

    function hasLauncher(url: url): bool {
        return tasksModel.launcherPosition(url) !== -1;
    }

    function addLauncher(url: url): void {
        if (Plasmoid.immutability !== PlasmaCore.Types.SystemImmutable) {
            tasksModel.requestAddLauncher(url);
        }
    }

    function removeLauncher(url: url): void {
        if (Plasmoid.immutability !== PlasmaCore.Types.SystemImmutable) {
            tasksModel.requestRemoveLauncher(url);
        }
    }

    // This is called by plasmashell in response to a Meta+number shortcut.
    // TODO: Change type to int
    function activateTaskAtIndex(index: int): void {
        const task = taskRepeater.itemAt(index) as Task;
        if (task) {
            TaskTools.activateTask(task.modelIndex(), task.model, null, task, Plasmoid, this, effectWatcher.registered);
        }
    }

    function buildFlatTaskList() {
        const count = taskRepeater.count;
        if (count === 0) return [];

        let taskIndexList = [];
        for (let i = 0; i < count; ++i) {
            const item = taskRepeater.itemAt(i);
            if (!item || item.model.IsLauncher || item.model.IsStartup) continue;

            if (item.model.IsGroupParent) {
                for (let j = 0; j < tasksModel.rowCount(item.modelIndex()); ++j) {
                    taskIndexList.push(tasksModel.makeModelIndex(i, j));
                }
            } else if (item.model.IsWindow) {
                taskIndexList.push(item.modelIndex());
            }
        }
        return taskIndexList;
    }

    function findActivePosition(taskIndexList): int {
        for (let i = 0; i < taskIndexList.length; ++i) {
            if (tasksModel.data(taskIndexList[i], TaskManager.AbstractTasksModel.IsActive)) {
                return i;
            }
        }
        return -1;
    }

    function activatePreviousTask(): void {
        const taskIndexList = buildFlatTaskList();
        if (taskIndexList.length === 0) return;

        const activePos = findActivePosition(taskIndexList);
        if (activePos < 0) return;

        const prevPos = (activePos - 1 + taskIndexList.length) % taskIndexList.length;
        tasksModel.requestActivate(taskIndexList[prevPos]);
    }

    function activateNextTask(): void {
        const taskIndexList = buildFlatTaskList();
        if (taskIndexList.length === 0) return;

        const activePos = findActivePosition(taskIndexList);
        if (activePos < 0) return;

        const nextPos = (activePos + 1) % taskIndexList.length;
        tasksModel.requestActivate(taskIndexList[nextPos]);
    }

    // Shared helper for moveActiveTaskBackward/moveActiveTaskForward.

    function getActiveRow(): int {
        if (tasksModel.count === 0) return -1;

        // Switch to manual sorting via the config so the binding and the
        // settings UI stay in sync.
        Plasmoid.configuration.sortingStrategy = 1; // Manual

        // Find the active task's top-level row from the now-resorted model.
        const activeModelIndex = tasksModel.activeTask;
        if (!activeModelIndex.valid) return -1;

        // If the active task is a group child, find its parent's row.
        const parentIndex = activeModelIndex.parent;
        return parentIndex.valid ? parentIndex.row : activeModelIndex.row;
    }

    function moveActiveTaskBackward(): void {
        const activeRow = getActiveRow();
        if (activeRow <= 0) return; // Already leftmost

        tasksModel.move(activeRow, activeRow - 1);
    }

    function moveActiveTaskForward(): void {
        const activeRow = getActiveRow();
        if (activeRow < 0 || activeRow >= tasksModel.count - 1) return; // Already rightmost

        tasksModel.move(activeRow, activeRow + 1);
    }

    function createContextMenu(rootTask, modelIndex, args = {}) {
        const initialArgs = Object.assign(args, {
            visualParent: rootTask,
            modelIndex,
            mpris2Source,
            backend,
        });
        return contextMenuComponent.createObject(rootTask, initialArgs);
    }

    Component.onCompleted: {
        TaskTools.taskManagerInstanceCount += 1;
        requestLayout.connect(iconGeometryTimer.restart);
    }

    Component.onDestruction: {
        TaskTools.taskManagerInstanceCount -= 1;
    }
}
