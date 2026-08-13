import QtQuick
import Quickshell

// Windows 11 taskbar style: time stacked over date, compact, right-aligned
// in the tray cluster. Fixed 24px height, matching every other bar widget -
// Row doesn't centre children on its cross-axis by default, so if this were
// left to size itself off font metrics alone and came out taller, it'd
// become the row's tallest item and pin everything else to the top instead
// of the middle. Used only by BottomBar.qml.
Item {
    id: root

    width:  Math.max(timeText.implicitWidth, dateText.implicitWidth)
    height: 24

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    readonly property int    h12:  { var h = clock.hours % 12; return h === 0 ? 12 : h }
    readonly property string ampm: clock.hours >= 12 ? "PM" : "AM"
    readonly property string mins: clock.minutes < 10 ? "0" + clock.minutes : "" + clock.minutes

    Text {
        id: timeText
        anchors { right: parent.right; top: parent.top; topMargin: 1 }
        text:  root.h12 + ":" + root.mins + " " + root.ampm
        color: "#6b93c2"
        font.family:    "SF Pro Display"
        font.weight:    600
        font.pixelSize: 11
        renderType:     Text.NativeRendering
    }

    Text {
        id: dateText
        anchors { right: parent.right; bottom: parent.bottom; bottomMargin: 1 }
        text:  Qt.formatDate(clock.date, "M/d/yyyy")
        color: "#6b93c2"
        font.family:    "SF Pro Display"
        font.weight:    500
        font.pixelSize: 9
        renderType:     Text.NativeRendering
    }
}
