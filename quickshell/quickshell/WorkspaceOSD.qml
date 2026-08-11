import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland

// Windows/GNOME-style workspace-switch indicator: the active workspace's
// shape icon slides in from the left or right (depending on switch
// direction) and fades out. labwc's own OSD can't do this at all - it's
// static styling only, no animation - so this lives entirely in
// quickshell instead. Triggered by shell.qml watching bar.activeWs.
PanelWindow {
    id: osd

    property int  activeWs:  1
    property int  direction: 1   // +1 = slide in from the right, -1 = from the left
    property bool shown:     false

    readonly property var shapes: ["triangle", "square", "hexagon", "pentagon"]
    readonly property var colors: ["#e05f65", "#78dba9", "#f1cf8a", "#c68aee"]

    visible: shown
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    Component.onCompleted: {
        if (WlrLayershell != null) {
            WlrLayershell.namespace = "quickshell-workspace-osd"
            WlrLayershell.layer = WlrLayer.Overlay
        }
    }

    function play() {
        card.x = direction > 0 ? 40 : -40
        card.opacity = 0
        slideIn.start()
        hideTimer.restart()
    }

    onShownChanged: if (shown) play()

    Item {
        id: card
        anchors.centerIn: parent
        width:  64
        height: 64

        Image {
            id: shapeSource
            anchors.fill: parent
            source: Qt.resolvedUrl("icons/" + osd.shapes[osd.activeWs - 1] + ".svg")
            sourceSize: Qt.size(128, 128)
            visible: false
        }

        MultiEffect {
            anchors.fill: shapeSource
            source: shapeSource
            colorization: 1.0
            colorizationColor: osd.colors[osd.activeWs - 1]
        }
    }

    ParallelAnimation {
        id: slideIn
        NumberAnimation { target: card; property: "x";       to: 0; duration: 220; easing.type: Easing.OutCubic }
        NumberAnimation { target: card; property: "opacity"; to: 1; duration: 150 }
    }

    Timer {
        id: hideTimer
        interval: 650
        onTriggered: fadeOut.start()
    }

    NumberAnimation {
        id: fadeOut
        target: card
        property: "opacity"
        to: 0
        duration: 200
        onFinished: osd.shown = false
    }
}
