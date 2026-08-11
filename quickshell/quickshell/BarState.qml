pragma Singleton
import QtQuick

// Shared between shell.qml's top bar and BottomBar.qml - which one is
// currently shown, and whether the drag-to-reposition gesture is armed.
// Same singleton pattern as NotificationStore.qml.
QtObject {
    property string position:  "top"  // "top" or "bottom"
    property bool   dragArmed: false
}
