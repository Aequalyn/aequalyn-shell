// One way a part of a look can move, as a card of the Control Center and the Store: a moving
// picture of it on a bit of desktop, its name and one line about it.
import QtQuick
import QtQuick.Layouts
import "../../style/Style.js" as Style
import "../../style/Paint.js" as Paint
import "../../style/live"
import "root:/settings/center"
import "root:/i18n"

Rectangle {
    id: card
    property var look: ({})
    property var pal
    property string edge: "bottom"
    property string words: ""          // shown instead of the shape, when it is the words that move
    property string title: ""
    property string sub: ""
    property bool lit: false
    signal clicked()

    implicitHeight: lines.y + lines.implicitHeight + 12
    radius: 6
    color: lit ? Cc.alpha(Cc.theme.accentPrimary, 0.12)
         : Cc.alpha(Cc.theme.textPrimary, area.containsMouse ? 0.10 : 0.04)
    border.width: 1
    border.color: lit ? Cc.theme.accentPrimary : Cc.alpha(Cc.theme.textPrimary, 0.08)
    Behavior on color { ColorAnimation { duration: 90 } }
    Accessible.role: Accessible.RadioButton
    Accessible.name: card.title + ": " + card.sub
    Accessible.checked: card.lit

    Desk {
        id: desk
        theme: Cc.theme
        x: 8; y: 8
        width: card.width - 16
        height: 84
        Canvas {
            id: body
            visible: card.words === ""
            readonly property int glow: Style.marginFor(card.look)
            readonly property var params: card.pal && width > 2 * glow + 8
                ? Style.params(Object.assign({ opacity: 92, radius: 10 }, card.look), card.pal, width, height, glow, { edge: card.edge }) : null
            x: 14 - glow
            y: 18 - glow
            width: desk.width - 28 + 2 * glow
            height: desk.height - 36 + 2 * glow
            onParamsChanged: requestPaint()
            onPaint: {
                const ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                if (body.params) Paint.paint(ctx, body.params);
            }
            Loader {
                anchors.fill: parent
                active: card.words === "" && !!body.params && Style.isLive(card.look)
                sourceComponent: Live { look: card.look; pal: card.pal; params: body.params }
            }
        }
        Text {
            id: written
            visible: card.words !== ""
            anchors.centerIn: parent
            text: card.words
            color: Cc.theme.textPrimary
            font.family: Cc.sans
            font.pixelSize: 40
            font.weight: Font.Medium
        }
        Loader {
            anchors.fill: written
            active: card.words !== "" && !!card.pal
            sourceComponent: Live { look: card.look; pal: card.pal; subject: written }
        }
    }
    ColumnLayout {
        id: lines
        x: 12
        y: desk.y + desk.height + 10
        width: card.width - 24
        spacing: 2
        Text {
            text: Tr.maybe(card.title)
            color: Cc.theme.textPrimary
            font.family: Cc.sans
            font.pixelSize: 13
            font.weight: Font.DemiBold
            elide: Text.ElideRight
            Layout.fillWidth: true
        }
        Text {
            text: Tr.maybe(card.sub)
            color: Cc.quiet
            font.family: Cc.sans
            font.pixelSize: 11
            wrapMode: Text.Wrap
            maximumLineCount: 2
            elide: Text.ElideRight
            Layout.fillWidth: true
            Layout.minimumHeight: 28
            verticalAlignment: Text.AlignTop
        }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: card.clicked()
    }
}
