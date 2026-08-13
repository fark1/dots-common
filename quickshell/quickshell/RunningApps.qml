import QtQuick
import Quickshell
import Quickshell.Wayland

// Windows-taskbar-style running-app row: one icon per open window, via
// ToplevelManager (wlr-foreign-toplevel-management) - unlike workspace
// switching this is compositor-agnostic, works identically on labwc and
// niri since both are wlroots-based and implement the same protocol.
// Clicking an icon activates/focuses that window. A small dot underneath
// marks whichever one is currently focused, same as Windows.
Row {
    id: root

    spacing: 6

    Repeater {
        model: ToplevelManager.toplevels

        delegate: Item {
            id: appIcon

            required property var modelData
            readonly property bool active: modelData === ToplevelManager.activeToplevel

            // iconPath()'s single-string-arg form silently draws a
            // purple/black "missing icon" placeholder square instead of
            // failing to load - which defeats the Font Awesome fallback
            // below since the Image still reports Ready. check:true makes
            // a miss return "" instead, which actually leaves the Image
            // unloaded so the fallback glyph shows.
            readonly property string resolvedIcon: {
                const entry = DesktopEntries.byId(modelData.appId)
                const name  = entry && entry.icon ? entry.icon : ""
                let path = name ? Quickshell.iconPath(name, true) : ""
                if (!path) path = Quickshell.iconPath(modelData.appId, true)
                return path
            }

            width:  28
            height: 40

            Image {
                id: iconImg
                anchors.centerIn: parent
                width:  22
                height: 22
                source: appIcon.resolvedIcon
                sourceSize: Qt.size(44, 44)
                fillMode: Image.PreserveAspectFit
                visible: status === Image.Ready
            }

            Text {
                anchors.centerIn: parent
                visible: iconImg.status !== Image.Ready
                text: ""
                font.family: "Font Awesome 6 Free"
                font.weight: Font.Black
                font.pixelSize: 13
                color: "#aaaaaa"
            }

            Rectangle {
                visible: appIcon.active
                anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 1 }
                width:  4
                height: 4
                radius: 2
                color: "#94F7C5"
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: appIcon.modelData.activate()
            }
        }
    }
}
