import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Native app launcher: quickshell owns the popup, animations and keyboard
// handling; fzf --filter does the fuzzy ranking headlessly (no UI of its
// own, just stdin-in/stdout-out) instead of hand-writing a fuzzy-match
// algorithm. The app list comes from Quickshell's own DesktopEntries
// index, so no .desktop parsing needed either. Opened via
// LauncherState.open (the NixOS button, or the Mod+Space/W-space
// keybind), replacing the fuzzel stand-in.
PanelWindow {
    id: launcher

    visible:   LauncherState.open
    focusable: true

    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"

    // DesktopEntries indexes .desktop files asynchronously, so this can't
    // be a one-time snapshot taken in Component.onCompleted (it'd run
    // before the index finishes and permanently see zero apps) - reading
    // .count here establishes a live binding dependency that re-evaluates
    // once entries actually populate.
    property var allApps: {
        const count = DesktopEntries.applications.count
        return (DesktopEntries.applications.values ?? []).slice()
            .sort((a, b) => a.name.localeCompare(b.name))
    }
    property var results: []
    property int selectedIndex: 0

    Component.onCompleted: {
        if (WlrLayershell != null) {
            WlrLayershell.namespace = "quickshell-launcher"
            WlrLayershell.layer = WlrLayer.Overlay
        }
    }

    // The launcher's only entry points (NixOS button, Mod+Space/W-space)
    // already gate through LauncherState.toggle(), but if the bar gets
    // dragged back to top while this is open, close it rather than leaving
    // a launcher floating with no bottom bar to have triggered it.
    Connections {
        target: BarState
        function onPositionChanged() {
            if (BarState.position !== "bottom") LauncherState.open = false
        }
    }

    function reset() {
        queryInput.text = ""
        results = allApps.slice(0, 9)
        selectedIndex = 0
    }

    onVisibleChanged: {
        if (visible) {
            reset()
            queryInput.forceActiveFocus()
        }
    }

    function launch(app) {
        if (!app) return
        app.execute()
        LauncherState.open = false
    }

    Timer {
        id: filterDebounce
        interval: 80
        onTriggered: launcher.runFilter()
    }

    function runFilter() {
        const q = queryInput.text
        if (q.length === 0) {
            results = allApps.slice(0, 9)
            selectedIndex = 0
            return
        }
        if (fzfProc.running) fzfProc.running = false
        fzfProc.command = ["fzf", "--filter", q, "--delimiter", "\t", "--nth", "2"]
        fzfProc.stdinEnabled = true
        fzfProc.running = true
    }

    Process {
        id: fzfProc

        stdout: StdioCollector {
            onStreamFinished: {
                const lines   = text.split("\n").filter(l => l.length > 0)
                const matched = []
                for (const line of lines) {
                    const idx = parseInt(line.split("\t")[0])
                    if (!isNaN(idx) && launcher.allApps[idx])
                        matched.push(launcher.allApps[idx])
                }
                launcher.results = matched.slice(0, 9)
                launcher.selectedIndex = 0
            }
        }

        onStarted: {
            for (let i = 0; i < launcher.allApps.length; i++)
                write(i + "\t" + launcher.allApps[i].name + "\n")
            stdinEnabled = false
        }
    }

    // Click outside the card closes the launcher.
    MouseArea {
        anchors.fill: parent
        onClicked: LauncherState.open = false
    }

    Rectangle {
        id: card
        anchors.centerIn: parent
        width:  480
        height: 360
        radius: 10
        color: "#0b0c0e"
        border.width: 1
        border.color: "#22262c"

        // Swallow clicks so they don't fall through to the outer
        // close-on-click-outside MouseArea.
        MouseArea { anchors.fill: parent }

        Rectangle {
            id: queryBox
            anchors { top: parent.top; left: parent.left; right: parent.right; margins: 12 }
            height: 32
            radius: 6
            color:  "#15171b"
            border.width: 1
            border.color: queryInput.activeFocus ? "#94F7C5" : "#22262c"

            TextInput {
                id: queryInput
                anchors.fill: parent
                anchors.margins: 8
                color: "#e8e8e8"
                font.family: "Fairfax HD"
                font.pixelSize: 12
                verticalAlignment: TextInput.AlignVCenter
                clip: true

                onTextChanged: filterDebounce.restart()

                Keys.onEscapePressed: LauncherState.open = false
                Keys.onReturnPressed: launcher.launch(launcher.results[launcher.selectedIndex])
                Keys.onDownPressed:   launcher.selectedIndex = Math.min(launcher.selectedIndex + 1, launcher.results.length - 1)
                Keys.onUpPressed:     launcher.selectedIndex = Math.max(launcher.selectedIndex - 1, 0)
            }
        }

        // Fixed-size, scrolls internally rather than growing the card -
        // same reasoning as Tray.qml's menu and NotificationCenter's
        // history popup: a real Wayland popup surface, results list length
        // changes with every keystroke, and clipping beats letting content
        // spill past the card's rounded corners.
        Flickable {
            anchors { top: queryBox.bottom; left: parent.left; right: parent.right; bottom: parent.bottom; topMargin: 8; leftMargin: 12; rightMargin: 12; bottomMargin: 12 }
            contentWidth:  width
            contentHeight: resultsColumn.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Column {
                id: resultsColumn
                width: parent.width
                spacing: 2

                Repeater {
                    model: launcher.results

                    delegate: Rectangle {
                        id: resultRow

                        required property var modelData
                        required property int index

                        width:  parent.width
                        height: 36
                        radius: 6
                        color:  index === launcher.selectedIndex ? "#1b1e24" : "transparent"

                        Row {
                            anchors.fill: parent
                            anchors.margins: 6
                            spacing: 8

                            Image {
                                width:  22
                                height: 22
                                anchors.verticalCenter: parent.verticalCenter
                                source: resultRow.modelData.icon
                                    ? Quickshell.iconPath(resultRow.modelData.icon, true)
                                    : ""
                                sourceSize: Qt.size(44, 44)
                                fillMode: Image.PreserveAspectFit
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: resultRow.modelData.name
                                color: "#e8e8e8"
                                font.family: "Fairfax HD"
                                font.pixelSize: 12
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            hoverEnabled: true
                            onClicked: launcher.launch(resultRow.modelData)
                        }
                    }
                }
            }
        }
    }
}
