pragma Singleton
import QtQuick
import Quickshell.Io

// Shared between shell.qml's top bar and BottomBar.qml - which one is
// currently shown, and whether the drag-to-reposition gesture is armed.
// Same singleton pattern as NotificationStore.qml.
//
// position is persisted to a small state file so it survives a full
// quickshell process restart, not just a QML hot-reload (Quickshell's own
// PersistentProperties only covers the latter - it keeps state across a
// config reload within the same running process, not across the process
// dying and coming back).
//
// Item, not QtObject: this needs to hold a Process child (to shell out to
// read/write the state file), and QtObject has no default property to
// accept arbitrary children - only Item (and similar visual types) do.
Item {
    id: root

    property string position:  "top"  // "top" or "bottom"
    property bool   dragArmed: false

    readonly property string statePath: "$HOME/.local/state/quickshell/bar-position"

    Component.onCompleted: loadProc.running = true

    Process {
        id: loadProc
        command: ["sh", "-c", "cat " + root.statePath + " 2>/dev/null"]
        stdout: SplitParser {
            onRead: function(data) {
                const v = data.trim()
                if (v === "top" || v === "bottom") root.position = v
            }
        }
    }

    // Setting an already-true running to true again is a no-op in QML (no
    // value change, no signal) - rapid-fire position changes (e.g. the
    // startup load writing back the loaded value right as a user drag
    // fires another change) could silently drop a write. _saveQueued
    // guarantees the latest value always gets picked up once any in-flight
    // save finishes, instead of racing.
    property bool _saveQueued: false

    onPositionChanged: {
        if (saveProc.running) {
            root._saveQueued = true
        } else {
            saveProc.value = position
            saveProc.running = true
        }
    }

    Process {
        id: saveProc
        property string value: ""
        command: ["sh", "-c", "mkdir -p \"$(dirname " + root.statePath + ")\" && printf '%s' '" + value + "' > " + root.statePath]
        onRunningChanged: {
            if (!running && root._saveQueued) {
                root._saveQueued = false
                saveProc.value = root.position
                saveProc.running = true
            }
        }
    }
}
