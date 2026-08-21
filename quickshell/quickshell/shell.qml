import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io

ShellRoot {
    id: root

    // ── Notification toasts (top-right overlay, independent of the bar) ───
    NotificationToasts {}

    // ── Clock ────────────────────────────────────────────────────────────
    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // ── Workspace switcher, labwc (dot clicks → ydotool Super+F1-4,
    // caught by labwc's own keybinds - labwc has no scriptable IPC for
    // this, so a synthetic keypress is the only way in) ───────────────────
    // KEY_LEFTMETA=125  KEY_F1=59 F2=60 F3=61 F4=62
    Process {
        id: wsSwitcher
        property int targetWs: 1
        property var fKeys: [59, 60, 61, 62]
        command: {
            var fk = fKeys[targetWs - 1]
            return ["bash", "-c",
                "YDOTOOL_SOCKET=/tmp/.ydotool_socket ydotool key 125:1 " + fk + ":1 " + fk + ":0 125:0"]
        }
    }

    // ── Bar IPC ───────────────────────────────────────────────────────────
    IpcHandler {
        target: "bar"

        function toggle(): void {
            if (BarState.position === "bottom") {
                bottomBarInst.toggle()
                return
            }
            if (bar.shown) {
                bar.shown = false
                hideTimer.start()
            } else {
                bar.exclusionMode  = ExclusionMode.Auto
                bar.implicitHeight = 24
                showTimer.start()
            }
        }

        function setWs(ws: string): void {
            var n = parseInt(ws)
            if (n >= 1 && n <= 4) bar.activeWs = n
        }

        function wsNext(): void {
            bar.activeWs = bar.activeWs < 4 ? bar.activeWs + 1 : 1
        }

        function wsPrev(): void {
            bar.activeWs = bar.activeWs > 1 ? bar.activeWs - 1 : 4
        }

        // Fires a real desktop notification (via the standard
        // org.freedesktop.Notifications D-Bus interface), so it flows
        // through the exact same NotificationServer -> NotificationStore
        // pipeline as any other app's notification - shows as a toast and
        // lands in history, no special-casing needed on the receiving end.
        function notify(msg: string): void {
            notifyProc.summary = msg
            notifyProc.running = true
        }

        // Arms the drag-to-reposition gesture (see DragOverlay.qml) -
        // bound to the labwc Ctrl+Shift+grave keybind. Auto-disarms after
        // 10s so it can't get stuck catching input forever if the drag
        // never happens.
        function armDrag(): void {
            BarState.dragArmed = true
            dragArmTimeout.restart()
        }
    }

    // ── Launcher IPC ─────────────────────────────────────────────────────
    // Toggle itself is gated in LauncherState.toggle() to only open while
    // the bottom bar is active - see Launcher.qml.
    IpcHandler {
        target: "launcher"

        function toggle(): void {
            LauncherState.toggle()
        }
    }

    Timer {
        id: dragArmTimeout
        interval: 10000
        onTriggered: BarState.dragArmed = false
    }

    BottomBar { id: bottomBarInst }
    DragOverlay {}
    Launcher {}

    // ── Workspace-switch OSD ────────────────────────────────────────────
    // Fires on any change to bar.activeWs, regardless of what caused it
    // (icon click, labwc keybind, IPC setWs/wsNext/wsPrev) - one hook
    // point covers every switch path already in this file instead of
    // duplicating a trigger at each one. Bottom-bar-only
    // on purpose: the top bar already shows the active workspace directly
    // via its own icons, the OSD is specifically to cover for the bottom
    // bar not having workspace icons at all.
    property int previousWs: 1

    WorkspaceOSD {
        id: workspaceOsd
    }

    Connections {
        target: bar
        function onActiveWsChanged() {
            if (BarState.position === "bottom") {
                workspaceOsd.direction = bar.activeWs > root.previousWs ? 1 : -1
                workspaceOsd.activeWs  = bar.activeWs
                workspaceOsd.shown     = true
            }
            root.previousWs = bar.activeWs
        }
    }

    Process {
        id: notifyProc
        property string summary: ""
        command: ["gdbus", "call", "--session",
            "--dest", "org.freedesktop.Notifications",
            "--object-path", "/org/freedesktop/Notifications",
            "--method", "org.freedesktop.Notifications.Notify",
            "labwc", "0", "", "Window Layout", summary, "[]", "{}", "5000"]
    }

    // ── Bar ──────────────────────────────────────────────────────────────
    PanelWindow {
        id: bar

        visible: BarState.position === "top"

        anchors {
            top: true
            left: true
            right: true
        }

        property bool   shown:    true
        property int    activeWs: 1

        implicitHeight: 24
        exclusionMode:  ExclusionMode.Auto
        color:          "transparent"

        Timer {
            id: hideTimer
            interval: 320
            onTriggered: {
                bar.exclusionMode  = ExclusionMode.Ignore
                bar.implicitHeight = 0
            }
        }

        Timer {
            id: showTimer
            interval: 16
            onTriggered: bar.shown = true
        }

        Item {
            id: content
            width:  parent.width
            height: 24

            y:       bar.shown ? 0 : -24
            opacity: bar.shown ? 1.0 : 0.0

            Behavior on y       { NumberAnimation { duration: 300; easing.type: Easing.InOutCubic } }
            Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.InOutCubic } }

            Rectangle {
                anchors.fill: parent
                color: "#07080a"
                border.width: BarState.dragArmed ? 1 : 0
                border.color: "#94F7C5"
            }

            // ── Left: workspace shapes ──────────────────────────────────
            Row {
                anchors {
                    left: parent.left
                    leftMargin: 8
                    verticalCenter: parent.verticalCenter
                }
                spacing: 14

                Repeater {
                    model: ["triangle", "square", "hexagon", "pentagon"]

                    Item {
                        id: wsIcon

                        required property string modelData
                        required property int    index

                        readonly property int  wsNum:  index + 1
                        readonly property bool active: wsNum === bar.activeWs

                        // per-shape inactive color: triangle, square, hexagon, pentagon
                        readonly property var    inactiveColors: ["#e05f65", "#78dba9", "#f1cf8a", "#c68aee"]
                        readonly property string inactiveColor:  inactiveColors[index]

                        width:  20
                        height: 24

                        // Solid fill: the shape's own color when inactive, black
                        // when active - the outline layer below adds the accent
                        // color back on top so the selected icon isn't just a
                        // flat black blob.
                        Image {
                            id: shapeSource
                            anchors.centerIn: parent
                            width:  14
                            height: 14
                            source: Qt.resolvedUrl("icons/" + wsIcon.modelData + ".svg")
                            sourceSize: Qt.size(28, 28)
                            visible: false
                        }

                        MultiEffect {
                            id: shapeEffect
                            anchors.fill: shapeSource
                            source: shapeSource
                            colorization: 1.0
                            colorizationColor: wsIcon.active ? "#000000" : wsIcon.inactiveColor

                            Behavior on colorizationColor {
                                ColorAnimation { duration: 150 }
                            }

                            RotationAnimation {
                                id: spinAnim
                                target: shapeEffect
                                from: 0
                                to: 360
                                duration: 400
                                easing.type: Easing.OutBack
                            }
                        }

                        // Outline: only shown for the active workspace, drawn on
                        // top of the black fill in the shape's own accent color.
                        Image {
                            id: outlineSource
                            anchors.centerIn: parent
                            width:  14
                            height: 14
                            source: Qt.resolvedUrl("icons/" + wsIcon.modelData + "-outline.svg")
                            sourceSize: Qt.size(28, 28)
                            visible: false
                        }

                        MultiEffect {
                            id: outlineEffect
                            anchors.fill: outlineSource
                            source: outlineSource
                            colorization: 1.0
                            colorizationColor: wsIcon.inactiveColor
                            visible: wsIcon.active

                            RotationAnimation {
                                id: outlineSpinAnim
                                target: outlineEffect
                                from: 0
                                to: 360
                                duration: 400
                                easing.type: Easing.OutBack
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape:  Qt.PointingHandCursor
                            onClicked: {
                                bar.activeWs = wsIcon.wsNum
                                if (!wsSwitcher.running) {
                                    wsSwitcher.targetWs = wsIcon.wsNum
                                    wsSwitcher.running  = true
                                }
                                spinAnim.restart()
                                outlineSpinAnim.restart()
                            }
                        }
                    }
                }
            }

            // ── Center: clock ─────────────────────────────────────────
            Text {
                anchors.centerIn: parent

                readonly property int    h12:  { var h = clock.hours % 12; return h === 0 ? 12 : h }
                readonly property string ampm: clock.hours >= 12 ? "PM" : "AM"
                readonly property string mins: clock.minutes < 10 ? "0" + clock.minutes : "" + clock.minutes

                text:  h12 + ":" + mins + " " + ampm
                color: "#6b93c2"
                font.family:    "SF Pro Display"
                font.weight:    600
                font.pixelSize: 12
                renderType:     Text.NativeRendering
                height: 24
                verticalAlignment: Text.AlignVCenter
            }

            // ── Right: tray, notifications, volume ─────────────────────
            Row {
                anchors {
                    right: parent.right
                    rightMargin: 8
                    verticalCenter: parent.verticalCenter
                }
                spacing: 14

                Tray {
                    barWindow: bar
                }

                NotificationCenter {
                    barWindow: bar
                }

                VolumeWidget {}

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text:  Qt.formatDate(clock.date, "ddd, dd MMM yyyy")
                    color: "#6b93c2"
                    font.family:    "SF Pro Display"
                    font.weight:    600
                    font.pixelSize: 12
                    renderType:     Text.NativeRendering
                }
            }

        }
    }
}
