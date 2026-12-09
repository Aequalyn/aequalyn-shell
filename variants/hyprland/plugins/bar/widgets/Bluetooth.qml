import QtQuick
import Quickshell
import QtQuick.Layouts
import QtQuick.Controls
import "root:/plugins/bluetooth"
import "root:/i18n"

// Bluetooth pill: icon only, plus a dot when a device is connected. A left click opens
// the Bluetooth popup (like the Wi-Fi one): on / off, a scan, the devices it remembers
// and the ones nearby. A right click opens Settings -> Bluetooth.
Rectangle {
  id: btPill
  // the bar this widget sits in: theme, font, shared state and actions (Bar.qml)
  required property var bar
  // the colour the bar gives it (Bar page: the widgets' colours), transparent for its own
  property color ink: "transparent"
  height: 24
  width: 26
  radius: 12
  color: btHover.containsMouse || quick.visible ? bar.theme.bgSelected : bar.chipColor
  Accessible.role: Accessible.Button
  Accessible.name: BluetoothService.connectedName !== ""
      ? Tr.t("Bluetooth: connected to %1", [BluetoothService.connectedName])
      : Tr.t(BluetoothService.powered ? "Bluetooth on" : "Bluetooth off")

  Text {
    anchors.centerIn: parent
    text: Tr.maybe("󰂯")
    color: BluetoothService.powered ? bar.inked(ink, bar.theme.accentCyan) : bar.theme.textMuted
    font.pixelSize: 14
    font.family: bar.iconFont
  }
  Rectangle {
    visible: BluetoothService.connectedName !== ""
    width: 6; height: 6; radius: 3
    color: bar.theme.accentGreen
    anchors.right: parent.right
    anchors.top: parent.top
    anchors.margins: 3
  }

  // Hover tooltip with the full state / connected device name. Its own popup window:
  // drawn inside the bar it would be cut off at the bar's bottom edge. Not while the
  // device list is open.
  PopupWindow {
    visible: btHover.containsMouse && !quick.visible
    color: "transparent"
    implicitWidth: btTip.implicitWidth + 16
    implicitHeight: 24
    anchor.item: btPill
    // on the windows' side of the pill, 6 px off: under, over, or beside it on a side bar
    readonly property int openEdge: bar.position === "bottom" ? Edges.Top : bar.position === "left" ? Edges.Right
                                  : bar.position === "right" ? Edges.Left : Edges.Bottom
    anchor.rect.x: bar.position === "right" ? -6 : 0
    anchor.rect.y: bar.position === "bottom" ? -6 : 0
    anchor.rect.width: btPill.width + (bar.vertical ? 6 : 0)
    anchor.rect.height: btPill.height + (bar.vertical ? 0 : 6)
    anchor.edges: openEdge
    anchor.gravity: openEdge
    anchor.adjustment: PopupAdjustment.Slide
    Rectangle {
      anchors.fill: parent
      radius: 6
      color: bar.theme.bgBase
      border.color: bar.theme.bgBorder
      border.width: 1
      Text {
        id: btTip
        anchors.centerIn: parent
        text: !BluetoothService.available ? "No Bluetooth adapter"
            : BluetoothService.connectedName !== "" ? BluetoothService.connectedName
            : BluetoothService.powered ? "Bluetooth on" : "Bluetooth off"
        color: bar.theme.textPrimary
        font.pixelSize: 10
        font.family: bar.font
      }
    }
  }

  MouseArea {
    id: btHover
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    onClicked: (mouse) => {
      const role = btPill.bar.clickRole("bluetooth", mouse.button);
      if (role === "quick") btPill.toggleQuick();
      else if (role !== "middle") btPill.bar.openPage("bluetooth");
    }
  }

  // its quick panel (BluetoothQuick.qml), on the click you chose (Bar page)
  function toggleQuick() {
    const w = btPill.QsWindow.window;
    btPill.bar.toggleWidgetPopup("bluetooth", w ? w.screen : null);
  }
  BluetoothQuick {
    id: quick
    bar: btPill.bar
    anchorItem: btPill
    open: btPill.bar.widgetPopup === "bluetooth" && !!btPill.QsWindow.window
          && btPill.QsWindow.window.screen === btPill.bar.popupScreen
    onDismissed: btPill.bar.widgetPopup = ""
  }
}
