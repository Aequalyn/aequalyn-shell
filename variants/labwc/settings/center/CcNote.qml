// A line of quiet explanation under a section, in the desktop's
// language (i18n/Tr.qml) when there is a translation for it.
import QtQuick
import QtQuick.Layouts
import "root:/i18n"

Item {
    id: note
    // off when a community plugin placed it: its texts stay as its creator wrote them (Tr.ours)
    property bool translated: Tr.ours(note)
    readonly property bool ccPart: true
    // inside a card or a tile a page drew: the small size it was made for (Cc.inCard)
    property bool small: false
    Component.onCompleted: note.small = Cc.inCard(note)
    property string text: ""
    property color color: small ? Cc.alpha(Cc.theme.textMuted, 0.55) : Cc.quiet
    implicitWidth: label.implicitWidth
    implicitHeight: label.implicitHeight
    Layout.fillWidth: true

    Text {
        id: label
        width: note.width
        text: Tr.maybeIf(note.translated, note.text)
        color: note.color
        font.family: Cc.sans
        font.pixelSize: note.small ? 10 : Cc.hintSize
        lineHeight: note.small ? 1 : 1.2
        wrapMode: Text.Wrap
    }
}
