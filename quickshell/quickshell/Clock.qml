import QtQuick
import Quickshell

// Self-contained clock, time and date combined in one line. Used by
// BottomBar.qml - the top bar keeps its own split time-center/date-right
// layout untouched in shell.qml.
Text {
    id: root

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    readonly property int    h12:  { var h = clock.hours % 12; return h === 0 ? 12 : h }
    readonly property string ampm: clock.hours >= 12 ? "PM" : "AM"
    readonly property string mins: clock.minutes < 10 ? "0" + clock.minutes : "" + clock.minutes

    text:  h12 + ":" + mins + " " + ampm + "   " + Qt.formatDate(clock.date, "ddd, dd MMM yyyy")
    color: "#6b93c2"
    font.family:    "SF Pro Display"
    font.weight:    600
    font.pixelSize: 12
    renderType:     Text.NativeRendering
    height: 24
    verticalAlignment: Text.AlignVCenter
}
