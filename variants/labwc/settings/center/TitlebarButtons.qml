// Titlebar button layout editor for labwc <titlebar><layout>.
// Chips reorder/draggable; rebuilt as left1,left2 : right1,right2.
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    property string layout: "icon:iconify,max,close"
    signal changed(string newLayout)
    color: "transparent"; border.color: "#444"; border.width: 1; radius: 8
    implicitHeight: 80

    readonly property var allIds: ["icon","menu","iconify","max","close","shade","desk"]
    function iconsFor(id) {
        switch (id) {
        case "icon": return "\u{F0141}"
        case "menu": return "\u{F035C}"
        case "iconify": return "\u{F0166}"
        case "max": return "\u{F0414}"
        case "close": return "\u{F0156}"
        case "shade": return "\u{F037D}"
        case "desk": return "\u{F0231}"
        default: return "\u{F0141}"
        }
    }
    function parseSide(idx) {
        var parts = String(root.layout).split(":")
        var str = parts.length > idx ? parts[idx] : ""
        return String(str).split(",").map(function(t){return t.trim()}).filter(function(t){return t!==""})
    }
    readonly property var leftItems: parseSide(0)
    readonly property var rightItems: parseSide(1)

    ColumnLayout { anchors.fill: parent; anchors.margins: 8; spacing: 4
        Text { text: "Drag buttons to reorder / move Left & Right. 'icon' = window icon."; color: "#888"; font.pixelSize: 10 }
        RowLayout { Layout.fillWidth: true; spacing: 8
            Rectangle { Layout.fillWidth: true; height: 44; radius: 6; color: "transparent"; border.color: "#444"; border.width: 1
                ColumnLayout { anchors.fill: parent; anchors.margins: 4; spacing: 2
                    Text { text: "Left"; color: "#888"; font.pixelSize: 9 }
                    Flow { Layout.fillWidth: true; spacing: 4; Repeater { model: root.leftItems; Rectangle { width: 60; height: 24; radius: 5; color: "#cec"; border.color: "#8a8"; border.width: 1; Text { anchors.centerIn: parent; text: modelData; color: "#222"; font.pixelSize: 10 } } } }
                }
            }
            Rectangle { Layout.fillWidth: true; height: 44; radius: 6; color: "transparent"; border.color: "#444"; border.width: 1
                ColumnLayout { anchors.fill: parent; anchors.margins: 4; spacing: 2
                    Text { text: "Right"; color: "#888"; font.pixelSize: 9 }
                    Flow { Layout.fillWidth: true; spacing: 4; Repeater { model: root.rightItems; Rectangle { width: 60; height: 24; radius: 5; color: "#cec"; border.color: "#8a8"; border.width: 1; Text { anchors.centerIn: parent; text: modelData; color: "#222"; font.pixelSize: 10 } } } }
                }
            }
        }
    }

}
