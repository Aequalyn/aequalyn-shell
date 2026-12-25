// One thing drawn on the picture (js/Edit.js says what a mark is), in the picture's pixels.
import QtQuick
import QtQuick.Shapes
import "js/Edit.js" as Edit

Item {
    id: m
    required property var mark
    required property real unit
    required property string font
    required property Item photo                 // the picture itself, which a blur is made of
    readonly property string kind: m.mark.kind
    readonly property real thick: Edit.thick(m.mark.size, m.unit)
    readonly property int letter: Edit.letter(m.mark.size, m.unit)
    readonly property size textSize: words.item ? Qt.size(words.item.width, words.item.height) : Qt.size(0, 0)
    readonly property color ink: m.mark.color
    readonly property color paper: Edit.onColor(m.ink.r, m.ink.g, m.ink.b)
    readonly property var area: m.mark.b ? Edit.rect(m.mark.a, m.mark.b) : ({ x: 0, y: 0, w: 0, h: 0 })
    z: m.kind === "blur" ? 0 : 1

    // what is under it, drawn again out of a few large dots: nothing small is left in it
    Loader {
        active: m.kind === "blur" && m.area.w >= 1 && m.area.h >= 1
        sourceComponent: ShaderEffectSource {
            readonly property real dot: [10, 16, 26][m.mark.size] * m.unit
            x: m.area.x; y: m.area.y
            width: m.area.w; height: m.area.h
            sourceItem: m.photo
            sourceRect: Qt.rect(m.area.x, m.area.y, m.area.w, m.area.h)
            textureSize: Qt.size(Math.max(1, Math.round(m.area.w / dot)), Math.max(1, Math.round(m.area.h / dot)))
            smooth: true
        }
    }
    Loader {
        active: ["arrow", "line", "pen", "marker", "oval"].indexOf(m.kind) >= 0
        sourceComponent: Shape {
            preferredRendererType: Shape.CurveRenderer
            opacity: m.kind === "marker" ? 0.4 : 1
            ShapePath {
                strokeColor: m.kind === "arrow" ? "transparent" : m.ink
                fillColor: m.kind === "arrow" ? m.ink : "transparent"
                strokeWidth: m.kind === "arrow" ? -1 : m.kind === "marker" ? m.thick * 4 : m.thick
                capStyle: m.kind === "marker" ? ShapePath.FlatCap : ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin
                PathSvg {
                    path: {
                        if (m.kind === "arrow") return "M " + Edit.arrow(m.mark.a, m.mark.b, m.thick).map(p => p.x.toFixed(1) + " " + p.y.toFixed(1)).join(" L ") + " Z"
                        if (m.kind === "line") return Edit.path([m.mark.a, m.mark.b])
                        if (m.kind !== "oval") return Edit.path(m.mark.points)
                        const r = m.area, rx = r.w / 2, ry = r.h / 2
                        return "M " + r.x + " " + (r.y + ry) + " a " + rx + " " + ry + " 0 1 0 " + r.w + " 0 a " + rx + " " + ry + " 0 1 0 " + (-r.w) + " 0 Z"
                    }
                }
            }
        }
    }
    Rectangle {
        visible: m.kind === "box"
        x: m.area.x - m.thick / 2; y: m.area.y - m.thick / 2
        width: m.area.w + m.thick; height: m.area.h + m.thick
        radius: m.thick * 1.2
        color: "transparent"
        border.color: m.ink
        border.width: m.thick
        antialiasing: true
    }
    Loader {
        id: words
        active: m.kind === "text"
        sourceComponent: Text {
            x: m.mark.a.x; y: m.mark.a.y
            text: m.mark.text
            textFormat: Text.PlainText
            color: m.ink
            font.family: m.font
            font.pixelSize: m.letter
            font.bold: true
        }
    }
    Rectangle {
        visible: m.kind === "number"
        width: m.letter * 1.5; height: width; radius: width / 2
        x: (m.mark.a || m.area).x - width / 2; y: (m.mark.a || m.area).y - width / 2
        color: m.ink
        border.color: Qt.alpha(m.paper, 0.55)
        border.width: Math.max(1, m.unit)
        antialiasing: true
        Text {
            anchors.centerIn: parent
            text: m.kind === "number" ? m.mark.n : ""
            color: m.paper
            font.family: m.font
            font.pixelSize: m.letter * 0.85
            font.bold: true
        }
    }
}
