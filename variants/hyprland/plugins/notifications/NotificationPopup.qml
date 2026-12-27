// Visual notification popup overlay.
// Renders active notifications from NotificationService as a stacked overlay
// layer-shell surface on each screen, or the one in use, a card each
// (NotificationCard.qml), and IPC controls (dismiss_all, dnd_toggle via target
// "notifications").

import Quickshell
import Quickshell.Wayland
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "root:/settings"
import "root:/plugins/atelier"

Scope {
    id: root
    property var theme: DefaultTheme {}
    property string font: AequalynSettings.monoFont

    // The saved-log reader: same panel style as the other keyboard-first tools.
    NotificationHistory {
        id: historyPanel
        theme: root.theme
        open: NotificationService.historyVisible
    }

    IpcHandler {
        target: "notifications"

        function dismiss_all(): void {
            NotificationService.dismissAll();
        }

        // the newest one: closed, or opened in its app
        function dismiss_last(): void {
            if (NotificationService.notifications.length) NotificationService.notifications[0].dismiss();
        }
        function open_last(): void {
            if (NotificationService.notifications.length) NotificationService.notifications[0].open();
        }

        function dnd_toggle(): void {
            NotificationService.doNotDisturb = !NotificationService.doNotDisturb;
        }

        function history(): void {
            NotificationService.toggleHistory();
        }

        function history_open(): void {
            NotificationService.openHistory();
        }

        function history_monitor(m: string): void {
            NotificationService.openHistory(m);
        }

        function history_close(): void {
            NotificationService.closeHistory();
        }

        function history_clear(): void {
            NotificationService.clearHistory();
        }

        function history_status(): string {
            return JSON.stringify({ open: NotificationService.historyVisible,
                                    panel: historyPanel.panelOpen,
                                    monitor: historyPanel.monitor,
                                    entries: NotificationService.history.length });
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: notifWindow
            required property var modelData
            screen: modelData

            visible: NotificationService.groups.length > 0
                     && (NotificationService.cfg.screen !== "focused" || !historyPanel.focused || historyPanel.focused === modelData.name)
            color: "transparent"

            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: NotificationService.groups.some(g => g.items[0].canReply) ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
            WlrLayershell.namespace: "quickshell-notifications"

            exclusionMode: ExclusionMode.Ignore

            // where they pop up (Control Center -> Notifications), and never over the bar or a
            // dock: each edge keeps clear of what is on it there, reserving space or not
            readonly property string place: AequalynSettings.notificationPosition
            readonly property bool atTop: place.indexOf("top") === 0
            readonly property bool atBottom: place.indexOf("bottom") === 0
            readonly property bool atLeft: place.indexOf("left") > 0
            readonly property bool atRight: place.indexOf("right") > 0
            readonly property var docks: AtelierHost.docks
            function clear(edge) {
                const mon = notifWindow.screen ? notifWindow.screen.name : ""
                const bar = notifWindow.docks ? notifWindow.docks.barOffset(mon, edge)
                          : (AequalynSettings.barPosition === edge ? AequalynSettings.barHeight : 0)
                return Math.max(bar, notifWindow.docks ? notifWindow.docks.edgeSpan(mon, edge) : 0)
            }

            anchors {
                top: notifWindow.atTop
                bottom: notifWindow.atBottom
                left: notifWindow.atLeft
                right: notifWindow.atRight
            }
            margins {
                top: notifWindow.atTop ? notifWindow.clear("top") : 0
                bottom: notifWindow.atBottom ? notifWindow.clear("bottom") : 0
                left: notifWindow.atLeft ? notifWindow.clear("left") : 0
                right: notifWindow.atRight ? notifWindow.clear("right") : 0
            }

            implicitWidth: NotificationService.cfg.width + 20
            implicitHeight: notifColumn.implicitHeight + 20

            ColumnLayout {
                id: notifColumn
                x: 10
                y: 10
                width: NotificationService.cfg.width
                spacing: 8

                Repeater {
                    // by name, so a card stays as it is while others of its sender arrive
                    model: ScriptModel { values: NotificationService.groups.map(g => g.id) }
                    NotificationCard {
                        required property string modelData
                        readonly property var now: NotificationService.groups.find(g => g.id === modelData) || null
                        // the last there was, for the moment between its end and the card's
                        property var kept: null
                        onNowChanged: if (now) kept = now
                        group: now || kept || { id: modelData, items: [] }
                        theme: root.theme
                        font: root.font
                        from: notifWindow.atLeft ? -40 : notifWindow.atRight ? 40 : 0
                        Layout.fillWidth: true
                    }
                }
            }
        }
    }
}
