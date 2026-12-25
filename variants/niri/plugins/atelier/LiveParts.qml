// What moves in a look: a moving picture of each choice, for each part the look has, then how
// fast and how strong. For the bar, the docks and the panels (StyleEditor), Showcase's widgets
// and the media widget. `look` has the parts under their names in Style.js; a change goes out
// through picked(key, value).
import QtQuick
import QtQuick.Layouts
import "controls"
import "root:/settings/center"
import "../../style/Style.js" as Style
import "../../style/live/Live.js" as Moves
import "root:/settings"
import "root:/i18n"

ColumnLayout {
    id: ed
    property var theme: Cc.theme
    property string font: AequalynSettings.monoFont
    property var look: ({})
    property var pal
    property string edge: "bottom"
    property bool plate: true          // a shape with lines, a surface and ornaments
    property string words: ""          // a sample of what is written, when that can move too
    signal picked(string key, var value)

    readonly property bool ccBody: true
    readonly property bool moves: (ed.plate && Style.isLive(ed.look)) || (ed.words !== "" && Moves.inkMoving(ed.look).length > 0)
    readonly property var still: ({ liveLines: "none", liveSurface: "none", liveOrnaments: "none", liveInk: "none" })
    spacing: 18

    Repeater {
        model: (ed.words !== "" ? [["liveInk", "Digits and words", "ink"]] : [])
            .concat(ed.plate ? [["liveLines", "Lines", "lines"], ["liveSurface", "Surface", "surface"], ["liveOrnaments", "Ornaments", "ornaments"]] : [])
        delegate: ColumnLayout {
            id: move
            required property var modelData
            readonly property string part: modelData[2]
            readonly property string chosen: ed.look[modelData[0]] || "none"
            // nothing to move without lines or ornaments, or on a surface that is only clear
            readonly property bool there: part === "ink" ? true
                : part === "surface" ? Style.noFill.indexOf(ed.look.surface) < 0 : ed.look[part] !== "none"
            Layout.fillWidth: true
            Layout.bottomMargin: 6
            spacing: 9
            Text {
                text: Tr.maybe(move.modelData[1])
                color: Cc.theme.textPrimary
                font.family: Cc.sans
                font.pixelSize: Cc.nameSize
                font.weight: Font.DemiBold
            }
            CcNote {
                visible: !move.there
                text: move.part === "surface" ? "This surface is clear, so there is nothing to move." : "This look has none. Choose some first."
            }
            GridLayout {
                visible: move.there
                Layout.fillWidth: true
                columns: ed.width > 620 ? 3 : 2
                columnSpacing: 10
                rowSpacing: 10
                uniformCellWidths: true
                Repeater {
                    model: !move.there ? [] : move.part === "ink" ? Moves.ink.options : Moves.parts[move.part].options
                    delegate: LiveCard {
                        required property string modelData
                        Layout.fillWidth: true
                        look: Object.assign({}, ed.look, ed.still, { [move.modelData[0]]: modelData })
                        pal: ed.pal
                        edge: ed.edge
                        words: move.part === "ink" ? ed.words : ""
                        title: Moves.label(modelData)
                        sub: Moves.about(modelData) || "Nothing moves."
                        lit: move.chosen === modelData
                        onClicked: ed.picked(move.modelData[0], modelData)
                    }
                }
            }
        }
    }
    SettingChoice {
        enabled: ed.moves
        theme: ed.theme; font: ed.font
        label: "Speed"
        options: Style.settings.liveSpeed.options
        labels: ({ slow: "Slow", normal: "Normal", fast: "Fast" })
        value: ed.look.liveSpeed || "normal"
        onPicked: v => ed.picked("liveSpeed", v)
    }
    SettingChoice {
        enabled: ed.moves
        theme: ed.theme; font: ed.font
        label: "Strength"
        options: Style.settings.liveStrength.options
        labels: ({ soft: "Soft", normal: "Normal", strong: "Strong" })
        value: ed.look.liveStrength || "normal"
        onPicked: v => ed.picked("liveStrength", v)
    }
    CcNote {
        visible: !LiveClock.on
        text: "Nothing moves now: live looks are off, or resting on battery (Look → Panels)."
        color: Cc.theme.accentPrimary
    }
}
