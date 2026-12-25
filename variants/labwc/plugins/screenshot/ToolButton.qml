// A button of the editor: an icon, or an icon and a word. `on`: the one in use; `accent`: filled.
import QtQuick
import "root:/settings"
import "root:/i18n"

Rectangle {
    id: b
    required property var theme
    property string icon: ""
    property string label: ""
    property string name: b.label            // what a screen reader says
    property bool on: false
    property bool accent: false
    readonly property alias hovered: hover.hovered
    signal pressed()
    width: b.label === "" ? 38 : row.implicitWidth + 26
    height: 38
    radius: 10
    opacity: b.enabled ? 1 : 0.35
    color: b.accent ? (hover.hovered ? Qt.lighter(b.theme.accentPrimary, 1.12) : b.theme.accentPrimary)
         : b.on ? Qt.alpha(b.theme.accentPrimary, 0.24) : hover.hovered ? b.theme.bgHover : "transparent"
    border.width: b.on ? 1 : 0
    border.color: b.theme.accentPrimary
    Accessible.role: Accessible.Button
    Accessible.name: Tr.maybe(b.name)
    Accessible.onPressAction: b.pressed()
    readonly property color ink: b.accent ? (b.theme.accentPrimary.hslLightness > 0.55 ? "#101010" : "#ffffff")
                                          : b.on ? b.theme.accentPrimary : b.theme.textPrimary
    Row {
        id: row
        anchors.centerIn: parent
        spacing: 8
        Text { visible: b.icon !== ""; anchors.verticalCenter: parent.verticalCenter; text: b.icon; color: b.ink; font.family: AequalynSettings.monoFont; font.pixelSize: 18 }
        Text { visible: b.label !== ""; anchors.verticalCenter: parent.verticalCenter; text: Tr.maybe(b.label); color: b.ink; font.family: AequalynSettings.uiFont; font.pixelSize: 13; font.bold: b.accent }
    }
    HoverHandler { id: hover; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: b.pressed() }
}
