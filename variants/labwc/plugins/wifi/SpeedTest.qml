// The internet speed test, as a panel of its own in the middle of the screen over the
// blurred desktop, like the other central panels: two dials that fill while fast.com is
// measured. It starts when it opens and stops when it closes.
//   open it: the Wi-Fi page, the bar's Wi-Fi panel, or  qs ipc call speedtest toggle
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "root:/plugins/kit"
import "root:/settings/center"
import "root:/i18n"

Scope {
    id: root
    property var theme: null
    // made the first time it is asked for, so it costs nothing at startup
    property bool made: false
    Connections {
        target: WifiService
        function onSpeedOpenChanged() { if (WifiService.speedOpen) root.made = true }
    }
    IpcHandler {
        target: "speedtest"
        function toggle(): void { WifiService.speedOpen ? WifiService.closeSpeedTest() : WifiService.openSpeedTest() }
        function open(): void { WifiService.openSpeedTest() }
        function close(): void { WifiService.closeSpeedTest() }
    }

    LazyLoader {
        active: root.made
        KitPanel {
            id: panel
            theme: root.theme
            name: "speedtest"
            icon: "\u{F04C5}"
            title: "Speed test"
            input: false
            panelWidth: 620
            panelHeight: 400
            hints: [["Enter", WifiService.speedRunning ? "Stop" : "Test again"], ["Esc", "Close"]]
            onActivated: WifiService.speedRunning ? WifiService.stopSpeedTest() : WifiService.runSpeedTest()
            onOpenChanged: if (!open) WifiService.closeSpeedTest()
            Component.onCompleted: open = WifiService.speedOpen
            property Connections follow: Connections {
                target: WifiService
                function onSpeedOpenChanged() { panel.open = WifiService.speedOpen }
            }
            body: Component {
                ColumnLayout {
                    focus: true
                    Component.onCompleted: forceActiveFocus()
                    spacing: 8
                    // both dials on one scale, so they can be compared
                    readonly property real scaleTop: Math.max(100,
                        Math.ceil(Math.max(WifiService.speedDownload, WifiService.speedUpload) / 100) * 100)
                    id: dials
                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: WifiService.connectedName !== "" ? Tr.t("Connected to %1", [WifiService.connectedName]) : ""
                        visible: text !== ""
                        color: Cc.theme.textSecondary
                        font.family: Cc.sans
                        font.pixelSize: 13
                        elide: Text.ElideRight
                    }
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Row {
                            anchors.centerIn: parent
                            spacing: 28
                            SpeedGauge {
                                size: 2
                                label: "DOWNLOAD"
                                value: WifiService.speedDownload
                                maxValue: dials.scaleTop
                                color: Cc.theme.accentCyan
                                opacity: WifiService.speedPhase === "upload" ? 0.6 : 1
                                Behavior on opacity { NumberAnimation { duration: 200 } }
                            }
                            SpeedGauge {
                                size: 2
                                label: "UPLOAD"
                                value: WifiService.speedUpload
                                maxValue: dials.scaleTop
                                color: Cc.theme.accentGreen
                                opacity: WifiService.speedPhase === "download" ? 0.6 : 1
                                Behavior on opacity { NumberAnimation { duration: 200 } }
                            }
                        }
                    }
                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: WifiService.speedText
                        color: Cc.theme.textPrimary
                        font.family: Cc.sans
                        font.pixelSize: 13
                        wrapMode: Text.WordWrap
                        maximumLineCount: 2
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: Tr.maybe('Measured with <a href="https://fast.com">fast.com</a>')
                        color: Cc.theme.textMuted
                        linkColor: Cc.theme.accentPrimary
                        font.family: Cc.sans
                        font.pixelSize: 11
                        textFormat: Text.RichText
                        onLinkActivated: Quickshell.execDetached(["xdg-open", "https://fast.com"])
                    }
                }
            }
        }
    }
}
