// A question and what answers it: a short title and an optional hint on the left, the
// settings beside them (Cc.qml, the pattern). A section that holds a gallery or a preview
// keeps the whole width for it, with the title above. Previews are never framed here.
import QtQuick
import QtQuick.Layouts
import "root:/i18n"

ColumnLayout {
    id: sec
    // off when a community plugin placed it: its texts stay as its creator wrote them (Tr.ours)
    property bool translated: Tr.ours(sec)
    property string title: ""
    property string hint: ""
    default property alias content: body.data

    // rows find their section through this (Cc.sectionOf), and count themselves in
    readonly property bool ccSection: true
    property int rows: 0
    // the title beside the settings; a page can say so itself for a section of its own rows
    property bool beside: true
    property bool plain: true
    readonly property int topic: sec.beside && sec.plain && words.shown ? Cc.topicWidth(sec.width) : 0
    property var watched: []
    // a long explanation reads better across the settings' width than down a thin column
    readonly property string said: Tr.maybeIf(sec.translated, sec.hint)
    readonly property bool wordy: sec.topic > 0 && sec.said.length > 130
    function look() {
        const boxes = [];
        sec.plain = Cc.onlySettings(body, boxes);
        for (const b of boxes) if (sec.watched.indexOf(b) < 0) { sec.watched.push(b); b.childrenChanged.connect(sec.lookSoon); }
    }
    function lookSoon() { Qt.callLater(sec.look); }
    Component.onCompleted: sec.look()
    // a hairline above, but not over the first thing on a page, nor between side by side ones
    readonly property bool lined: !(sec.parent && sec.parent.columns > 1) && !/^QQuickRowLayout|^QQuick(Row|Flow)[(_]/.test(String(sec.parent)) && !Cc.leads(sec)

    Layout.fillWidth: true
    spacing: 0

    Rectangle {
        visible: sec.lined
        Layout.fillWidth: true
        Layout.bottomMargin: 24
        implicitHeight: 1
        color: Cc.alpha(Cc.theme.textPrimary, 0.09)
    }
    Item {
        id: frame
        readonly property bool ccPart: true
        Layout.fillWidth: true
        implicitHeight: sec.topic > 0 ? Math.max(words.implicitHeight, body.y + body.implicitHeight) : body.y + body.implicitHeight
        ColumnLayout {
            id: words
            readonly property bool shown: sec.title !== "" || sec.hint !== ""
            visible: shown
            width: sec.topic > 0 ? sec.topic : frame.width
            spacing: 6
            Text {
                visible: sec.title !== ""
                text: Tr.maybeIf(sec.translated, sec.title)
                color: Cc.theme.textPrimary
                font.family: Cc.sans
                font.pixelSize: Cc.topicSize
                font.weight: Font.DemiBold
                wrapMode: Text.Wrap
                Layout.fillWidth: true
            }
            Text {
                visible: sec.hint !== "" && !sec.wordy
                text: sec.said
                color: Cc.quiet
                font.family: Cc.sans
                font.pixelSize: Cc.hintSize
                lineHeight: 1.2
                wrapMode: Text.Wrap
                Layout.fillWidth: true
                Layout.maximumWidth: 820
            }
        }
        Text {
            id: wide
            visible: sec.wordy
            x: body.x
            y: 2
            width: Math.min(body.width, 820)
            text: sec.wordy ? sec.said : ""
            color: Cc.quiet
            font.family: Cc.sans
            font.pixelSize: Cc.hintSize
            lineHeight: 1.2
            wrapMode: Text.Wrap
        }
        ColumnLayout {
            id: body
            x: sec.topic > 0 ? sec.topic + Cc.columnGap : 0
            y: sec.wordy ? wide.y + wide.implicitHeight + 16 : sec.topic > 0 || !words.shown ? 0 : words.implicitHeight + 14
            width: frame.width - x
            spacing: sec.rows > 0 ? 22 : 12
            onChildrenChanged: sec.lookSoon()
        }
    }
}
