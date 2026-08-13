pragma Singleton
import QtQuick

// Shared between shell.qml (IPC toggle + the NixOS button that opens it)
// and Launcher.qml itself. Same singleton pattern as BarState.qml.
//
// The launcher only makes sense while the bottom bar (where its trigger
// button lives) is the active one - toggle() gates on BarState.position so
// the Mod+Space/W-space keybind can't pop it open over the top bar too.
QtObject {
    property bool open: false

    function toggle() {
        if (BarState.position !== "bottom") return
        open = !open
    }
}
