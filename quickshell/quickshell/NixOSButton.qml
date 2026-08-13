import QtQuick

// Start-button equivalent for the bottom bar: the running distro's logo
// (NixOS/Artix/Gentoo, via DistroLogo.qml), shown in its real colours -
// not run through MultiEffect colorization like the monochrome icons
// elsewhere, it's a brand mark, not a themable glyph. Opens the native
// quickshell launcher (Launcher.qml).
Item {
    id: root

    width:  32
    height: 40

    DistroLogo {
        id: distroLogo
    }

    Image {
        anchors.centerIn: parent
        width:  22
        height: 22
        source: distroLogo.path
        sourceSize: Qt.size(44, 44)
        fillMode: Image.PreserveAspectFit
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: LauncherState.toggle()
    }
}
