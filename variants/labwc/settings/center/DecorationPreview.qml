// Live preview mock of a labwc titlebar.
import QtQuick
import QtQuick.Layouts

Rectangle {
    id: root
    property string layout: "icon:iconify,max,close"
    property bool showTitle: true
    property color titlebarBase: "#f0f7f4"
    property color borderColor: "#1c7d71"
    property color labelColor: "#1a232d"
    property int borderWidth: 2
    property int cornerRadius: 12

    color: "transparent"
    implicitHeight: 70

    Rectangle {
        anchors.fill: parent; anchors.margins: 2; radius: root.cornerRadius
        color: root.titlebarBase; border.color: root.borderColor; border.width: root.borderWidth
        Rectangle { id: bar; anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; height: 28; color: "transparent"
            RowLayout { anchors.fill: parent; anchors.margins: 4; spacing: 4
                Text { Layout.fillWidth: true; text: root.showTitle ? "Window title" : ""; color: root.labelColor; font.pixelSize: 11 }
                Text { text: "—"; color: root.labelColor; font.pixelSize: 11 }
                Text { text: "□"; color: root.labelColor; font.pixelSize: 11 }
                Text { text: "✕"; color: root.labelColor; font.pixelSize: 11 }
            }
        }
    }
}
