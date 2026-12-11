import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import qs

// Pending package updates: the official repositories and the AUR.
//
// Always drawn, zeros included: it is a readout the user checks, so "0" is an
// answer ("nothing to install"), not an absence to hide -- and a module that
// disappears makes the same bar look different from one poll to the next.
//
// The two sources are two chips, not one run of text: the count and the thing
// it counts belong together, and a single "12 AUR 3" read as one number with a
// stray word in it. Each chip carries its own label (the Arch mark for the
// repositories, the word for the AUR), its own fill, and its own colour, so the
// pair reads as two readouts that happen to sit next to each other. Muted while
// a count is zero, orange once it has something to report.
//
// Hovering rests the pointer on the module for a moment and lists what is
// pending below the bar: the two sources side by side, repositories on the left
// and the AUR on the right, five rows each with a "+N more" line, so a long
// upgrade list stays a tooltip and not a wall. The list is the same text the
// counts were parsed from (see UpdatesState).
BarItem {
    id: root

    separator: true
    interactive: false

    // The screen this bar belongs to, set by the Bar that hosts the widget. The
    // tooltip is a window of its own and has to be placed on the bar's monitor,
    // not on whichever one has focus (see widgets/Workspaces.qml).
    property var barScreen: null

    // U+F303 is the Arch brand mark, built from the codepoint because the point
    // sits above the BMP (see Charging.qml). Verified against Hack Nerd Font.
    readonly property string archGlyph: String.fromCodePoint(0xF303)

    Row {
        spacing: 4
        width: childrenRect.width
        height: childrenRect.height

        Rectangle {
            id: repoChip

            implicitWidth: repoLabel.implicitWidth + 12
            implicitHeight: repoLabel.implicitHeight + 2
            radius: Theme.radius
            color: Theme.alpha(Theme.selection, UpdatesState.repoCount > 0 ? 0.5 : 0.25)

            Text {
                id: repoLabel

                anchors.centerIn: parent
                text: root.archGlyph + " " + UpdatesState.repoCount
                color: UpdatesState.repoCount > 0 ? Theme.orange : Theme.comment
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
            }
        }

        Rectangle {
            id: aurChip

            implicitWidth: aurLabel.implicitWidth + 12
            implicitHeight: aurLabel.implicitHeight + 2
            radius: Theme.radius
            color: Theme.alpha(Theme.selection, UpdatesState.aurCount > 0 ? 0.5 : 0.25)

            Text {
                id: aurLabel

                anchors.centerIn: parent
                text: "AUR " + UpdatesState.aurCount
                color: UpdatesState.aurCount > 0 ? Theme.orange : Theme.comment
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize
            }
        }
    }

    // ---- hover: the list ------------------------------------------------
    HoverHandler {
        id: hover

        onHoveredChanged: {
            if (hovered) {
                hoverTimer.restart();
            } else {
                hoverTimer.stop();
                root.tipShown = false;
            }
        }
    }

    Timer {
        id: hoverTimer

        // Long enough that sweeping the pointer across the bar does not pop a
        // window under every module it crosses, short enough to feel immediate.
        interval: 300
        onTriggered: root.showTip()
    }

    property bool tipShown: false
    // The widget's centre in the global layout, read when the tooltip opens;
    // mapToGlobal is not reactive, so binding it would go stale.
    property real tipAnchorX: 0

    // This bar's monitor in Hyprland's global layout. The margins of a layer
    // window are measured from its own screen's top-left corner while
    // mapToGlobal reports global coordinates, so the origin is subtracted before
    // clamping (same reasoning as widgets/Workspaces.qml).
    readonly property string screenName: root.barScreen ? root.barScreen.name : ""
    readonly property var monitor: {
        const monitors = Hyprland.monitors.values;
        for (let i = 0; i < monitors.length; i++) {
            if (monitors[i].name === root.screenName)
                return monitors[i];
        }
        return null;
    }
    readonly property real monitorX: root.monitor ? root.monitor.x : 0
    readonly property real monitorWidth: root.monitor ? root.monitor.width : (root.barScreen ? root.barScreen.width : 1920)

    function showTip(): void {
        if (root.barScreen === null)
            return;
        root.tipAnchorX = root.mapToGlobal(root.width / 2, 0).x;
        root.tipShown = true;
    }

    // Created while it is shown and destroyed when it hides: an idle window
    // costs the same as a busy one. A tooltip is not a panel -- it takes no
    // focus, is never registered with Panels, and lives only as long as the
    // pointer rests on the module.
    LazyLoader {
        active: root.tipShown

        PanelWindow {
            id: tip

            screen: root.barScreen
            anchors.top: true
            anchors.left: true
            margins.top: Theme.barHeight + Theme.margin
            margins.left: Math.max(Theme.margin, Math.min(root.tipAnchorX - root.monitorX - tip.implicitWidth / 2, root.monitorWidth - tip.implicitWidth - Theme.margin))
            // Two columns need more room than one panel's width: at
            // Theme.panelWidth a name would elide after a dozen characters.
            // With nothing pending there are no columns to split, so the card
            // shrinks to the one line it holds.
            implicitWidth: UpdatesState.total === 0 ? 180 : 480
            implicitHeight: body.implicitHeight + Theme.panelPadding * 2
            color: "transparent"
            exclusiveZone: -1
            focusable: false
            WlrLayershell.namespace: "quickshell-updates-tip"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            Rectangle {
                anchors.fill: parent
                color: Theme.panelBg
                radius: Theme.panelRadius
                border.width: 1
                border.color: Theme.border

                // Same hairline as every other surface (see Theme.rampStart).
                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 1
                    height: 2
                    radius: parent.radius
                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop {
                            position: 0.0
                            color: Theme.alpha(Theme.rampStart, 0.0)
                        }
                        GradientStop {
                            position: 0.25
                            color: Theme.alpha(Theme.rampStart, 0.9)
                        }
                        GradientStop {
                            position: 0.6
                            color: Theme.alpha(Theme.rampMid, 0.9)
                        }
                        GradientStop {
                            position: 1.0
                            color: Theme.alpha(Theme.rampEnd, 0.0)
                        }
                    }
                }

                Column {
                    id: body

                    anchors.fill: parent
                    anchors.margins: Theme.panelPadding
                    spacing: Theme.spacing

                    Text {
                        visible: UpdatesState.total === 0
                        text: "Up to date"
                        color: Theme.comment
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSizeSmall
                    }

                    // Two halves, one per source, split by a hairline: the
                    // reader compares "what the repo has" against "what the AUR
                    // has" without reading two stacked blocks.
                    Row {
                        id: columns

                        visible: UpdatesState.total > 0
                        width: body.width
                        spacing: 12

                        readonly property real columnWidth: (columns.width - divider.width - columns.spacing * 2) / 2

                        Section {
                            id: repoSection

                            width: columns.columnWidth
                            title: "Repositories · " + UpdatesState.repoCount
                            entries: UpdatesState.repoUpdates
                        }

                        Rectangle {
                            id: divider

                            width: 1
                            height: Math.max(repoSection.implicitHeight, aurSection.implicitHeight)
                            color: Theme.alpha(Theme.comment, 0.3)
                        }

                        Section {
                            id: aurSection

                            width: columns.columnWidth
                            title: "AUR · " + UpdatesState.aurCount
                            entries: UpdatesState.aurUpdates
                        }
                    }
                }
            }
        }
    }

    // One source's list: a title with the full count, then at most five rows
    // (two columns, ten rows) and how many were left out. An empty source says
    // so under its title instead of leaving a blank half.
    component Section: Column {
        id: section

        required property string title
        required property var entries

        readonly property int cap: 5

        spacing: 4

        Text {
            text: section.title
            color: Theme.comment
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
            font.letterSpacing: 0.3
        }

        Text {
            visible: section.entries.length === 0
            text: "Up to date"
            color: Theme.alpha(Theme.comment, 0.8)
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
        }

        Repeater {
            model: Math.min(section.entries.length, section.cap)

            delegate: Item {
                required property int index

                width: section.width
                height: Math.max(nameText.implicitHeight, versionText.implicitHeight)

                Text {
                    id: nameText

                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.max(0, parent.width - versionText.width - 8)
                    text: section.entries[index].name
                    color: Theme.fg
                    elide: Text.ElideRight
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                }

                Text {
                    id: versionText

                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    text: section.entries[index].version
                    color: Theme.comment
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSizeSmall
                }
            }
        }

        Text {
            visible: section.entries.length > section.cap
            text: "… " + (section.entries.length - section.cap) + " more"
            color: Theme.comment
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSizeSmall
        }
    }
}
