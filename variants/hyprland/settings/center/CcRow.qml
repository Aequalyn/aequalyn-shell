// A thing in a list (a network, a device, an app): an icon, its name and state, and
// up to two buttons. Rows are compact: small framed tiles, small buttons and a
// hairline between neighbours. Anything else (a switch) goes inside, before the
// buttons.
import QtQuick
import QtQuick.Layouts
import "root:/i18n"

Rectangle {
    id: r
    // off when a community plugin placed it: its texts stay as its creator wrote them (Tr.ours)
    property bool translated: Tr.ours(r)
    property string icon: ""
    property string iconSource: ""
    property string title: ""
    property string sub: ""
    property string action: ""
    property bool primary: false
    property string action2: ""
    property bool danger2: false
    property bool busy: false
    property bool highlight: false
    property bool clickable: false
    default property alias trailing: tail.data
    signal activated()
    signal activated2()
    signal clicked()

    Layout.fillWidth: true
    implicitHeight: above + Math.max(44, texts.implicitHeight + 2 * inset)
    color: "transparent"
    // one that is in use, or opens on a click, has an edge of its own around it
    readonly property int inset: highlight || clickable ? 10 : 0
    Rectangle {
        visible: r.highlight || r.clickable
        anchors.fill: parent
        anchors.topMargin: r.above
        radius: 10
        color: Cc.alpha(Cc.theme.textPrimary, r.clickable && area.containsMouse ? 0.08 : 0.03)
        border.width: 1
        border.color: r.highlight ? Cc.theme.accentPrimary : Cc.alpha(Cc.theme.textPrimary, 0.08)
    }
    opacity: enabled ? 1 : 0.4
    readonly property bool ccPart: true
    // the pattern (Cc.qml): a row of its section, or a topic of its own on a page
    property var section: null
    readonly property bool lined: !section && !!parent && parent.ccBody === true && !Cc.leads(r)
    readonly property int above: lined ? 24 : 0
    Component.onCompleted: { r.section = Cc.sectionOf(r); if (r.section) r.section.rows++; }
    Component.onDestruction: { try { if (r.section) r.section.rows--; } catch (e) {} }
    // on its own on a page: a hairline above, as a topic has
    Rectangle {
        visible: r.lined
        width: parent.width
        height: 1
        color: Cc.alpha(Cc.theme.textPrimary, 0.09)
    }

    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: r.clickable
        enabled: r.clickable
        cursorShape: Qt.PointingHandCursor
        onClicked: r.clicked()
    }
    RowLayout {
        anchors.fill: parent
        anchors.topMargin: r.above
        anchors.leftMargin: r.inset
        anchors.rightMargin: r.inset
        spacing: 14
        Rectangle {
            visible: r.icon !== "" || r.iconSource !== ""
            Layout.preferredWidth: 40
            Layout.preferredHeight: 40
            radius: 10
            color: r.highlight ? Cc.alpha(Cc.theme.accentPrimary, 0.16) : Cc.alpha(Cc.theme.textPrimary, 0.06)
            border.width: r.highlight ? 1 : 0
            border.color: Cc.theme.accentPrimary
            Image {
                id: pic
                anchors.fill: parent
                anchors.margins: r.iconSource !== "" ? 4 : 0
                visible: r.iconSource !== ""
                source: r.iconSource
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                smooth: true
            }
            Text {
                anchors.centerIn: parent
                visible: r.icon !== "" || (r.iconSource !== "" && pic.status === Image.Error)
                text: r.icon !== "" ? r.icon : r.title.slice(0, 1).toUpperCase()
                color: Cc.theme.accentPrimary
                font.family: r.icon !== "" ? Cc.mono : Cc.sans
                font.pixelSize: 18
            }
        }
        ColumnLayout {
            id: texts
            Layout.fillWidth: true
            spacing: 4
            Text {
                text: Tr.maybeIf(r.translated, r.title)
                color: Cc.theme.textPrimary
                font.family: Cc.sans
                font.pixelSize: Cc.nameSize
                font.weight: Font.DemiBold
                wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight
                Layout.fillWidth: true
            }
            Text {
                visible: r.sub !== ""
                text: Tr.maybeIf(r.translated, r.sub)
                color: Cc.quiet
                font.family: Cc.sans
                font.pixelSize: Cc.hintSize
                lineHeight: 1.2
                wrapMode: Text.Wrap; maximumLineCount: 3; elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }
        RowLayout { id: tail; spacing: 8 }
        CcButton {
            translated: r.translated
            visible: r.action2 !== ""
            text: Tr.maybeIf(r.translated, r.action2)
            danger: r.danger2
            onClicked: r.activated2()
        }
        CcButton {
            translated: r.translated
            visible: r.action !== ""
            text: Tr.maybeIf(r.translated, r.action)
            primary: r.primary
            enabled: !r.busy
            onClicked: r.activated()
        }
    }
}
