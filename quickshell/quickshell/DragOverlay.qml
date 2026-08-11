import QtQuick
import Quickshell
import Quickshell.Wayland

// Full-screen transparent overlay, visible only while BarState.dragArmed.
// The per-bar MouseAreas (bar's own content, BottomBar.qml) couldn't
// reliably track a drag that travels far outside their own tiny 24px-tall
// bounds - this sidesteps that entirely by catching the whole gesture
// within one full-screen surface instead of crossing between surfaces.
PanelWindow {
    id: overlay

    visible: BarState.dragArmed

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    Component.onCompleted: {
        if (WlrLayershell != null) {
            WlrLayershell.namespace = "quickshell-drag-overlay"
            WlrLayershell.layer = WlrLayer.Overlay
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.SizeVerCursor

        onReleased: mouse => {
            // Whichever half of the screen you release in is where it
            // snaps - drop position, not drag distance.
            BarState.position = mouse.y < overlay.height / 2 ? "top" : "bottom"
            BarState.dragArmed = false
        }
    }
}
