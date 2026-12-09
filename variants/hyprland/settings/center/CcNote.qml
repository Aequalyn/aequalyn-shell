// A line of quiet explanation under a section, at the small hint size, in the desktop's
// language (i18n/Tr.qml) when there is a translation for it.
import QtQuick
import QtQuick.Layouts
import "root:/i18n"

Item {
    id: note
    // off when a community plugin placed it: its texts stay as its creator wrote them (Tr.ours)
    property bool translated: Tr.ours(note)
    property string text: ""
    property color color: Cc.theme.textMuted
    opacity: 0.55
    implicitWidth: label.implicitWidth
    implicitHeight: label.implicitHeight
    Layout.fillWidth: true
    // in a section's group: room of its own beside the rows
    readonly property bool grouped: Cc.inGroup(note)
    readonly property bool roomy: Cc.inGroupBody(note)
    Layout.leftMargin: roomy ? 10 : 0
    Layout.rightMargin: roomy ? 10 : 0
    Layout.topMargin: roomy ? 6 : 0
    Layout.bottomMargin: roomy ? 6 : 0

    Text {
        id: label
        width: note.width
        text: Tr.maybeIf(note.translated, note.text)
        color: note.color
        font.family: Cc.sans
        font.pixelSize: 10
        wrapMode: Text.WordWrap
    }
}
