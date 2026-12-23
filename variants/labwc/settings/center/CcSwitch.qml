// An on / off switch.
import QtQuick

Rectangle {
    id: sw
    readonly property bool ccPart: true
    // inside a card or a tile a page drew: the small size it was made for (Cc.inCard)
    property bool small: false
    Component.onCompleted: sw.small = Cc.inCard(sw)
    property bool checked: false
    signal toggled(bool value)

    implicitWidth: small ? 34 : 48
    implicitHeight: small ? 18 : 26
    radius: height / 2
    opacity: enabled ? 1 : 0.45
    color: checked ? Cc.theme.accentPrimary : Cc.alpha(Cc.theme.textPrimary, 0.18)
    Behavior on color { ColorAnimation { duration: 100 } }

    Accessible.role: Accessible.CheckBox
    Accessible.checked: checked

    Rectangle {
        readonly property real m: sw.small ? 3 : 4
        width: sw.height - 2 * m
        height: width
        radius: width / 2
        y: m
        x: sw.checked ? sw.width - width - m : m
        color: sw.checked ? Cc.theme.bgBase : Cc.theme.textPrimary
        opacity: sw.checked ? 1 : 0.7
        Behavior on x { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
    }
    MouseArea {
        anchors.fill: parent
        enabled: sw.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: sw.toggled(!sw.checked)
    }
}
