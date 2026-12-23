// A one-line text field, with a quiet frame.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import "root:/i18n"

Rectangle {
    id: f
    // off when a community plugin placed it: its texts stay as its creator wrote them (Tr.ours)
    property bool translated: Tr.ours(f)
    readonly property bool ccPart: true
    // inside a card or a tile a page drew: the small size it was made for (Cc.inCard)
    property bool small: false
    Component.onCompleted: f.small = Cc.inCard(f)
    property alias text: input.text
    property string placeholder: ""
    property int inputWidth: 0
    property int echoMode: TextInput.Normal
    signal accepted()
    // something is being typed here (the focus is on the input inside, never on the frame)
    readonly property bool editing: input.activeFocus

    function forceInput() { input.forceActiveFocus(); }
    implicitHeight: small ? 34 : 42
    // room for the placeholder in any language (up to 360), never under the width asked for
    implicitWidth: Math.max(inputWidth > 0 ? inputWidth : 220, Math.min(360, Math.ceil(hintText.implicitWidth) + 30))
    radius: small ? 6 : 10
    color: Cc.alpha(Cc.theme.textPrimary, 0.05)
    border.width: 1
    border.color: Cc.alpha(Cc.theme.textPrimary, input.activeFocus ? 0.28 : 0.08)
    Behavior on border.color { ColorAnimation { duration: 90 } }


    MouseArea {
        anchors.fill: parent
        onClicked: input.forceActiveFocus()
    }
    TextInput {
        id: input
        echoMode: f.echoMode
        anchors.left: parent.left
        anchors.leftMargin: f.small ? 10 : 14
        anchors.right: parent.right
        anchors.rightMargin: f.small ? 10 : 14
        anchors.verticalCenter: parent.verticalCenter
        color: Cc.theme.textPrimary
        selectionColor: Cc.theme.accentPrimary
        selectedTextColor: Cc.theme.bgBase
        font.family: Cc.sans
        font.pixelSize: f.small ? 12 : 14
        clip: true
        selectByMouse: true
        Keys.onReturnPressed: f.accepted()
        Keys.onEnterPressed: f.accepted()

        Text {
            id: hintText
            anchors.verticalCenter: parent.verticalCenter
            width: input.width
            elide: Text.ElideRight
            visible: input.text === "" && !input.activeFocus
            text: Tr.maybeIf(f.translated, f.placeholder)
            color: Cc.alpha(Cc.theme.textPrimary, 0.4)
            font: input.font
        }
    }
}
