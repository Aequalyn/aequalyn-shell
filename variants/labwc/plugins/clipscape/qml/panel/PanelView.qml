import QtQuick
import QtQuick.Layouts
import "../controls"
import "../picker"
import "root:/i18n"

// the whole panel: header, two tabs (Clips and Settings), content, footer.
// used by both the docked popup and the popped out window
Item {
    id: view

    property var svc: null
    property bool shown: false
    readonly property var ui: svc ? svc.ui : null
    clip: true

    // Esc that nothing inside took (the Clips tab clears its search first) closes it
    Keys.onEscapePressed: function(e) { ui.closeRequested(); e.accepted = true }
    Connections {
        target: view.ui
        function onTabNameChanged() { if (view.ui.tabName === "settings") view.forceActiveFocus() }
    }

    Frame { anchors.fill: parent; ui: view.ui }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: ui.px(14)
        spacing: ui.px(12)

        // header
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: headerRow.implicitHeight + ui.px(24)
            radius: ui.r(2.5)
            color: ui.tint(0.05)
            border.width: 1
            border.color: ui.tint(0.08)

            RowLayout {
                id: headerRow
                anchors.fill: parent
                anchors.margins: ui.px(12)
                spacing: ui.px(10)

                Rectangle {
                    Layout.alignment: Qt.AlignVCenter
                    implicitWidth: ui.px(30); implicitHeight: ui.px(30)
                    radius: ui.r(1.5)
                    color: ui.accentTint(0.18)
                    border.width: 1
                    border.color: ui.tint(0.08)
                    Image {   // the logo, dark on a light panel
                        anchors.centerIn: parent
                        width: ui.px(24); height: width
                        source: Qt.resolvedUrl(ui.lightSurface ? "../../assets/logo-dark.png" : "../../assets/logo.png")
                        sourceSize.width: 96
                        sourceSize.height: 96
                        smooth: true
                        mipmap: true
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 0
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 2
                    Txt {
                        ui: view.ui
                        Layout.fillWidth: true
                        text: "Clipscape"
                        font.pixelSize: ui.fs(13)
                        font.weight: Font.DemiBold
                        elide: Text.ElideRight
                    }
                    Txt {
                        ui: view.ui
                        Layout.fillWidth: true
                        font.pixelSize: ui.fs(11)
                        opacity: 0.6
                        elide: Text.ElideRight
                        text: {
                            if (!view.svc) return Tr.t("Starting…")
                            const n = view.svc.count, p = view.svc.clips.pinnedCount
                            return Tr.t(n === 1 ? "%1 clip" : "%1 clips", [n]) + (p > 0 ? "  ·  " + Tr.t("%1 pinned", [p]) : "")
                                + "  ·  " + Tr.t(view.svc.paused ? "paused" : "recording")
                        }
                    }
                }

                Btn {
                    ui: view.ui
                    Layout.alignment: Qt.AlignVCenter
                    visible: ui.tabName !== "settings"
                    active: view.svc !== null && view.svc.paused
                    text: view.svc && view.svc.paused ? "Resume" : "Pause"
                    onClicked: view.svc.togglePaused()
                }
                Btn {
                    ui: view.ui
                    Layout.alignment: Qt.AlignVCenter
                    visible: ui.tabName === "settings"
                    kind: settingsView.confirmReset ? "primary" : "normal"
                    text: settingsView.confirmReset ? "Really reset?" : "Reset all"
                    onClicked: settingsView.resetAll()
                }
                Btn {
                    ui: view.ui
                    Layout.alignment: Qt.AlignVCenter
                    text: ui.popped ? "Dock" : "Pop out"
                    onClicked: ui.popped ? ui.dockRequested() : ui.popOutRequested()
                }
                Btn { ui: view.ui; Layout.alignment: Qt.AlignVCenter; text: "×"; implicitWidth: ui.px(24); onClicked: ui.closeRequested() }
            }
        }

        // tabs
        Item {
            Layout.fillWidth: true
            implicitHeight: ui.px(32)

            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: 1
                color: ui.tint(0.10)
            }

            RowLayout {
                anchors.fill: parent
                spacing: 0

                Repeater {
                    model: [
                        { key: "clips", label: "Clips" },
                        { key: "settings", label: "Settings" }
                    ]
                    delegate: Item {
                        id: tab
                        readonly property bool on: ui.tabName === modelData.key
                        Layout.fillWidth: true
                        Layout.preferredWidth: 1
                        Layout.fillHeight: true

                        Txt {
                            ui: view.ui
                            anchors.centerIn: parent
                            anchors.verticalCenterOffset: -1
                            text: Tr.maybe(modelData.label)
                            font.pixelSize: ui.fs(12)
                            font.weight: tab.on ? Font.DemiBold : Font.Normal
                            opacity: tab.on ? 1 : (tabArea.containsMouse ? 0.8 : 0.5)
                        }
                        Rectangle {
                            visible: tab.on
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            height: 2
                            radius: 1
                            color: ui.accent
                        }
                        MouseArea {
                            id: tabArea
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ui.tabName = modelData.key
                        }
                    }
                }
            }
        }

        // content
        Rectangle {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.minimumHeight: 0
            radius: ui.r(2.5)
            color: ui.tint(0.035)
            border.width: 1
            border.color: ui.tint(0.07)
            clip: true

            ClipView {
                id: clipView
                anchors.fill: parent
                anchors.margins: ui.px(12)
                visible: ui.tabName !== "settings"
                svc: view.svc
                inPanel: true
                active: view.shown && visible
                onDone: ui.closeRequested()
            }
            SettingsView {
                id: settingsView
                anchors.fill: parent
                anchors.margins: ui.px(10)
                visible: ui.tabName === "settings"
                svc: view.svc
            }
        }

        // footer
        RowLayout {
            Layout.fillWidth: true
            spacing: ui.px(8)

            Rectangle {
                implicitWidth: escLabel.implicitWidth + ui.px(12)
                implicitHeight: ui.px(18)
                radius: ui.r(1)
                color: ui.tint(0.08)
                Txt { id: escLabel; ui: view.ui; anchors.centerIn: parent; text: "Esc"; font.pixelSize: ui.fs(10); opacity: 0.75 }
            }
            Txt { ui: view.ui; text: Tr.maybe("close"); font.pixelSize: ui.fs(10); opacity: 0.45 }

            Txt {
                ui: view.ui
                Layout.fillWidth: true
                elide: Text.ElideRight
                font.pixelSize: ui.fs(10)
                opacity: 0.45
                text: ui.tabName === "settings"
                    ? (settingsView.changed === 0 ? Tr.t("All settings are at their defaults")
                       : Tr.t(settingsView.changed === 1 ? "%1 setting differs from the defaults" : "%1 settings differ from the defaults", [settingsView.changed]))
                    : clipView.shortHints
            }
            Txt { ui: view.ui; visible: ui.tabName === "settings"; text: Tr.maybe("Changes apply instantly"); font.pixelSize: ui.fs(10); opacity: 0.45 }
        }
    }
}
