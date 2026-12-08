import QtQuick
import Quickshell
import QtQuick.Controls
import "root:/i18n"

Rectangle {
  // the bar this widget sits in: theme, font, shared state and actions (Bar.qml)
  required property var bar
  // the colour the bar gives it (Bar page: the widgets' colours), transparent for its own
  property color ink: "transparent"
  id: recButton
  objectName: "aequalyn-screenrecorder-button"
  Accessible.role: Accessible.Button
  Accessible.name: bar.recordingActive ? "Stop recording" : "Start recording"
  height: 24
  width: 26
  radius: 12
  color: bar.recordingActive ? bar.theme.accentRed
       : (recHover.containsMouse ? bar.theme.bgSelected : bar.chipColor)
  Text {
    anchors.centerIn: parent
    text: Tr.maybe(bar.recordingActive ? "󰑊" : "󰻂")
    color: bar.recordingActive ? bar.theme.bgBase : bar.inked(ink, bar.theme.textPrimary)
    font.pixelSize: 14
    font.family: bar.iconFont
  }
  Rectangle {
    visible: bar.recordingActive
    anchors.centerIn: parent
    width: 20; height: 20; radius: 10
    color: "transparent"
    border.color: bar.theme.bgBase
    border.width: 0
  }
  MouseArea {
    id: recHover
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    onClicked: (mouse) => {
      const role = recButton.bar.clickRole("screenrecorder", mouse.button);
      if (role === "quick") recButton.toggleQuick();
      else if (role === "main") recButton.bar.toggleRecording();
    }
  }

  // its quick panel (CaptureQuick.qml), on the click you chose (Bar page)
  function toggleQuick() {
    const w = recButton.QsWindow.window;
    recButton.bar.toggleWidgetPopup("capture-rec", w ? w.screen : null);
  }
  CaptureQuick {
    id: quick
    bar: recButton.bar
    anchorItem: recButton
    open: recButton.bar.widgetPopup === "capture-rec" && !!recButton.QsWindow.window
          && recButton.QsWindow.window.screen === recButton.bar.popupScreen
    onDismissed: recButton.bar.widgetPopup = ""
  }
}
