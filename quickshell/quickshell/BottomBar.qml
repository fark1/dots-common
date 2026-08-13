import QtQuick
import Quickshell
import Quickshell.Wayland

// A genuinely separate bar config, not the top bar repositioned: bottom
// edge, no workspace icons. Left: NixOS launcher button (Start-button
// equivalent). Right: Tray, VolumeWidget, Clock, NotificationCenter -
// mirrors the Windows 11 taskbar ordering, clock sitting just left of the
// notification/action-center icon at the far edge. Shown/hidden via
// BarState.position, toggled by the drag-to-reposition gesture (armed via
// the top bar's IPC armDrag()).
//
// Also independently toggleable (W-b / quickshell ipc call bar toggle)
// with the exact same slide+fade mechanism as the top bar in shell.qml -
// see toggle() below, called from shell.qml's IpcHandler when
// BarState.position is "bottom".
PanelWindow {
    id: bottomBar

    visible: BarState.position === "bottom"

    anchors {
        bottom: true
        left:   true
        right:  true
    }

    property bool shown: true

    implicitHeight: 40
    exclusionMode:  ExclusionMode.Auto
    color:          "transparent"

    function toggle() {
        if (bottomBar.shown) {
            bottomBar.shown = false
            hideTimer.start()
        } else {
            bottomBar.exclusionMode  = ExclusionMode.Auto
            bottomBar.implicitHeight = 40
            showTimer.start()
        }
    }

    Timer {
        id: hideTimer
        interval: 320
        onTriggered: {
            bottomBar.exclusionMode  = ExclusionMode.Ignore
            bottomBar.implicitHeight = 0
        }
    }

    Timer {
        id: showTimer
        interval: 16
        onTriggered: bottomBar.shown = true
    }

    Item {
        id: content
        width:  parent.width
        height: 40

        // Bottom-anchored, so hiding slides it further down (off the
        // bottom edge) rather than up, mirroring the top bar's upward
        // slide-and-fade.
        y:       bottomBar.shown ? 0 : 40
        opacity: bottomBar.shown ? 1.0 : 0.0

        Behavior on y       { NumberAnimation { duration: 300; easing.type: Easing.InOutCubic } }
        Behavior on opacity { NumberAnimation { duration: 300; easing.type: Easing.InOutCubic } }

        Rectangle {
            anchors.fill: parent
            color: "#07080a"
            border.width: BarState.dragArmed ? 1 : 0
            border.color: "#94F7C5"
        }

        NixOSButton {
            anchors {
                left: parent.left
                leftMargin: 8
                verticalCenter: parent.verticalCenter
            }
        }

        RunningApps {
            anchors.centerIn: parent
        }

        Row {
            anchors {
                right: parent.right
                rightMargin: 8
                verticalCenter: parent.verticalCenter
            }
            spacing: 14

            Tray {
                barWindow: bottomBar
            }

            VolumeWidget {}

            Clock {}

            NotificationCenter {
                barWindow: bottomBar
            }
        }
    }
}
