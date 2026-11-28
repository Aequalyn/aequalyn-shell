// A draggable map of niri's outputs. Positions are kept in logical pixels,
// exactly as niri's `output { position x= y= }` expects; the tile geometry is
// only a scaled drawing. Drop a screen where you want it, then Apply.
import QtQuick
import Quickshell
import "root:/plugins/monitorManager"

Item {
    id: map
    property var monitors: MonitorServiceNiri.monitors || []
    property var edits: ({})
    signal moved(string name, real x, real y)
    property real pad: 20
    readonly property real scaleFactor: {
        const box = map.bounds();
        if (box.w <= 0 || box.h <= 0) return 0.2;
        return Math.min((map.width - map.pad * 2) / box.w, (map.height - map.pad * 2) / box.h);
    }

    function value(m, key, fallback) {
        const e = map.edits[m.name] || {};
        return e[key] !== undefined ? e[key] : fallback;
    }
    // Scale and origin come from niri's original layout, never from edits:
    // using edited positions makes the scale shrink as you drag and the same
    // mouse movement keeps growing the logical coordinates (runaway drag).
    function bounds() {
        if (map.monitors.length === 0) return { x: 0, y: 0, w: 1920, h: 1080 };
        let minX = Infinity, minY = Infinity, maxX = -Infinity, maxY = -Infinity;
        for (const m of map.monitors) {
            const x = Number(m.x), y = Number(m.y);
            minX = Math.min(minX, x); minY = Math.min(minY, y);
            maxX = Math.max(maxX, x + Number(m.width));
            maxY = Math.max(maxY, y + Number(m.height));
        }
        return { x: minX, y: minY, w: Math.max(1, maxX - minX), h: Math.max(1, maxY - minY) };
    }
    function xFor(m) {
        const b = map.bounds();
        return map.pad + (Number(map.value(m, "x", m.x)) - b.x) * map.scaleFactor;
    }
    function yFor(m) {
        const b = map.bounds();
        return map.pad + (Number(map.value(m, "y", m.y)) - b.y) * map.scaleFactor;
    }
    // Keep a tile at least partly on the map: once it is fully outside, its
    // MouseArea follows it and there is nothing left to grab to drag it back.
    function clampX(x) {
        const b = map.bounds(), s = map.scaleFactor;
        if (s <= 0) return x;
        let px = map.pad + (x - b.x) * s;
        px = Math.max(0, Math.min(map.width - 40, px));
        return b.x + (px - map.pad) / s;
    }
    function clampY(y) {
        const b = map.bounds(), s = map.scaleFactor;
        if (s <= 0) return y;
        let py = map.pad + (y - b.y) * s;
        py = Math.max(0, Math.min(map.height - 30, py));
        return b.y + (py - map.pad) / s;
    }
    function setPos(name, x, y) {
        const n = Object.assign({}, map.edits);
        n[name] = Object.assign({}, n[name] || {}, {
            x: Math.round(map.clampX(x) / 10) * 10,
            y: Math.round(map.clampY(y) / 10) * 10
        });
        map.edits = n;
        map.moved(name, n[name].x, n[name].y);
    }

    function clampExisting() {
        for (const m of map.monitors) {
            const x = Number(map.value(m, "x", m.x));
            const y = Number(map.value(m, "y", m.y));
            if (x !== map.clampX(x) || y !== map.clampY(y))
                map.setPos(m.name, x, y);
        }
    }
    Component.onCompleted: map.clampExisting()
    onWidthChanged: map.clampExisting()
    onHeightChanged: map.clampExisting()

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: "#15151a"
        border.width: 1
        border.color: "#3a3a44"
        Text {
            anchors.centerIn: parent
            visible: map.monitors.length === 0
            text: "No outputs reported by niri"
            color: "#9a9aa5"
            font.pixelSize: 12
        }
    }

    Repeater {
        model: map.monitors
        delegate: Rectangle {
            required property var modelData
            x: map.xFor(modelData)
            y: map.yFor(modelData)
            width: Math.max(40, Number(modelData.width) * map.scaleFactor)
            height: Math.max(30, Number(modelData.height) * map.scaleFactor)
            radius: 6
            color: "#24242b"
            border.width: 2
            border.color: dragArea.pressed ? "#7aa2f7" : "#5a5a68"
            Column {
                anchors.centerIn: parent
                spacing: 2
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: modelData.name
                    color: "#eaeaf0"
                    font.pixelSize: 12
                    font.bold: true
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: modelData.width + " × " + modelData.height
                    color: "#9a9aa5"
                    font.pixelSize: 10
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: map.value(modelData, "x", modelData.x) + ", " + map.value(modelData, "y", modelData.y)
                    color: "#7aa2f7"
                    font.pixelSize: 10
                }
            }
            MouseArea {
                id: dragArea
                anchors.fill: parent
                property real pressX: 0
                property real pressY: 0
                property real originX: 0
                property real originY: 0
                function globalPoint(evt) {
                    return dragArea.mapToGlobal(Qt.point(evt.x, evt.y));
                }
                onPressed: function (mouse) {
                    const p = globalPoint(mouse);
                    pressX = p.x; pressY = p.y;
                    originX = Number(map.value(modelData, "x", modelData.x));
                    originY = Number(map.value(modelData, "y", modelData.y));
                }
                onPositionChanged: function (mouse) {
                    if (!pressed || map.scaleFactor <= 0) return;
                    const p = globalPoint(mouse);
                    map.setPos(modelData.name,
                               originX + (p.x - pressX) / map.scaleFactor,
                               originY + (p.y - pressY) / map.scaleFactor);
                }
            }
        }
    }
}
