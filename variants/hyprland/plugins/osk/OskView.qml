// What the on-screen keyboard shows (Osk.qml puts it on the screen). The keys, which one the
// controller is on, Shift and the symbols come from aequalyn-pad, which owns the keyboard;
// a click on a key is handed back as `pressed(row, col)`.
import QtQuick
import QtQuick.Layouts
import "root:/i18n"

Item {
    id: view
    property var board: ({ open: false, shift: false, symbols: false, row: 1, col: 0, rows: [] })
    property bool pad: true            // the controller is in use: its buttons are shown
    property color c_bg: "#141f22"
    property color c_key: "#1c2a2d"
    property color c_text: "#e0e1e5"
    property color c_muted: "#6c7274"
    property color c_accent: "#4fc1b0"
    property string font: "Inter"
    readonly property real unit: Math.min(78, (width - 48) / 11.4)
    signal pressed(int row, int col)

    implicitHeight: col.implicitHeight + 40

    Rectangle {
        anchors.fill: parent
        radius: 20
        color: view.c_bg
        border.width: 1
        border.color: Qt.rgba(view.c_text.r, view.c_text.g, view.c_text.b, 0.10)
    }

    Column {
        id: col
        anchors.centerIn: parent
        spacing: 8
        Repeater {
            model: view.board.rows || []
            delegate: Row {
                id: keyRow
                required property int index
                required property var modelData
                anchors.horizontalCenter: parent.horizontalCenter
                spacing: 8
                Repeater {
                    model: keyRow.modelData
                    delegate: Rectangle {
                        id: key
                        required property int index
                        required property var modelData
                        readonly property bool current: view.board.row === keyRow.index && view.board.col === key.index
                        readonly property bool lit: (modelData.put === "[shift]" && view.board.shift)
                                                    || (modelData.put === "[symbols]" && view.board.symbols)
                        width: view.unit * modelData.w + 8 * (modelData.w - 1)
                        height: view.unit * 0.82
                        radius: 10
                        color: key.current ? view.c_accent
                             : key.lit ? Qt.rgba(view.c_accent.r, view.c_accent.g, view.c_accent.b, 0.28)
                             : area.containsMouse ? Qt.lighter(view.c_key, 1.25) : view.c_key
                        scale: key.current ? 1.06 : 1
                        Behavior on scale { NumberAnimation { duration: 90 } }
                        Text {
                            anchors.centerIn: parent
                            text: Tr.maybe(key.modelData.label)
                            color: key.current ? view.c_bg : view.c_text
                            font.family: view.font
                            font.pixelSize: key.modelData.label.length > 1 ? 17 : 24
                            font.weight: key.current ? Font.DemiBold : Font.Normal
                        }
                        MouseArea {
                            id: area
                            anchors.fill: parent
                            hoverEnabled: true
                            onClicked: view.pressed(keyRow.index, key.index)
                        }
                    }
                }
            }
        }
        Row {   // the controller's buttons, while it is in use
            visible: view.pad
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 22
            topPadding: 6
            Repeater {
                model: [["A", "Type"], ["B", "Close"], ["X", "Space"], ["Select", "Erase"], ["LB", "Shift"], ["RB", "Symbols"], ["Start", "Send"]]
                delegate: Row {
                    required property var modelData
                    spacing: 7
                    Rectangle {
                        width: Math.max(26, hint.implicitWidth + 14); height: 26; radius: 13
                        color: Qt.rgba(view.c_text.r, view.c_text.g, view.c_text.b, 0.12)
                        Text { id: hint; anchors.centerIn: parent; text: Tr.maybe(modelData[0]); color: view.c_text
                               font.family: view.font; font.pixelSize: 12; font.weight: Font.DemiBold }
                    }
                    Text { anchors.verticalCenter: parent.verticalCenter; text: Tr.maybe(modelData[1]); color: view.c_muted
                           font.family: view.font; font.pixelSize: 14 }
                }
            }
        }
    }
}
