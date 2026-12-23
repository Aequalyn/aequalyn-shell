// A page's sub pages: their names in a row, the open one underlined in the accent. They are
// as wide as their words, and go on to a second line when a language needs more room.
import QtQuick
import QtQuick.Layouts
import "root:/i18n"

Item {
    id: tabs
    // off when a community plugin placed it: its texts stay as its creator wrote them (Tr.ours)
    property bool translated: Tr.ours(tabs)
    property var options: []        // [{ key, label }]
    property var current
    signal chosen(var key)

    Layout.fillWidth: true
    implicitHeight: flow.implicitHeight

    Rectangle {
        anchors.bottom: parent.bottom
        width: parent.width
        height: 1
        color: Cc.alpha(Cc.theme.textPrimary, 0.09)
    }
    Flow {
        id: flow
        width: parent.width
        spacing: 26
        Repeater {
            model: tabs.options
            delegate: Item {
                id: tabItem
                required property var modelData
                readonly property bool on: modelData.key === tabs.current
                width: Math.min(implicitWidth, flow.width)
                implicitWidth: strong.implicitWidth
                implicitHeight: 38
                Accessible.role: Accessible.PageTab
                Accessible.name: label.text
                Accessible.checked: on
                // as wide as its bold words, so nothing moves when it is picked
                Text { id: strong; visible: false; text: label.text; font.family: Cc.sans; font.pixelSize: 14; font.weight: Font.DemiBold }
                Text {
                    id: label
                    y: 6
                    width: parent.width
                    elide: Text.ElideRight
                    text: Tr.maybeIf(tabs.translated, String(tabItem.modelData.label))
                    color: tabItem.on || area.containsMouse ? Cc.theme.textPrimary : Cc.quiet
                    font.family: Cc.sans
                    font.pixelSize: 14
                    font.weight: tabItem.on ? Font.DemiBold : Font.Normal
                }
                Rectangle {
                    visible: tabItem.on
                    anchors.bottom: parent.bottom
                    width: parent.width
                    height: 2
                    color: Cc.theme.accentPrimary
                }
                MouseArea {
                    id: area
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: tabs.chosen(tabItem.modelData.key)
                }
            }
        }
    }
}
