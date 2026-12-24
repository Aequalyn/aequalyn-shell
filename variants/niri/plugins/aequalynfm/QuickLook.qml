import QtQuick
import "root:/plugins/aequalynfm/compat"

// What is picked, large, over the window: Space brings it and puts it away, and the arrows go
// on moving through the folder under it.
Item {
    id: look

    required property var app
    required property var win
    property bool shown: false

    anchors.fill: parent
    visible: look.shown || sheet.opacity > 0

    Rectangle {
        anchors.fill: parent
        color: Theme.scrim
        opacity: look.shown ? 0.6 : 0

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.AllButtons
            onClicked: look.shown = false
            onWheel: (wheel) => {
            }
        }

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.durShort
            }

        }

    }

    Item {
        id: sheet

        anchors.centerIn: parent
        width: Math.min(parent.width - Theme.dp(48), Theme.dp(860))
        height: parent.height - Theme.dp(48)
        opacity: look.shown ? 1 : 0
        scale: look.shown ? 1 : 0.95

        // only while it is up, so nothing plays or loads behind the window
        Loader {
            anchors.fill: parent
            active: look.shown || sheet.opacity > 0

            sourceComponent: PreviewPane {
                app: look.app
                win: look.win
                large: true
            }

        }

        Behavior on opacity {
            NumberAnimation {
                duration: Theme.durShort
            }

        }

        Behavior on scale {
            NumberAnimation {
                duration: Theme.durFastSpatial
                easing.type: Easing.OutCubic
            }

        }

    }

}
