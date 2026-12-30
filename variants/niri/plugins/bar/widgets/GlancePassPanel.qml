// Glance's passphrase ask, as its own layer-shell panel beside the bar.
//
// The quick panels are PopupWindows, and a popup never takes keyboard
// focus on niri: the field in Glance's panel showed a cursor and received
// nothing, Esc included. Typing surfaces in this shell are PanelWindows
// with an exclusive keyboard focus (the launcher, the settings window, the
// Wi-Fi password panel), so the passphrase gets its own, anchored beside
// the bar widget that asked, the way KitBoxPanel sits beside its slot.
import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import Quickshell
import Quickshell.Wayland
import "root:/plugins/bar/quick"
import "root:/settings"
import "root:/i18n"

PanelWindow {
    id: win
    // the bar widget the panel sits beside (the Glance pill)
    required property Item anchorItem
    // shown while the quick panel is open and arming is possible
    property bool active: false
    // the field and buttons take input unless an action is running
    property bool fieldEnabled: true
    property int panelWidth: 380
    signal armRequested(string passphrase, bool remember)
    signal cancelled()

    visible: active
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "aequalyn-glance-passphrase"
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

    onVisibleChanged: {
        if (visible) Qt.callLater(function() { passField.forceActiveFocus(); });
        else passField.text = "";
    }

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

            TextField {
                id: passField
                Layout.fillWidth: true
                echoMode: TextInput.Password
                placeholderText: "Passphrase"
                enabled: win.fieldEnabled
                onAccepted: win.armRequested(passField.text, false)
                Keys.onEscapePressed: win.cancelled()
            }

            RowLayout {
                spacing: 8
                Button {
                    text: "Arm"
                    enabled: win.fieldEnabled && passField.text !== ""
                    onClicked: win.armRequested(passField.text, false)
                }
                Button {
                    text: "Arm and remember"
                    enabled: win.fieldEnabled && passField.text !== ""
                    onClicked: win.armRequested(passField.text, true)
                }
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
