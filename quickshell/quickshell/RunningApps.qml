import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Windows-taskbar-style running-app row via ToplevelManager
// (wlr-foreign-toplevel-management - compositor-agnostic, works on labwc
// and niri alike). Multiple windows of the same app collapse into one
// icon with a small dot-per-window indicator, same as Windows grouping.
// Clicking activates the group's most-recently-cycled window; clicking
// again while already focused cycles to the next one. Real window
// thumbnails on hover aren't possible here - that needs Hyprland's
// hyprland-toplevel-export-v1, which labwc/niri don't implement - so
// there's no hover preview, just the click-cycle.
// Icon order is drag-to-reorder (drag past a neighbour to swap) and
// persisted to disk, same file-based mechanism as BarState.position.
Item {
    id: root

    readonly property int iconWidth: 28
    readonly property int spacing:   6

    height: 40
    width:  rowLayout.width

    property var order: []  // array of appId strings, display order

    // Rebuilds whenever the toplevel set changes - reading .count here
    // establishes the binding dependency (same trick as Launcher.qml's
    // allApps).
    property var groups: {
        const count = ToplevelManager.toplevels.count
        return root._computeGroups()
    }

    function _computeGroups() {
        const all = ToplevelManager.toplevels.values ?? []
        const byId = {}
        for (let i = 0; i < all.length; i++) {
            const w = all[i]
            if (!byId[w.appId]) byId[w.appId] = []
            byId[w.appId].push(w)
        }
        const ids = Object.keys(byId)
        const ordered = root.order.filter(id => byId[id])
        for (const id of ids)
            if (ordered.indexOf(id) === -1) ordered.push(id)

        // New/closed apps changed the ordering - persist it, but deferred
        // via Qt.callLater rather than writing root.order synchronously
        // inside the binding that reads it (would be a binding loop).
        let changed = ordered.length !== root.order.length
        if (!changed)
            for (let i = 0; i < ordered.length; i++)
                if (ordered[i] !== root.order[i]) { changed = true; break }
        if (changed)
            Qt.callLater(function() { root.saveOrder(ordered) })

        return ordered.map(id => ({ appId: id, windows: byId[id] }))
    }

    // Per-group last-activated index, for click-to-cycle. Plain JS object,
    // not reactive - only ever read/written imperatively in activateGroup.
    property var _cycleIndex: ({})

    function activateGroup(group) {
        const idx = (root._cycleIndex[group.appId] || 0) % group.windows.length
        group.windows[idx].activate()
        root._cycleIndex[group.appId] = idx + 1
    }

    function moveOrder(fromIndex, toIndex) {
        const arr = root.order.slice()
        const moved = arr.splice(fromIndex, 1)[0]
        arr.splice(toIndex, 0, moved)
        saveOrder(arr)
    }

    readonly property string statePath: "$HOME/.local/state/quickshell/running-apps-order"
    property bool _saveQueued: false

    function saveOrder(arr) {
        root.order = arr
        if (orderSaveProc.running) {
            root._saveQueued = true
        } else {
            orderSaveProc.value = arr.join(",")
            orderSaveProc.running = true
        }
    }

    Component.onCompleted: orderLoadProc.running = true

    Process {
        id: orderLoadProc
        command: ["sh", "-c", "cat " + root.statePath + " 2>/dev/null"]
        stdout: SplitParser {
            onRead: function(data) {
                const v = data.trim()
                if (v.length > 0) root.order = v.split(",")
            }
        }
    }

    Process {
        id: orderSaveProc
        property string value: ""
        command: ["sh", "-c", "mkdir -p \"$(dirname " + root.statePath + ")\" && printf '%s' '" + value + "' > " + root.statePath]
        onRunningChanged: {
            if (!running && root._saveQueued) {
                root._saveQueued = false
                value = root.order.join(",")
                running = true
            }
        }
    }

    Row {
        id: rowLayout
        spacing: root.spacing

        move: Transition {
            NumberAnimation { properties: "x,y"; duration: 200; easing.type: Easing.InOutCubic }
        }

        Repeater {
            model: root.groups

            delegate: Item {
                id: appIcon

                required property var modelData
                required property int index

                readonly property var    windows:     modelData.windows
                readonly property string appId:       modelData.appId
                readonly property int    windowCount: windows.length
                readonly property bool   active:      windows.indexOf(ToplevelManager.activeToplevel) !== -1

                width:  root.iconWidth
                height: 40

                readonly property string resolvedIcon: {
                    const entry = DesktopEntries.byId(appId)
                    const name  = entry && entry.icon ? entry.icon : ""
                    let path = name ? Quickshell.iconPath(name, true) : ""
                    if (!path) path = Quickshell.iconPath(appId, true)
                    return path
                }

                z: mouseArea.dragging ? 10 : 0

                // Everything visual lives in here instead of directly in
                // appIcon, offset independently of wherever Row has
                // actually placed appIcon - Row reassigns appIcon.x
                // itself whenever a drag causes a reorder, and this
                // offset is what makes the icon visually follow the
                // cursor through that instead of jumping between slots.
                Item {
                    id: visual
                    anchors.fill: parent

                    Behavior on x {
                        enabled: !mouseArea.dragging
                        NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                    }

                    // Hover / active outline - rounded highlight behind
                    // the icon, matching the reference (Discord's own
                    // hover state on its taskbar-ish icons).
                    Rectangle {
                        anchors {
                            horizontalCenter: iconImg.horizontalCenter
                            top:    iconImg.top
                            topMargin: -4
                            bottom: iconImg.bottom
                            bottomMargin: -7
                        }
                        width:  iconImg.width + 8
                        radius: 6
                        color: "#94F7C5"
                        opacity: mouseArea.containsMouse ? 0.18 : (appIcon.active ? 0.10 : 0.0)

                        Behavior on opacity { NumberAnimation { duration: 120 } }
                    }

                    Image {
                        id: iconImg
                        anchors.centerIn: parent
                        width:  22
                        height: 22
                        source: appIcon.resolvedIcon
                        sourceSize: Qt.size(44, 44)
                        fillMode: Image.PreserveAspectFit
                        visible: status === Image.Ready
                    }

                    Text {
                        anchors.centerIn: parent
                        visible: iconImg.status !== Image.Ready
                        text: ""
                        font.family: "Font Awesome 6 Free"
                        font.weight: Font.Black
                        font.pixelSize: 13
                        color: "#aaaaaa"
                    }

                    // Multi-window "grouped" indicator - up to 3 tiny dots
                    // under the icon, Windows' stacked-icon look. Bright
                    // when this group holds the focused window, dim
                    // otherwise.
                    Row {
                        visible: appIcon.windowCount > 1
                        anchors { horizontalCenter: iconImg.horizontalCenter; top: iconImg.bottom; topMargin: 2 }
                        spacing: 2

                        Repeater {
                            model: Math.min(appIcon.windowCount, 3)
                            delegate: Rectangle {
                                width: 3; height: 3; radius: 1.5
                                color: appIcon.active ? "#94F7C5" : "#666666"
                            }
                        }
                    }

                    // Single-window case keeps the exact old behaviour:
                    // one bright dot only when active, nothing otherwise.
                    Rectangle {
                        visible: appIcon.active && appIcon.windowCount === 1
                        anchors { horizontalCenter: iconImg.horizontalCenter; top: iconImg.bottom; topMargin: 2 }
                        width: 4; height: 4; radius: 2
                        color: "#94F7C5"
                    }
                }

                MouseArea {
                    id: mouseArea
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    hoverEnabled: true

                    property real dragStartRowX:  0  // mouse pos in rowLayout space at press
                    property real dragStartIconX: 0  // appIcon.x at press
                    property bool dragging: false

                    onPressed: mouse => {
                        const p = mapToItem(rowLayout, mouse.x, 0)
                        dragStartRowX  = p.x
                        dragStartIconX = appIcon.x
                        dragging = false
                    }

                    onPositionChanged: mouse => {
                        if (!pressed) return
                        const p = mapToItem(rowLayout, mouse.x, 0)
                        if (!dragging && Math.abs(p.x - dragStartRowX) > 8) dragging = true
                        if (!dragging) return

                        const draggedRowX = dragStartIconX + (p.x - dragStartRowX)
                        visual.x = draggedRowX - appIcon.x

                        const slot   = root.iconWidth + root.spacing
                        const center = draggedRowX + root.iconWidth / 2
                        const target = Math.max(0, Math.min(root.order.length - 1, Math.floor(center / slot)))
                        if (target !== appIcon.index)
                            root.moveOrder(appIcon.index, target)
                    }

                    onReleased: {
                        if (!dragging) root.activateGroup(appIcon.modelData)
                        dragging = false
                        visual.x = 0
                    }
                }
            }
        }
    }
}
