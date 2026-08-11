import QtQuick
import Quickshell
import Quickshell.Wayland

// A genuinely separate bar config, not the top bar repositioned: bottom
// edge, no workspace icons, just Clock + Tray + NotificationCenter +
// VolumeWidget. Shown/hidden via BarState.position, toggled by the
// drag-to-reposition gesture (armed via the top bar's IPC armDrag()).
PanelWindow {
    id: bottomBar

    visible: BarState.position === "bottom"

    anchors {
        bottom: true
        left:   true
        right:  true
    }

    implicitHeight: 24
    exclusionMode:  ExclusionMode.Auto
    color:          "transparent"

    Rectangle {
        anchors.fill: parent
        color: "#07080a"
        border.width: BarState.dragArmed ? 1 : 0
        border.color: "#94F7C5"
    }

    Clock {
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

        NotificationCenter {
            barWindow: bottomBar
        }

        VolumeWidget {}
    }
}
