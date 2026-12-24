import QtQuick
import "root:/plugins/aequalynfm/compat"
import "root:/i18n"

// every key the window answers to, on one card (F1)
Item {
    id: sheet

    property bool shown: false
    readonly property var groups: [{
        "name": "Moving around",
        "keys": [["Arrows", "Move between items"], ["Enter", "Open"], ["Backspace", "Folder above"], ["Alt+Left / Right", "Back and forward"], ["Alt+Home", "Home folder"], ["Ctrl+L", "Type a path"], ["Ctrl+F", "Search"], ["Any letter", "Show only what matches"]]
    }, {
        "name": "Looking",
        "keys": [["Space", "Quick look"], ["Ctrl+1 / 2 / 3", "Grid, list, columns"], ["Ctrl++ / Ctrl+-", "Larger or smaller pictures"], ["Ctrl+H", "Hidden files"], ["Ctrl+B", "Sidebar"], ["Alt+P", "Preview beside the folder"], ["F11", "The folder alone"], ["F1", "This list"]]
    }, {
        "name": "Files",
        "keys": [["Ctrl+C / X / V", "Copy, cut, paste"], ["F2", "Rename"], ["Ctrl+Shift+N", "New folder"], ["Delete", "Move to trash"], ["Shift+Delete", "Delete for good"], ["Ctrl+Z", "Undo"], ["Ctrl+I", "Properties"], ["Ctrl+A", "Select everything"]]
    }, {
        "name": "Tabs and windows",
        "keys": [["Ctrl+T", "New tab"], ["Ctrl+W", "Close the tab"], ["Ctrl+Shift+T", "Open the closed tab again"], ["Ctrl+Tab", "Next tab"], ["Ctrl+N", "New window"], ["Ctrl+D", "Add to bookmarks"], ["Ctrl+K", "Connect to a server"], ["Ctrl+Q", "Close the window"]]
    }]

    anchors.fill: parent
    visible: sheet.shown || card.opacity > 0

    Rectangle {
        anchors.fill: parent
        color: Theme.scrim
        opacity: sheet.shown ? 0.6 : 0

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: sheet.shown = false
            onWheel: (wheel) => {
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.durShort
            }

        }

    }

    Rectangle {
        id: card

        readonly property bool two: sheet.width >= Theme.dp(760)

        anchors.centerIn: parent
        width: Math.min(parent.width - Theme.dp(40), card.two ? Theme.dp(820) : Theme.dp(430))
        height: Math.min(parent.height - Theme.dp(40), flow.implicitHeight + Theme.dp(48))
        radius: Wear.corner
        color: Theme.bgHigh
        border.width: 1
        border.color: Theme.alpha(Theme.text, 0.1)
        opacity: sheet.shown ? 1 : 0

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
        }

        Flickable {
            id: scroll

            anchors.fill: parent
            anchors.margins: Theme.dp(24)
            contentHeight: flow.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            Grid {
                id: flow

                width: scroll.width
                columns: card.two ? 2 : 1
                columnSpacing: Theme.dp(36)
                rowSpacing: Theme.dp(22)

                Repeater {
                    model: sheet.groups

                    delegate: Column {
                        id: group

                        required property var modelData

                        width: card.two ? (flow.width - flow.columnSpacing) / 2 : flow.width
                        spacing: Theme.dp(7)

                        LText {
                            role: "titleMedium"
                            text: Tr.t(group.modelData.name)
                            color: Theme.accent
                        }

                        Repeater {
                            model: group.modelData.keys

                            delegate: Item {
                                id: line

                                required property var modelData

                                width: group.width
                                height: Math.max(keyText.implicitHeight, what.implicitHeight)

                                LText {
                                    id: keyText

                                    width: Theme.dp(132)
                                    role: "bodySmall"
                                    text: Tr.t(line.modelData[0])
                                    color: Theme.subtext
                                    elide: Text.ElideRight
                                }

                                LText {
                                    id: what

                                    anchors.left: keyText.right
                                    anchors.leftMargin: Theme.dp(10)
                                    anchors.right: parent.right
                                    role: "bodyMedium"
                                    text: Tr.t(line.modelData[1])
                                    wrapMode: Text.Wrap
                                }

                            }

                        }

                    }

                }

            }

        }

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.durShort
            }

        }

    }

}
