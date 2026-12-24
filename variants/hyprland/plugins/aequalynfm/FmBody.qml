import QtQuick
import "root:/plugins/aequalynfm/compat"
import "root:/style"

// A part of the window painted as the bar and the docks are, in the look the window wears
// (Wear.qml). It keeps inside its own frame: what it holds stays `insetX` from its sides and
// `insetY` from its top and bottom.
Item {
    id: part

    // the look, or null for a part that stays plain
    property var look: null
    // how thick its ends and ornaments are
    property int cap: 26
    readonly property bool on: part.look !== null
    readonly property int insetX: part.on ? body.glow + body.reach : 0
    readonly property int insetY: part.on ? body.glow : 0
    // a heavy surface takes a while to paint, so while its size is on the move it is
    // stretched, and painted again once it rests
    property real restW: 0
    property real restH: 0

    function rest() {
        part.restW = Math.round(part.width);
        part.restH = Math.round(part.height);
    }

    visible: part.on
    onWidthChanged: part.restW < 4 ? part.rest() : later.restart()
    onHeightChanged: part.restH < 4 ? part.rest() : later.restart()
    Component.onCompleted: part.rest()

    Timer {
        id: later

        interval: 90
        onTriggered: part.rest()
    }

    PanelBody {
        id: body

        width: part.restW
        height: part.restH
        look: part.look || ({})
        theme: Wear.bodyTheme
        endCap: part.cap
        visible: part.on

        transform: Scale {
            xScale: part.restW > 0 ? part.width / part.restW : 1
            yScale: part.restH > 0 ? part.height / part.restH : 1
        }

    }

}
