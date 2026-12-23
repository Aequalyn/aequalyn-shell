// A button, kept compact: quiet and borderless in its
// normal state, a solid accent when `primary`, a red edge for danger and warning.
import QtQuick
import QtQuick.Layouts
import "root:/i18n"

Rectangle {
    id: b
    // off when a community plugin placed it: its texts stay as its creator wrote them (Tr.ours)
    property bool translated: Tr.ours(b)
    readonly property bool ccPart: true
    // inside a card or a tile a page drew: the small size it was made for (Cc.inCard)
    property bool small: false
    Component.onCompleted: b.small = Cc.inCard(b)
    property string text: ""
    property string icon: ""
    property bool primary: false
    property bool danger: false
    property bool warning: false
    signal clicked()

    // from the words' own width, so a button the layout makes narrower shrinks them instead
    readonly property real iconRoom: iconText.visible ? iconText.implicitWidth + row.spacing : 0
    implicitWidth: iconRoom + label.implicitWidth + pad
    readonly property int pad: small ? 16 : 30
    implicitHeight: small ? 24 : 36
    radius: small ? 6 : 10
    color: primary ? Cc.theme.accentPrimary
         : warning || (danger && area.containsMouse) ? Cc.alpha(Cc.theme.accentRed, 0.10)
         : area.containsMouse ? Cc.alpha(Cc.theme.textPrimary, 0.12)
         : Cc.alpha(Cc.theme.textPrimary, small ? 0.04 : 0.09)
    border.width: !primary && (warning || danger) ? 1 : 0
    border.color: Cc.theme.accentRed

    opacity: enabled ? 1 : 0.4
    Behavior on color { ColorAnimation { duration: 90 } }

    Accessible.role: Accessible.Button
    Accessible.name: text

    readonly property color ink: primary ? Cc.theme.bgBase
                                : warning || (danger && area.containsMouse) ? Cc.theme.accentRed
                                : Cc.theme.textPrimary
    Row {
        id: row
        anchors.centerIn: parent
        spacing: b.small ? 5 : 8
        Text {
            id: iconText
            visible: b.icon !== ""
            text: b.icon
            color: b.ink
            font.family: Cc.mono
            font.pixelSize: b.small ? 12 : 15
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            id: label
            visible: b.text !== ""
            width: Math.min(implicitWidth, Math.max(0, b.width - b.pad - b.iconRoom))
            elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
            text: Tr.maybeIf(b.translated, b.text)
            color: b.ink
            opacity: b.primary ? 1 : 0.85
            font.family: Cc.sans
            font.pixelSize: b.small ? 11 : 13
            font.weight: b.primary ? Font.DemiBold : Font.Normal
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: b.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: b.clicked()
    }
}
