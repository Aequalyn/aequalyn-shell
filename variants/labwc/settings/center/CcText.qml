// Several lines of text in a quiet frame, to write in or, with `readOnly`, to read and
// select from. It keeps its height and scrolls inside.
import QtQuick
import QtQuick.Layouts
import "root:/i18n"

Rectangle {
    id: f
    // off when a community plugin placed it: its texts stay as its creator wrote them (Tr.ours)
    property bool translated: Tr.ours(f)
    readonly property bool ccPart: true
    property alias text: input.text
    property alias readOnly: input.readOnly
    property string placeholder: ""
    // letters of one width, unwrapped, for a log
    property bool code: false
    // about how many lines are seen at once
    property int lines: 5
    readonly property bool editing: input.activeFocus
    signal edited()
    function forceInput() { input.forceActiveFocus(); }

    Layout.fillWidth: true
    implicitWidth: 320
    implicitHeight: Math.ceil(metrics.height * lines) + 24
    radius: 10
    color: Cc.alpha(Cc.theme.textPrimary, 0.05)
    border.width: 1
    border.color: Cc.alpha(Cc.theme.textPrimary, input.activeFocus ? 0.28 : 0.08)
    Behavior on border.color { ColorAnimation { duration: 90 } }
    FontMetrics { id: metrics; font: input.font }

    Flickable {
        id: view
        anchors.fill: parent
        anchors.margins: 12
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        contentWidth: f.code ? Math.max(width, input.implicitWidth) : width
        contentHeight: Math.max(height, input.implicitHeight)
        // the line being written stays in sight
        function follow(r) {
            if (r.y < contentY) contentY = r.y;
            else if (r.y + r.height > contentY + height) contentY = r.y + r.height - height;
            if (!f.code) return;
            if (r.x < contentX) contentX = r.x;
            else if (r.x + r.width > contentX + width) contentX = r.x + r.width - width;
        }
        TextEdit {
            id: input
            width: view.contentWidth
            height: view.contentHeight
            textFormat: TextEdit.PlainText
            wrapMode: f.code ? TextEdit.NoWrap : TextEdit.Wrap
            color: f.code ? Cc.quiet : Cc.theme.textPrimary
            selectionColor: Cc.theme.accentPrimary
            selectedTextColor: Cc.theme.bgBase
            font.family: f.code ? Cc.mono : Cc.sans
            font.pixelSize: f.code ? 12 : 14
            selectByMouse: true
            activeFocusOnPress: true
            onCursorRectangleChanged: if (activeFocus) view.follow(cursorRectangle)
            onTextChanged: if (activeFocus) f.edited()
            Accessible.name: f.placeholder
        }
        Text {
            width: view.width
            visible: input.text === "" && !input.activeFocus
            wrapMode: Text.Wrap
            text: Tr.maybeIf(f.translated, f.placeholder)
            color: Cc.alpha(Cc.theme.textPrimary, 0.4)
            font: input.font
        }
    }
    // how far down it is, only when there is more than fits
    Rectangle {
        visible: view.contentHeight > view.height + 1
        anchors.right: parent.right
        anchors.rightMargin: 4
        width: 3
        radius: 1.5
        height: Math.max(20, view.height * view.height / Math.max(1, view.contentHeight))
        y: 12 + (view.height - height) * view.contentY / Math.max(1, view.contentHeight - view.height)
        color: Cc.alpha(Cc.theme.textPrimary, 0.25)
    }
}
