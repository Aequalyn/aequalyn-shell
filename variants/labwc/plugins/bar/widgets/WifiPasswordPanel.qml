// The Wi-Fi password ask, as its own layer-shell panel beside the bar.
//
// The bar's quick panels are PopupWindows, and a popup never takes keyboard
// focus: grabFocus grabs the pointer for dismiss-on-outside-click, but the
// keys stay with the window behind, so a text field in there shows a cursor
// and receives nothing. Typing surfaces in this shell are PanelWindows with
// an exclusive keyboard focus (the launcher, the settings window), so the
// password gets its own panel, anchored beside the widget that asked --
// positioned the way KitBoxPanel positions beside its slot.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "root:/plugins/bar/quick"
import "root:/settings"
import "root:/i18n"

PanelWindow {
    id: win
    // the bar widget the panel sits beside (the network pill)
    required property Item anchorItem
    // the network being asked for ("" = closed)
    property string askingName: ""
    property int panelWidth: 360
    signal submitted(string password)
    signal cancelled()

    visible: askingName !== ""
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aequalyn-wifi-password"
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    screen: anchorItem && anchorItem.QsWindow && anchorItem.QsWindow.window ? anchorItem.QsWindow.window.screen : null

    readonly property string side: barWin && barWin.barSide ? barWin.barSide : ["bottom", "left", "right"].indexOf(AequalynSettings.barPosition) >= 0
                                    ? AequalynSettings.barPosition : "top"
    readonly property var barWin: anchorItem && anchorItem.QsWindow ? anchorItem.QsWindow.window : null
    // the bar's thickness: how far from the screen edge the panel starts
    readonly property int thick: barWin && barWin.barReach !== undefined ? barWin.barReach : barWin ? (side === "left" || side === "right" ? barWin.width : barWin.height) : 0
    readonly property int gap: 8
    // centred on the widget along the bar, never past either end of the screen
    readonly property int along: {
        if (!anchorItem) return 0;
        const p = anchorItem.mapToItem(null, 0, 0);
        const sideways = side === "left" || side === "right";
        const size = sideways ? win.implicitHeight : win.implicitWidth;
        const room = screen ? (sideways ? screen.height : screen.width) : 100000;
        const want = sideways ? p.y + (barWin && barWin.offY || 0) + anchorItem.height / 2 - size / 2 : p.x + (barWin && barWin.offX || 0) + anchorItem.width / 2 - size / 2;
        return Math.max(0, Math.min(Math.round(want), room - size));
    }

    anchors {
        top: side !== "bottom"
        bottom: side === "bottom"
        left: side !== "right"
        right: side === "right"
    }
    margins {
        top: side === "top" ? thick + gap : (side === "bottom" ? 0 : along)
        bottom: side === "bottom" ? thick + gap : 0
        left: side === "left" ? thick + gap : (side === "right" ? 0 : along)
        right: side === "right" ? thick + gap : 0
    }
    implicitWidth: panelWidth
    implicitHeight: col.implicitHeight + 24

    onVisibleChanged: if (visible) Qt.callLater(function() { psk.forceActiveFocus(); })
    onAskingNameChanged: psk.text = ""

    Rectangle {
        anchors.fill: parent
        radius: 10
        color: Quick.theme.bgSurface
        border.width: 1
        border.color: Quick.theme.bgBorder

        ColumnLayout {
            id: col
            anchors.fill: parent
            anchors.margins: 12
            spacing: 8

            Text {
                Layout.fillWidth: true
                text: Tr.t("Password for %1", [win.askingName])
                color: Quick.theme.textPrimary
                font.family: Quick.mono
                font.pixelSize: 12
                elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 40
                radius: 10
                color: Quick.theme.bgBase
                border.width: 1
                border.color: psk.activeFocus ? Quick.theme.accentPrimary : Quick.theme.bgBorder
                TextInput {
                    id: psk
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    verticalAlignment: TextInput.AlignVCenter
                    echoMode: TextInput.Password
                    color: Quick.theme.textPrimary
                    font.family: Quick.mono
                    font.pixelSize: 13
                    clip: true
                    onAccepted: win.submitted(psk.text)
                    Keys.onEscapePressed: win.cancelled()
                }
            }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                QuickWide { label: "Cancel"; onClicked: win.cancelled() }
                QuickWide { label: "Connect"; on: true; enabled: psk.text.length >= 8; onClicked: win.submitted(psk.text) }
            }
        }
        // Escape closes it, once it has the keyboard
        Item {
            anchors.fill: parent
            focus: win.visible
            Keys.onEscapePressed: win.cancelled()
        }
    }
}
