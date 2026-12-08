// A small line over a group in a quick panel ("Players", "Start"), as the Applications
// menu says how many there are. In the desktop's language (i18n/Tr.qml), wrapping when a
// language needs more room.
import QtQuick
import QtQuick.Layouts
import Quickshell
import "root:/i18n"

Item {
    id: ql
    property string text: ""
    Layout.fillWidth: true
    Layout.topMargin: 2
    Layout.bottomMargin: -4
    implicitWidth: label.implicitWidth
    implicitHeight: label.implicitHeight
    Text {
        id: label
        width: ql.width
        text: Tr.maybe(ql.text)
        color: Quick.theme.textMuted
        font.family: Quick.sans
        font.pixelSize: 11
        wrapMode: Text.Wrap
    }
}
