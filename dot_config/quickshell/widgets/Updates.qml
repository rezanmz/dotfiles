import QtQuick
import qs
import Quickshell

// Pending package updates: the official repositories and the AUR, as two
// counts on one module.
//
// Only the sources with something pending are drawn, and the module is hidden
// entirely while both are zero: a machine that is up to date has nothing to say,
// and a permanent "0" in the cluster spends space on the normal case (the same
// rule as the drives icon). It appears on its own when an update lands.
//
// U+F303 is the Arch brand mark (the repository count); the AUR count carries
// its name because the AUR has no mark of its own. Orange is the bar's
// "something to do" colour.
BarItem {
    id: root

    visible: UpdatesState.total > 0
    separator: true
    interactive: false

    // Built from the codepoint rather than typed: the point sits above the BMP
    // (see Charging.qml). Verified against Hack Nerd Font.
    readonly property string archGlyph: String.fromCodePoint(0xF303)

    Row {
        spacing: Theme.spacing
        width: childrenRect.width
        height: childrenRect.height

        Text {
            visible: UpdatesState.repoCount > 0
            text: root.archGlyph + " " + UpdatesState.repoCount
            color: Theme.orange
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
        }

        Text {
            visible: UpdatesState.aurCount > 0
            text: "AUR " + UpdatesState.aurCount
            color: Theme.orange
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
        }
    }
}
