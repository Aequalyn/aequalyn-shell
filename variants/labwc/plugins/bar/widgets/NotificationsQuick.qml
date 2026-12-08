// Notifications' quick panel: the bell's click (Bar page). Do not disturb, the latest
// messages (a click opens that one in the history), then the whole history or clearing
// it; last, Notifications in Plugins. Opening it counts the messages as seen.
import QtQuick
import QtQuick.Layouts
import Quickshell
import "root:/plugins/bar/quick"
import "root:/plugins/notifications"
import "root:/plugins/notifications/js/History.js" as History
import "root:/i18n"

QuickPopup {
    id: q
    required property var bar
    // the screen the bell is on, where the history opens
    property string screenName: ""
    readonly property bool dnd: NotificationService.doNotDisturb
    readonly property var latest: NotificationService.history.slice(0, 5)
    readonly property int total: NotificationService.history.length

    glyph: dnd ? "\u{F009B}" : "\u{F009C}"
    title: "Notifications"
    sub: dnd ? "Do not disturb: they wait in the history"
       : total === 0 ? "Nothing yet"
       : total === 1 ? "1 saved" : total + " saved"
    settingsLabel: "Notifications in the Store"
    onSettingsClicked: { q.dismissed(); Quickshell.execDetached(["qs", "ipc", "call", "store", "plugin", "notifications"]) }
    onOpenChanged: if (open) NotificationService.markSeen()

    function openHistory(id) {
        q.dismissed();
        NotificationService.openHistory(q.screenName);
        if (id) NotificationService.selectedId = id;
    }

    QuickTile {
        glyph: "\u{F009B}"; title: "Do not disturb"
        sub: q.dnd ? "On: no pop-ups, all kept" : "Off"
        on: q.dnd
        onToggled: NotificationService.doNotDisturb = !NotificationService.doNotDisturb
    }

    QuickLabel { visible: q.total > 0; text: q.total > q.latest.length ? "Latest " + q.latest.length + " of " + q.total : "Latest" }
    Text {
        visible: q.total === 0
        Layout.fillWidth: true
        horizontalAlignment: Text.AlignHCenter
        topPadding: 6; bottomPadding: 6
        text: Tr.maybe("No notifications")
        color: Quick.theme.textMuted
        font.family: Quick.sans
        font.pixelSize: 12
    }
    Repeater {
        model: q.latest
        delegate: Rectangle {
            id: row
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: lines.implicitHeight + 16
            radius: 10
            border.width: 1
            border.color: modelData.urgency === 2 ? Quick.theme.accentRed : Quick.theme.bgBorder
            color: rowHover.containsMouse ? Quick.theme.bgSelected : Quick.theme.bgSurface
            ColumnLayout {
                id: lines
                x: 10; y: 8
                width: row.width - 20
                spacing: 2
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        Layout.fillWidth: true
                        text: Tr.maybe(row.modelData.appName || "Notification")
                        color: Quick.theme.textMuted
                        font.family: Quick.sans
                        font.pixelSize: 10
                        elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                    }
                    Text {
                        text: Tr.maybe(History.timeLabel(row.modelData.at))
                        color: Quick.theme.textMuted
                        font.family: Quick.mono
                        font.pixelSize: 10
                    }
                }
                Text {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: Tr.maybe(row.modelData.summary)
                    color: Quick.theme.textPrimary
                    font.family: Quick.sans
                    font.pixelSize: 12
                    font.bold: true
                    elide: Text.ElideRight; fontSizeMode: Text.HorizontalFit; minimumPixelSize: Math.max(8, Math.round(font.pixelSize * 0.8)); minimumPointSize: Math.max(6, font.pointSize * 0.8)
                    textFormat: Text.PlainText
                }
                Text {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: Tr.maybe(String(row.modelData.body || "").replace(/<[^>]*>/g, ""))
                    color: Quick.theme.textPrimary
                    font.family: Quick.sans
                    font.pixelSize: 11
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    textFormat: Text.PlainText
                }
            }
            MouseArea {
                id: rowHover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: q.openHistory(row.modelData.id)
            }
        }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 8
        QuickWide {
            glyph: "\u{F02DA}"; label: "History"
            onClicked: q.openHistory("")
        }
        QuickWide {
            visible: q.total > 0 || NotificationService.count > 0
            glyph: "\u{F0A7A}"; label: "Clear all"
            onClicked: { NotificationService.dismissAll(); NotificationService.clearHistory() }
        }
    }
}
