// "More options": the settings most people never need, folded away behind a
// hairline and small fold header.
import QtQuick
import QtQuick.Layouts
import "root:/i18n"

ColumnLayout {
    id: m
    // off when a community plugin placed it: its texts stay as its creator wrote them (Tr.ours)
    property bool translated: Tr.ours(m)
    property string title: "More options"
    property bool open: false
    // the search opens a fold to show a setting inside it (CcPage.reveal)
    readonly property bool ccMore: true
    default property alias content: body.data

    Layout.fillWidth: true
    spacing: 8

    Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Cc.alpha(Cc.theme.textPrimary, 0.07) }
    Item {
        id: moreHead
        Layout.fillWidth: true
        implicitHeight: 24
        Row {
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Text {
                text: m.open ? "▾" : "▸"
                color: Cc.theme.textMuted
                font.family: Cc.mono
                font.pixelSize: 10
                opacity: 0.7
                anchors.verticalCenter: parent.verticalCenter
            }
            Text {
                width: Math.min(implicitWidth, Math.max(0, moreHead.width - 20))
                elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                text: Tr.maybeIf(m.translated, m.title)
                color: area.containsMouse ? Cc.theme.textPrimary : Cc.theme.textSecondary
                font.family: Cc.sans
                font.pixelSize: 11
                opacity: 0.75
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: m.open = !m.open
        }
    }
    ColumnLayout {
        id: body
        visible: m.open
        Layout.fillWidth: true
        spacing: 6
    }
}
