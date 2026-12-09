import QtQuick
import Quickshell
import "root:/plugins/notifications"
import "root:/i18n"

// Notifications: a bell with how many came since you last looked. The click you choose
// (Bar page, a left click unless you change it) opens its quick panel; the other click
// opens the full history. Crossed out while Do not disturb holds them back. Not on the
// bar while the notifications plugin is off.

Rectangle {
  // the bar this widget sits in: theme, font, shared state and actions (Bar.qml)
  required property var bar
  // the colour the bar gives it (Bar page: the widgets' colours), transparent for its own
  property color ink: "transparent"
  id: notesButton
  objectName: "aequalyn-notifications-button"
  readonly property int unread: NotificationService.unread
  readonly property bool dnd: NotificationService.doNotDisturb
  Accessible.role: Accessible.Button
  Accessible.name: (dnd ? Tr.t("Do not disturb on") + ", " : "")
                   + (unread > 0 ? Tr.t("%1 new notifications", [unread]) : Tr.t("No new notifications"))
  height: 24
  width: unread > 0 ? badge.width + 30 : 26
  radius: 12
  color: notesHover.containsMouse || quick.visible ? bar.theme.bgSelected : bar.chipColor
  Behavior on width { NumberAnimation { duration: 120 } }

  Text {
    id: bell
    anchors.verticalCenter: parent.verticalCenter
    x: notesButton.unread > 0 ? 7 : (notesButton.width - width) / 2
    // bell-off / bell-badge / bell-outline
    text: Tr.maybe(notesButton.dnd ? "\u{F009B}" : notesButton.unread > 0 ? "\u{F0178}" : "\u{F009C}")
    color: notesButton.dnd ? notesButton.bar.theme.textMuted
         : notesButton.unread > 0 ? notesButton.bar.inked(notesButton.ink, notesButton.bar.theme.accentPrimary)
         : notesButton.bar.theme.textMuted
    font.pixelSize: 14
    font.family: notesButton.bar.iconFont
  }
  Text {
    id: badge
    visible: notesButton.unread > 0
    anchors.verticalCenter: parent.verticalCenter
    anchors.left: bell.right
    anchors.leftMargin: 4
    text: Tr.maybe(notesButton.unread > 99 ? "99+" : String(notesButton.unread))
    color: notesButton.bar.theme.textPrimary
    font.pixelSize: 11
    font.family: notesButton.bar.monoFont
    font.bold: true
  }

  MouseArea {
    id: notesHover
    anchors.fill: parent
    hoverEnabled: true
    cursorShape: Qt.PointingHandCursor
    acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
    onClicked: (mouse) => {
      const role = notesButton.bar.clickRole("notifications", mouse.button);
      if (role === "quick") notesButton.toggleQuick();
      else if (role === "main") notesButton.openHistory();
      else if (role === "middle") NotificationService.doNotDisturb = !NotificationService.doNotDisturb;
    }
  }

  function screenName() {
    const w = notesButton.QsWindow.window;
    return w && w.screen ? w.screen.name : "";
  }
  function openHistory() {
    notesButton.bar.widgetPopup = "";
    NotificationService.openHistory(notesButton.screenName());
  }
  // its quick panel (NotificationsQuick.qml), on the click you chose (Bar page)
  function toggleQuick() {
    const w = notesButton.QsWindow.window;
    notesButton.bar.toggleWidgetPopup("notifications", w ? w.screen : null);
  }
  NotificationsQuick {
    id: quick
    bar: notesButton.bar
    anchorItem: notesButton
    screenName: notesButton.screenName()
    open: notesButton.bar.widgetPopup === "notifications" && !!notesButton.QsWindow.window
          && notesButton.QsWindow.window.screen === notesButton.bar.popupScreen
    onDismissed: notesButton.bar.widgetPopup = ""
  }
}
