// A wide button: an icon and a word or two. `accent`: filled (the panel's last button,
// to its settings); `on`: one of a few, the one chosen.
import QtQuick
import QtQuick.Layouts
import Quickshell
import "root:/i18n"

Rectangle {
    id: wb
    property string glyph: ""
    property string label: ""
    property bool accent: false
    property bool on: false
    signal clicked()
    Layout.fillWidth: true
    implicitHeight: 40
    // from the words' own width, so a narrower button shrinks them instead of spilling over
    readonly property real glyphRoom: glyphText.visible ? glyphText.implicitWidth + row.spacing : 0
    implicitWidth: glyphRoom + labelText.implicitWidth + 24
    radius: 10
    readonly property bool filled: accent || on
    color: filled ? (wbArea.containsMouse && enabled ? Quick.theme.bgHover : Quick.theme.bgSelected)
         : (wbArea.containsMouse && enabled ? Quick.theme.bgHover : Quick.theme.bgSurface)
    border.width: 1
    border.color: filled ? Quick.theme.accentPrimary : Quick.theme.bgBorder
    opacity: enabled ? 1 : 0.4
    Accessible.role: Accessible.Button
    Accessible.name: label
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8
        Text {
            id: glyphText
            visible: wb.glyph !== ""
            text: Tr.maybe(wb.glyph)
            color: Quick.theme.accentPrimary
            font.family: Quick.mono
            font.pixelSize: 15
            anchors.verticalCenter: parent.verticalCenter
        }
        Text {
            id: labelText
            visible: wb.label !== ""
            width: Math.min(implicitWidth, Math.max(0, wb.width - 24 - wb.glyphRoom))
            elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
            text: Tr.maybe(wb.label)
            color: wb.filled ? Quick.theme.accentPrimary : Quick.theme.textSecondary
            font.family: Quick.sans
            font.pixelSize: 12
            font.bold: wb.filled
            anchors.verticalCenter: parent.verticalCenter
        }
    }
    MouseArea {
        id: wbArea
        anchors.fill: parent
        hoverEnabled: true
        enabled: wb.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: wb.clicked()
    }
}
