import QtQuick
import Quickshell.Io

// dots-common is shared across NixOS, Artix and Gentoo machines (see its
// whole reason for existing as its own portable repo, split out from the
// NixOS-only nixdots). The bottom bar's Start-button-equivalent
// (NixOSButton.qml) needs a different mark depending on which one it's
// actually running on, so this reads /etc/os-release's ID field (the
// standard freedesktop way every distro populates) and resolves the
// matching SVG under icons/distroicons/.
Item {
    id: root

    readonly property string path: {
        if (distroId === "artix")  return Qt.resolvedUrl("icons/distroicons/artix.svg")
        if (distroId === "gentoo") return Qt.resolvedUrl("icons/distroicons/gentoo-signet.svg")
        return Qt.resolvedUrl("icons/distroicons/nixos.svg")
    }

    property string distroId: "nixos"

    Process {
        running: true
        command: ["sh", "-c", ". /etc/os-release 2>/dev/null; echo $ID"]
        stdout: SplitParser {
            onRead: function(data) {
                root.distroId = data.trim().toLowerCase()
            }
        }
    }
}
