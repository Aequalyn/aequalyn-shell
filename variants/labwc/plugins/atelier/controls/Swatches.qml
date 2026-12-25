// "Label" above ● ● ● ●: a color out of a set of swatches, as the Control Center has it.
import QtQuick
import QtQuick.Layouts
import "root:/settings"
import "root:/settings/center"
import "root:/i18n"

ColumnLayout {
    id: sw
    readonly property bool ccPart: true
    property var theme
    property string font: AequalynSettings.monoFont
    property string label: ""
    property var colors: []
    property string value: ""
    signal picked(string value)

    Layout.fillWidth: true
    spacing: 10

    Text {
        text: Tr.maybe(sw.label)
        color: Cc.theme.textPrimary
        font.family: Cc.sans
        font.pixelSize: Cc.nameSize
        font.weight: Font.DemiBold
        Layout.fillWidth: true
    }
    Flow {
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: sw.colors
            delegate: Rectangle {
                required property string modelData
                readonly property bool on: sw.value.toLowerCase() === modelData.toLowerCase()
                width: 28; height: 28; radius: 14
                color: modelData
                border.width: on ? 2 : 1
                border.color: on ? sw.theme.accentPrimary : sw.theme.bgBorder
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sw.picked(parent.modelData)
                }
            }
        }
    }
}
