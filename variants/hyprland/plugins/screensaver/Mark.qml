// The ae mark, from its own geometry (assets/ae-mark.svg: viewBox 100 130 320 200, strokes
// 29.7 wide): the a's ring and stem, the e's arc, its round end and bar. `draw` (0..1) shows
// that much of each stroke, for scenes that draw it on; `weight` thickens or thins it.
import QtQuick
import QtQuick.Shapes

Item {
    id: mark
    property color color: "white"
    property real draw: 1
    property real weight: 1
    readonly property real k: width / 320        // one unit of the mark's own drawing
    implicitWidth: 320
    height: width * 200 / 320

    Shape {
        anchors.fill: parent
        layer.enabled: true      // smooth edges on any Qt 6: drawn once, multisampled
        layer.samples: 4
        // each stroke: its length in units, so `draw` can show part of it as one dash
        component Stroke: ShapePath {
            required property real length
            strokeColor: mark.color
            strokeWidth: 29.7 * mark.k * mark.weight
            fillColor: "transparent"
            capStyle: ShapePath.FlatCap
            strokeStyle: mark.draw >= 1 ? ShapePath.SolidLine : ShapePath.DashLine
            dashPattern: [Math.max(0.0001, length * mark.draw / (29.7 * mark.weight)), 1e4]
        }
        Stroke {  // the a's ring
            length: 402
            PathAngleArc { centerX: 88.8 * mark.k; centerY: 95.3 * mark.k; radiusX: 64 * mark.k; radiusY: 64 * mark.k; startAngle: -90; sweepAngle: 360 }
        }
        Stroke {  // the a's stem
            length: 79
            startX: 152.8 * mark.k; startY: 95.3 * mark.k
            PathLine { x: 152.8 * mark.k; y: 174.1 * mark.k }
        }
        Stroke {  // the e's bar
            length: 128
            startX: 152.8 * mark.k; startY: 95.3 * mark.k
            PathLine { x: 280.8 * mark.k; y: 95.3 * mark.k }
        }
        Stroke {  // the e's arc, from the bar round to its end
            length: 357
            capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: 216.8 * mark.k; centerY: 95.3 * mark.k; radiusX: 64 * mark.k; radiusY: 64 * mark.k; startAngle: 0; sweepAngle: -320 }
        }
    }
}
