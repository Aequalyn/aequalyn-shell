// A setting you turn on or off, in plain words, with a small switch.
// `setting` binds it to an AequalynSettings key; otherwise use `checked` and `toggled`.
import QtQuick
import QtQuick.Layouts
import "root:/settings"
import "root:/i18n"

Rectangle {
    id: t
    // off when a community plugin placed it: its texts stay as its creator wrote them (Tr.ours)
    property bool translated: Tr.ours(t)
    property string title: ""
    property string sub: ""
    property string setting: ""
    property bool checked: false
    signal toggled(bool value)

    readonly property bool on: setting !== "" ? !!AequalynSettings[setting] : checked
    function flip(v) {
        if (setting !== "") AequalynSettings.apply(setting, v);
        toggled(v);
    }

    Layout.fillWidth: true
    implicitHeight: above + Math.max(sw.implicitHeight, col.implicitHeight)
    color: "transparent"
    opacity: enabled ? 1 : 0.4
    readonly property bool ccPart: true
    // the pattern (Cc.qml): a row of its section, or a topic of its own on a page
    property var section: null
    readonly property bool lined: !section && !!parent && parent.ccBody === true && !Cc.leads(t)
    readonly property int above: lined ? 24 : 0
    Component.onCompleted: { t.section = Cc.sectionOf(t); if (t.section) t.section.rows++; }
    Component.onDestruction: { try { if (t.section) t.section.rows--; } catch (e) {} }
    // on its own on a page: a hairline above, as a topic has
    Rectangle {
        visible: t.lined
        width: parent.width
        height: 1
        color: Cc.alpha(Cc.theme.textPrimary, 0.09)
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        enabled: t.enabled
        cursorShape: Qt.PointingHandCursor
        onClicked: t.flip(!t.on)
    }
    ColumnLayout {
        id: col
        anchors.left: parent.left
        anchors.right: sw.left
        anchors.rightMargin: Cc.columnGap
        y: t.above + Math.round((t.height - t.above - height) / 2)
        spacing: 4
        Text {
            text: Tr.maybeIf(t.translated, t.title)
            color: Cc.theme.textPrimary
            font.family: Cc.sans
            font.pixelSize: Cc.nameSize
            font.weight: Font.DemiBold
            wrapMode: Text.Wrap
            Layout.fillWidth: true
        }
        Text {
            visible: t.sub !== ""
            text: Tr.maybeIf(t.translated, t.sub)
            color: Cc.quiet
            font.family: Cc.sans
            font.pixelSize: Cc.hintSize
            lineHeight: 1.2
            wrapMode: Text.Wrap
            Layout.fillWidth: true
        }
    }
    CcSwitch {
        id: sw
        anchors.right: parent.right
        anchors.verticalCenter: col.verticalCenter
        enabled: t.enabled
        checked: t.on
        onToggled: v => t.flip(v)
    }
}
