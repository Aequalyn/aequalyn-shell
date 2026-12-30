// A quick panel: what a bar widget opens under it, on the click you choose for it. Every one looks the
// same: a header (its icon, name and a line of state, and round buttons on the right),
// what it shows and does, and, last, a button to its settings in the control center.
//
//   QuickPopup {
//       anchorItem: widget
//       open: ...                  // the owner says when (Bar.qml: widgetPopup)
//       onDismissed: ...           // a click outside or Esc: the owner closes it
//       glyph: "\u{F051B}"; title: "Timer"; sub: "Ends at 14:30"
//       settingsLabel: "Timer settings"; onSettingsClicked: ...
//       actions: [ QuickRound { ... } ]
//       QuickWide { ... }          // the body, top to bottom
//   }
//
// Its parts are in this folder (QuickRound, QuickTile, QuickLevel, QuickWide, QuickCard,
// QuickLabel), the same the gear's quick panel is made of.
import "root:/style"
import QtQuick
import QtQuick.Layouts
import Quickshell
import "root:/settings"
import "root:/i18n"

PopupWindow {
    id: pop
    required property Item anchorItem
    property bool open: false
    signal dismissed()

    property string glyph: ""
    property string title: ""
    property string sub: ""
    property string settingsLabel: ""
    signal settingsClicked()
    property alias actions: actionsRow.data
    default property alias content: body.data
    property int panelWidth: 360
    // whose look it wears (Atelier -> Panels): the bar widgets' panels, or the central "quick" one
    property string family: "widgets"
    readonly property var panelLook: AequalynSettings.panelStyle(family)

    // the panel grows by the room its shape needs (its ends, its shadow): content stays inside
    implicitWidth: panelWidth + 2 * (pbody.reach + pbody.glow)
    implicitHeight: column.implicitHeight + 32 + 2 * pbody.glow
    color: "transparent"
    visible: open
    // a click beside it, or Esc, closes it: ClickCatcher.qml, instead of a grab of its own
    // (`typing`: a password box beside the panel has the keyboard now, so it is left alone)
    property bool typing: false
    readonly property var barWindow: anchorItem ? anchorItem.QsWindow.window : null
    property ClickCatcher around: ClickCatcher {
        active: pop.visible
        keysOn: pop.barWindow && !pop.typing ? pop.barWindow.screen : null
        spare: pop.barWindow && pop.barWindow.barSide ? "" : pop.barSide
        spareSize: !pop.barWindow ? 0 : pop.sideways ? pop.barWindow.width : pop.barWindow.height
        onDismissed: pop.dismissed()
    }
    // closed from outside (a click elsewhere): the owner is told, and `visible` follows
    // `open` again
    onVisibleChanged: if (!visible && open) { pop.dismissed(); pop.visible = Qt.binding(() => pop.open) }

    anchor.item: anchorItem
    // on the windows' side of the widget: under it on a top bar, over it on a bottom bar,
    // beside it on a side bar, 8 px off
    readonly property string barSide: barWindow && barWindow.barSide ? barWindow.barSide
                                      : ["bottom", "left", "right"].indexOf(AequalynSettings.barPosition) >= 0
                                      ? AequalynSettings.barPosition : "top"
    readonly property bool sideways: barSide === "left" || barSide === "right"
    readonly property int openEdge: barSide === "bottom" ? Edges.Top : barSide === "left" ? Edges.Right
                                  : barSide === "right" ? Edges.Left : Edges.Bottom
    anchor.rect.x: barSide === "right" ? -8 : 0
    anchor.rect.y: barSide === "bottom" ? -8 : 0
    anchor.rect.width: anchorItem ? anchorItem.width + (sideways ? 8 : 0) : 0
    anchor.rect.height: anchorItem ? anchorItem.height + (sideways ? 0 : 8) : 0
    anchor.edges: openEdge
    anchor.gravity: openEdge
    anchor.adjustment: PopupAdjustment.Slide

    // it glides out of the bar, over the first moments it is there already: nothing waits for it
    property real way: 1
    NumberAnimation { id: glide; target: pop; property: "way"; from: 0; to: 1; duration: 230; easing.type: Easing.OutBack; easing.overshoot: 0.8 }
    onOpenChanged: if (open) glide.restart()

    Rectangle {
        width: parent.width; height: parent.height
        x: pop.sideways ? (1 - pop.way) * (pop.barSide === "left" ? -18 : 18) : 0
        y: pop.sideways ? 0 : (1 - pop.way) * (pop.barSide === "bottom" ? 18 : -18)
        opacity: 0.25 + 0.75 * Math.min(1, pop.way * 1.4)
        scale: 0.96 + 0.04 * pop.way
        transformOrigin: ({ top: Item.Top, bottom: Item.Bottom, left: Item.Left, right: Item.Right })[pop.barSide]
        radius: pop.panelLook.radius
        color: "transparent"
        border.width: 0
        // painted as the bar and the docks are: ends, surface, lines, ornaments, shadow
        PanelBody {
            id: pbody
            anchors.fill: parent
            z: -1
            look: pop.panelLook
            theme: Quick.theme
        }
        focus: true
        Keys.onEscapePressed: pop.dismissed()

        ColumnLayout {
            id: column
            x: 16 + pbody.reach + pbody.glow; y: 16 + pbody.glow
            width: pop.panelWidth - 32
            spacing: 12

            // ---- its header ------------------------------------------------------------
            RowLayout {
                visible: pop.title !== ""
                Layout.fillWidth: true
                spacing: 10
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2
                    Text {
                        Layout.fillWidth: true
                        text: (pop.glyph !== "" ? pop.glyph + "  " : "") + Tr.maybe(pop.title)
                        color: Quick.theme.accentPrimary
                        font.family: Quick.mono
                        font.pixelSize: 14
                        font.bold: true
                        elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                    }
                    Text {
                        visible: pop.sub !== ""
                        Layout.fillWidth: true
                        text: Tr.maybe(pop.sub)
                        color: Quick.theme.textMuted
                        font.family: Quick.sans
                        font.pixelSize: 11
                        elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                    }
                }
                RowLayout {
                    id: actionsRow
                    spacing: 6
                }
            }

            // ---- what it shows ----------------------------------------------------------
            ColumnLayout {
                id: body
                Layout.fillWidth: true
                spacing: 12
            }

            // ---- its settings -----------------------------------------------------------
            QuickWide {
                visible: pop.settingsLabel !== ""
                Layout.fillWidth: true
                accent: true
                label: pop.settingsLabel
                onClicked: pop.settingsClicked()
            }
        }
    }
}
