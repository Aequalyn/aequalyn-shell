// A setting that is on or off, or one of a few to pick from: a click turns it on or
// off; its arrow (when it has a page) opens that page.
import QtQuick
import QtQuick.Layouts
import Quickshell
import "root:/i18n"

Rectangle {
    id: tile
    property string glyph: ""
    // the title is a name someone gave (a network, a VPN): shown as it is, never translated
    property bool named: false
    property string title: ""
    property string sub: ""
    property bool on: false
    property bool hasMore: false        // it has a page in the control center
    signal toggled()
    signal more()
    Layout.fillWidth: true
    implicitHeight: 54
    radius: 10
    color: on ? Quick.theme.bgSelected : (tileArea.containsMouse && enabled ? Quick.theme.bgHover : Quick.theme.bgSurface)
    border.width: 1
    border.color: on ? Quick.theme.accentPrimary : Quick.theme.bgBorder
    opacity: enabled ? 1 : 0.45
    Behavior on color { ColorAnimation { duration: 140 } }
    Accessible.role: Accessible.CheckBox
    Accessible.name: title
    Accessible.checked: on
    readonly property color ink: Quick.theme.textPrimary

    MouseArea {
        id: tileArea
        anchors.fill: parent
        hoverEnabled: true
        enabled: tile.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: tile.toggled()
    }
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 12
        anchors.rightMargin: 4
        spacing: 10
        Text {
            text: Tr.maybe(tile.glyph)
            color: Quick.theme.accentPrimary
            font.family: Quick.mono
            font.pixelSize: 18
        }
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 0
            Text {
                text: tile.named ? tile.title : Tr.maybe(tile.title)
                color: tile.ink
                font.family: Quick.sans
                font.pixelSize: 12
                font.bold: tile.on
                elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                Layout.fillWidth: true
            }
            Text {
                visible: tile.sub !== ""
                text: Tr.maybe(tile.sub)
                color: tile.on ? Quick.theme.accentPrimary : Quick.theme.textMuted
                font.family: Quick.sans
                font.pixelSize: 10
                elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                Layout.fillWidth: true
            }
        }
        Rectangle {
            visible: tile.hasMore
            Layout.preferredWidth: 26
            Layout.preferredHeight: 40
            radius: 9
            color: moreArea.containsMouse ? Quick.theme.bgHover : "transparent"
            Accessible.role: Accessible.Button
            Accessible.name: tile.title + " settings"
            Text {
                anchors.centerIn: parent
                text: Tr.maybe("\u{F0142}")
                color: tile.ink
                font.family: Quick.mono
                font.pixelSize: 15
            }
            MouseArea {
                id: moreArea
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: tile.more()
            }
        }
    }
}
