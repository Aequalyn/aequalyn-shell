// One part of a free bar (left, center or right): its widgets with the bar's shape behind
// them, as long as they need and at its own size. BarFree.qml puts it in a window of its own,
// and in the arranging view.
import QtQuick
import "root:/settings"
import "root:/i18n"
import "root:/style/BarFree.js" as Free

Item {
    id: part
    required property string region
    required property var bar            // Bar.qml
    property var screen
    property real size: AequalynSettings.barFree.parts[region].size / 100
    // the widgets' own length, and the most there is room for: past that they scroll
    property real limit: screen ? screen.width : 1920
    readonly property real room: Math.max(80, limit / size - 2 * bar.sectionMargin)
    readonly property bool empty: sec.row.width < 2
    readonly property real naturalW: Math.ceil(Math.min(sec.row.width, room)) + 2 * bar.sectionMargin
    readonly property real naturalH: bar.bandThickness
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
            const x = slot.mapToItem(sec.row, pos.x, pos.y).x
            let to = 0
            for (const c of sec.row.children) if (c.index !== undefined && c.visible && x > c.x + c.width / 2) to = c.index + 1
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
            width: 2; radius: 1
            height: parent.height - 10
            y: 5
            color: part.bar.theme.accentPrimary
            x: {
                let at = 0
                for (const c of sec.row.children) if (c.index !== undefined && c.visible && c.index < band.hoverIndex) at = c.x + c.width
                return sec.x + at
            }
        }

        BarDecor {
            anchors.fill: parent
            visible: part.bar.styled && !part.empty
            z: -1
            theme: part.bar.theme
            look: part.bar.look
            barSize: part.bar.barSize
            edgeAtStart: true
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
            region: part.region; bar: part.bar; band: band; screen: part.screen
            x: part.bar.sectionMargin
            width: part.naturalW - 2 * part.bar.sectionMargin
            height: parent.height
        }
    }
    function scrollBy(d) { sec.scrollBy(d) }
}
