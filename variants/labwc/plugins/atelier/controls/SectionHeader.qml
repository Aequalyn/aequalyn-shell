// A topic's title with an optional explanation underneath, and a hairline above it.
import QtQuick
import QtQuick.Layouts
import "root:/settings"
import "root:/settings/center"
import "root:/i18n"

ColumnLayout {
    id: header
    property var theme
    property string font: AequalynSettings.monoFont
    property string text: ""
    property string sub: ""

    Layout.fillWidth: true
    Layout.topMargin: 12
    spacing: 6

    Rectangle {
        visible: !Cc.leads(header)
        Layout.fillWidth: true
        Layout.bottomMargin: 16
        implicitHeight: 1
        color: Cc.alpha(Cc.theme.textPrimary, 0.09)
    }
    Text {
        text: Tr.maybe(header.text)
        color: Cc.theme.textPrimary
        font.family: Cc.sans
        font.pixelSize: Cc.topicSize
        font.weight: Font.DemiBold
        wrapMode: Text.Wrap
        Layout.fillWidth: true
    }
    Text {
        visible: header.sub !== ""
        text: Tr.maybe(header.sub)
        color: Cc.quiet
        font.family: Cc.sans
        font.pixelSize: Cc.hintSize
        lineHeight: 1.2
        wrapMode: Text.Wrap
        Layout.fillWidth: true
        Layout.maximumWidth: 820
    }
}
