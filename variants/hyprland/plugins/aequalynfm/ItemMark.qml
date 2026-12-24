import QtQuick
import "root:/plugins/aequalynfm/compat"

// The plate behind an item, and how it shows that the item is picked, is under the pointer, or
// is where the keys are (Control Center -> Files -> Effects).
Rectangle {
    id: mark

    property bool picked: false
    property bool dropping: false
    property bool current: false
    // the item's own MouseArea
    property var area: null
    // a faint card at rest, and every other row of a list
    property bool card: false
    property bool stripe: false
    readonly property string how: Wear.cfg.select
    readonly property bool under: mark.area !== null && mark.area.enabled && mark.area.containsMouse
    readonly property color ink: Theme.accent

    color: mark.dropping ? Theme.alpha(mark.ink, 0.22)
         : mark.picked && mark.how === "fill" ? Theme.accentContainer
         : mark.picked && mark.how === "glow" ? Theme.alpha(mark.ink, 0.12)
         : mark.card ? Theme.alpha(Theme.text, 0.05)
         : mark.stripe ? Theme.alpha(Theme.text, 0.035) : Theme.alpha(Theme.text, 0)
    border.width: mark.picked && mark.how === "outline" ? Theme.dp(2) : mark.current && !mark.picked ? Theme.dp(2) : 0
    border.color: mark.picked ? mark.ink : Theme.alpha(mark.ink, 0.6)

    Behavior on color {
        ColorAnimation {
            duration: Theme.durShort
        }

    }

    // a soft light around it, thinner outwards
    Repeater {
        model: (mark.picked && mark.how === "glow") || (mark.under && Wear.cfg.hover === "glow") ? 4 : 0

        delegate: Rectangle {
            required property int index

            anchors.fill: parent
            anchors.margins: -index
            radius: mark.radius + index
            color: "transparent"
            border.width: 1
            border.color: Theme.alpha(mark.ink, 0.55 - index * 0.14)
        }

    }

    Rectangle {
        visible: mark.picked && mark.how === "edge"
        x: 0
        anchors.verticalCenter: parent.verticalCenter
        width: Theme.dp(3)
        height: parent.height * 0.6
        radius: width / 2
        color: mark.ink
    }

    Rectangle {
        visible: mark.picked && mark.how === "underline"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        width: parent.width * 0.6
        height: Theme.dp(3)
        radius: height / 2
        color: mark.ink
    }

    HoverLayer {
        area: Wear.cfg.hover === "none" ? null : mark.area
        tint: mark.picked ? Theme.fgAccentContainer : Theme.text
    }

}
