import QtQuick
import QtQuick.Effects
import Quickshell
import Quickshell.Io

// Self-contained volume widget: icon-only, hover-reveals the percentage,
// click opens pavucontrol, Ctrl+Super+scroll adjusts. Extracted out of
// shell.qml's top bar so both bar configs reuse the exact same widget
// instead of two copies drifting apart.
Item {
    id: root

    property string volume: "–"
    property bool   hovered: false

    // icon + left/right padding, plus the percentage label's width only
    // when hover-revealed
    width:  14 + 12 + (hovered ? volLabel.implicitWidth + 6 : 0)
    height: 24

    Behavior on width {
        NumberAnimation { duration: 150; easing.type: Easing.InOutCubic }
    }

    Timer {
        interval: 1000
        repeat: true
        running: true
        onTriggered: { if (!volQuery.running) volQuery.running = true }
    }

    Process {
        id: volQuery
        command: ["pactl", "get-sink-volume", "@DEFAULT_SINK@"]
        running: true
        stdout: SplitParser {
            onRead: function(data) {
                var m = data.match(/(\d+)%/)
                if (m) root.volume = m[1] + "%"
            }
        }
    }

    Process {
        id: volAdjust
        property string delta: "+5%"
        command: ["pactl", "set-sink-volume", "@DEFAULT_SINK@", delta]
    }

    Process {
        id: pavuProc
        command: ["pavucontrol"]
    }

    Image {
        id: volIconSource
        anchors { left: parent.left; leftMargin: 6; verticalCenter: parent.verticalCenter }
        width:  14
        height: 14
        source: Qt.resolvedUrl("icons/volume.svg")
        sourceSize: Qt.size(28, 28)
        visible: false
    }

    MultiEffect {
        id: volIconEffect
        anchors.fill: volIconSource
        source: volIconSource
        colorization: 1.0
        colorizationColor: "#aaaaaa"
    }

    Text {
        id: volLabel
        anchors { left: volIconEffect.right; leftMargin: 6; verticalCenter: parent.verticalCenter }
        text:  root.volume
        color: "#aaaaaa"
        font.family:    "Fairfax HD"
        font.pixelSize: 11
        renderType:     Text.NativeRendering
        opacity: root.hovered ? 1.0 : 0.0
        visible: opacity > 0

        Behavior on opacity {
            NumberAnimation { duration: 150 }
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape:  Qt.PointingHandCursor
        hoverEnabled: true
        onEntered: root.hovered = true
        onExited:  root.hovered = false
        onClicked: if (!pavuProc.running) pavuProc.running = true

        onWheel: wheel => {
            if (!(wheel.modifiers & Qt.ControlModifier) || !(wheel.modifiers & Qt.MetaModifier))
                return
            volAdjust.delta = wheel.angleDelta.y > 0 ? "+5%" : "-5%"
            if (!volAdjust.running) volAdjust.running = true
            if (!volQuery.running) volQuery.running = true
        }
    }
}
