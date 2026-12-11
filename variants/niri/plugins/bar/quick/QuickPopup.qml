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
    grabFocus: !Quick.byKey && !(pop.warming && !pop.open)
    visible: open || warmShow
    // A window shown for the first time sets up its drawing (and its look's effects) then:
    // the first open would wait for that, every later one not. So each one is shown once,
    // unseen (nearly clear, no input, no focus), a few seconds after the shell starts,
    // spread out, and the first click is as quick as the next.
    property bool warming: false
    property bool warmed: false
    property bool warmShow: false      // shown only once warming is set: no grab is asked for
    Region { id: noInput }
    mask: pop.warming && !pop.open ? noInput : null
    Timer {
        running: !pop.warmed
        interval: 3000 + Math.floor(Math.random() * 5000)
        onTriggered: {
            if (pop.open) { pop.warmed = true; return }
            if (!pop.anchorItem || !pop.anchorItem.visible) { restart(); return }
            pop.warmed = true
            pop.warming = true
            Qt.callLater(() => { if (pop.warming) pop.warmShow = true })
            warmEnd.start()
        }
    }
    Timer { id: warmEnd; interval: 250; onTriggered: { pop.warmShow = false; pop.warming = false } }
    // closed from outside (a click elsewhere): the owner is told, and `visible` follows
    // `open` again
    onVisibleChanged: if (!visible && (open || warmShow)) {
        const was = pop.open
        pop.warmShow = false
        if (was) pop.dismissed()
        pop.visible = Qt.binding(() => pop.open || pop.warmShow)
    }

    anchor.item: anchorItem
    // on the windows' side of the widget: under it on a top bar, over it on a bottom bar,
    // beside it on a side bar, 8 px off
    readonly property string barSide: ["bottom", "left", "right"].indexOf(AequalynSettings.barPosition) >= 0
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

    Rectangle {
        anchors.fill: parent
        // drawn, so all of it is set up, but not to be seen
        opacity: pop.warming && !pop.open ? 0.01 : 1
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
