// The tabs of a keyboard-first panel: one row of joined buttons, the chosen one filled with
// the accent, as Notification history first drew them. Used for the KitPanel's chips and the
// Applications menu's categories, so every central panel picks its parts the same way.
// `options` are strings or { key, label } objects; a click emits `chosen(key)`. A row wider
// than the panel scrolls sideways and keeps the chosen tab in sight.
import QtQuick
import QtQuick.Layouts
import "root:/i18n"

Rectangle {
    id: tabs
    // off when a community plugin placed it: its texts stay as its creator wrote them (Tr.ours)
    property bool translated: Tr.ours(tabs)
    property var options: []
    property var current
    property var theme: null
    property string font: ""
    signal chosen(var key)

    readonly property color c_text: theme ? theme.textPrimary : "#e0e0e0"
    readonly property color c_accent: theme ? theme.accentPrimary : "#7aa2f7"
    readonly property color c_ink: theme ? theme.bgBase : "#141414"
    function tint(c, a) { return Qt.rgba(c.r, c.g, c.b, a) }
    function keyAt(i) { const o = tabs.options[i]; return typeof o === "object" ? o.key : o }
    function labelAt(i) {
        const o = tabs.options[i]
        return typeof o !== "object" ? String(o) : String(o.label !== undefined ? o.label : o.key)
    }

    implicitHeight: tabs.options.length === 0 ? 0 : 36
    radius: 8
    color: tabs.tint(tabs.c_text, 0.04)
    border.width: 1
    border.color: tabs.tint(tabs.c_text, 0.09)

    Flickable {
        id: flick
        anchors.fill: parent
        anchors.margins: 3
        contentWidth: row.width
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.HorizontalFlick
        // the chosen tab stays in sight as Tab steps along
        function reveal() {
            const it = rep.itemAt(tabs.options.findIndex((o, i) => tabs.keyAt(i) === tabs.current))
            if (!it) return
            if (it.x < contentX) contentX = it.x
            else if (it.x + it.width > contentX + width) contentX = it.x + it.width - width
        }
        Connections {
            target: tabs
            function onCurrentChanged() { Qt.callLater(flick.reveal) }
        }

        // each tab as wide as its name, sharing what is left when they fit
        RowLayout {
            id: row
            height: flick.height
            width: Math.max(flick.width, implicitWidth)
            spacing: 2
            Repeater {
                id: rep
                model: tabs.options
                delegate: Rectangle {
                    id: opt
                    required property var modelData
                    required property int index
                    readonly property var key: tabs.keyAt(opt.index)
                    readonly property bool on: key === tabs.current
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumWidth: Math.max(72, label.implicitWidth + 26)
                    Layout.preferredWidth: Layout.minimumWidth
                    radius: 6
                    color: opt.on ? tabs.c_accent : (area.containsMouse ? tabs.tint(tabs.c_text, 0.08) : "transparent")
                    Behavior on color { ColorAnimation { duration: 90 } }
                    Accessible.role: Accessible.PageTab
                    Accessible.name: label.text
                    Accessible.checked: opt.on
                    Text {
                        id: label
                        anchors.centerIn: parent
                        text: Tr.maybeIf(tabs.translated, tabs.labelAt(opt.index))
                        color: opt.on ? tabs.c_ink : tabs.c_text
                        opacity: opt.on ? 1 : 0.8
                        font.family: tabs.font
                        font.pixelSize: 11
                        font.weight: opt.on ? Font.DemiBold : Font.Normal
                    }
                    MouseArea {
                        id: area
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: tabs.chosen(opt.key)
                    }
                }
            }
        }
    }
}
