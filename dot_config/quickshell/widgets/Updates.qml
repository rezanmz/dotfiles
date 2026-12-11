import QtQuick
import qs
import Quickshell

// Pending package updates: the official repositories and the AUR, as two
// counts on one module.
//
// Always drawn, zeros included: it is a readout the user checks, so "0" is an
// answer ("nothing to install"), not an absence to hide -- and a module that
// disappears makes the same bar look different from one poll to the next.
// Muted while a count is zero, orange once it has something to report.
//
// U+F303 is the Arch brand mark (the repository count); the AUR count carries
// its name because the AUR has no mark of its own. Orange is the bar's
// "something to do" colour.
BarItem {
    id: root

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
            text: root.archGlyph + " " + UpdatesState.repoCount
            color: UpdatesState.repoCount > 0 ? Theme.orange : Theme.comment
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
        }

        Text {
            text: "AUR " + UpdatesState.aurCount
            color: UpdatesState.aurCount > 0 ? Theme.orange : Theme.comment
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSize
        }
    }
}
