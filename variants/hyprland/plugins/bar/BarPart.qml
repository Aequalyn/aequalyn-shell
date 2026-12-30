// One part of a free bar (left, center or right): its widgets with the bar's shape behind
// them, as long as they need, level or vertical, and at its own size. BarFree.qml puts it in a window of its own,
// and in the arranging view.
import QtQuick
import "root:/settings"
import "root:/i18n"
import "root:/style/BarFree.js" as Free

Item {
    id: part
    required property string region
    required property var bar            // Bar.qml
    readonly property bool vertical: AequalynSettings.barFree.parts[region].vertical
    // which half of the screen it is in: its panels open towards the other one
    property bool far: false
    // the bar as this part's widgets see it: the same one, but turned as the part is
    // (one object for good, that looks up its direction each time: the widgets keep it)
    readonly property string side: vertical ? (far ? "right" : "left") : (far ? "bottom" : "top")
    readonly property var facing: part.faced(part.bar)
    function faced(it) {
        const own = { vertical: () => part.vertical, position: () => part.side, atBottom: () => part.side === "bottom",
                      edgeAtStart: () => part.side === "top" || part.side === "left" }
        return new Proxy(it, {
            get: (bar, k) => own.hasOwnProperty(k) ? own[k]() : typeof bar[k] === "function" ? (...a) => bar[k](...a) : bar[k],
            set: (bar, k, v) => { bar[k] = v; return true },
            has: (bar, k) => own.hasOwnProperty(k) || k in bar
        })
    }
    property var screen
    property real size: AequalynSettings.barFree.parts[region].size / 100
    // the widgets' own length, and the most there is room for: past that they scroll
    property real limit: !screen ? 1920 : vertical ? screen.height : screen.width
    readonly property real room: Math.max(80, limit / size - 2 * bar.sectionMargin)
    readonly property real need: vertical ? sec.row.height : sec.row.width
    readonly property bool empty: need < 2
    readonly property real along: Math.ceil(Math.min(need, room)) + 2 * bar.sectionMargin
    readonly property real naturalW: vertical ? bar.bandThickness : along
    readonly property real naturalH: vertical ? along : bar.bandThickness
    implicitWidth: Math.ceil(naturalW * size)
    implicitHeight: Math.ceil(naturalH * size)

    Item {
        id: band
        width: part.naturalW
        height: part.naturalH
        scale: part.size
        transformOrigin: Item.TopLeft

        // dragging a widget: to another place among those of its part. Between parts, and off
        // the bar, is for the Bar page: there is nothing beside a part to drop it on
        property string dragRegion: ""
        property int dragIndex: -1
        property int hoverIndex: -1
        property string hoverRegion: ""
        property var dragSlot: null
        readonly property bool dragging: dragRegion !== "" && dragSlot !== null && dragSlot.dragActive === true
        function startDrag(slot, region, index, plugin) { dragSlot = slot; dragRegion = region; hoverRegion = region; dragIndex = index; hoverIndex = index }
        function trackDrag(slot, pos) {
            const p = slot.mapToItem(sec.row, pos.x, pos.y)
            let to = 0
            for (const c of sec.row.children) if (c.index !== undefined && c.visible && (part.vertical ? p.y > c.y + c.height / 2 : p.x > c.x + c.width / 2)) to = c.index + 1
            hoverIndex = part.region === "left" && to === 0 && slot.modelData !== "appsmenu" && sec.ids[0] === "appsmenu" ? 1 : to
        }
        function finishDrag() {
            const from = dragIndex, to = hoverIndex, region = dragRegion
            dragSlot = null; dragRegion = ""; hoverRegion = ""; dragIndex = -1; hoverIndex = -1
            if (region !== "" && to !== from && to !== from + 1) AequalynSettings.moveBarPlugin(region, from, region, to)
        }
        // where it would land
        Rectangle {
            visible: band.dragging
            z: 10
            radius: 1
            color: part.bar.theme.accentPrimary
            readonly property real at: {
                let at = 0
                for (const c of sec.row.children) if (c.index !== undefined && c.visible && c.index < band.hoverIndex) at = part.vertical ? c.y + c.height : c.x + c.width
                return part.bar.sectionMargin + at
            }
            width: part.vertical ? parent.width - 10 : 2; height: part.vertical ? 2 : parent.height - 10
            x: part.vertical ? 5 : at; y: part.vertical ? at : 5
        }

        BarDecor {
            anchors.fill: parent
            visible: part.bar.styled && !part.empty
            z: -1
            theme: part.bar.theme
            look: part.bar.look
            barSize: part.bar.barSize
            edgeAtStart: !part.far
            vertical: part.vertical
            sections: [sec.row]
            viewports: [sec]
            regionNames: [part.region]
        }
        Rectangle {
            anchors.fill: parent
            visible: !part.bar.styled && !part.empty
            z: -1
            radius: 8
            color: Qt.rgba(part.bar.theme.bgBase.r, part.bar.theme.bgBase.g, part.bar.theme.bgBase.b, AequalynSettings.barOpacity / 100)
        }
        BarSection {
            id: sec
            region: part.region; bar: part.facing; band: band; screen: part.screen
            x: part.vertical ? 0 : part.bar.sectionMargin
            y: part.vertical ? part.bar.sectionMargin : 0
            width: part.vertical ? parent.width : part.along - 2 * part.bar.sectionMargin
            height: part.vertical ? part.along - 2 * part.bar.sectionMargin : parent.height
        }
    }
    function scrollBy(d) { sec.scrollBy(d) }
}
