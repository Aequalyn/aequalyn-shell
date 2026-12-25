// Capture's quick panel (the screenshot and recording widgets): a picture of a part of
// the screen or all of it, copied or only saved, and recording on or off; last, where
// they are kept.
import QtQuick
import QtQuick.Layouts
import Quickshell
import "root:/plugins/bar/quick"
import "root:/i18n"

QuickPopup {
    id: q
    required property var bar
    // the panel closes first, so it isn't in the picture
    function shot(mode) { q.dismissed(); Quickshell.execDetached(["sh", "-c", "sleep 0.3; exec aequalyn-screenshot " + mode]) }

    glyph: "\u{F0100}"
    title: "Capture"
    sub: q.bar.recordingActive ? "Recording the screen" : "Screenshots and recordings"
    settingsLabel: "Open the Screenshots folder"
    onSettingsClicked: { q.dismissed(); Quickshell.execDetached(["sh", "-c", 'mkdir -p "$HOME/Pictures/Screenshots" && xdg-open "$HOME/Pictures/Screenshots"']) }

    QuickLabel { text: "Screenshot" }
    GridLayout {
        Layout.fillWidth: true
        columns: 2
        columnSpacing: 8
        rowSpacing: 8
        QuickTile { glyph: "\u{F0A6B}"; title: "A part"; sub: "Saved and copied"; onToggled: q.shot("region-clip") }
        QuickTile { glyph: "\u{F0379}"; title: "The whole screen"; sub: "Saved and copied"; onToggled: q.shot("full-clip") }
        QuickTile { glyph: "\u{F0A6B}"; title: "A part, saved"; sub: "Not copied"; onToggled: q.shot("region-file") }
        QuickTile { glyph: "\u{F0379}"; title: "The screen, saved"; sub: "Not copied"; onToggled: q.shot("full-file") }
    }
    QuickWide { glyph: "\u{F03EB}"; label: "Edit the last screenshot"; onClicked: { q.dismissed(); Quickshell.execDetached(["aequalyn-screenshot", "edit"]) } }
    QuickLabel { text: "Recording" }
    QuickTile {
        visible: q.bar.recordingActive
        glyph: "\u{F04DB}"
        title: "Stop recording"
        sub: "Saved to Videos when it stops"
        on: true
        onToggled: { q.dismissed(); q.bar.toggleRecording() }
    }
    Repeater {
        model: q.bar.recordingActive ? [] : Quickshell.screens
        delegate: QuickTile {
            required property var modelData
            readonly property bool currentScreen: !!q.QsWindow.window && q.QsWindow.window.screen === modelData
            readonly property bool multi: Quickshell.screens.length > 1
            glyph: "\u{F044A}"
            title: multi ? (modelData.name ? Tr.t("Record %1", [modelData.name]) : Tr.t("Record the screen")) : "Record the screen"
            sub: multi ? (currentScreen ? "This screen · until you stop it" : "Until you stop it") : "To Videos, until you stop it"
            on: false
            onToggled: { q.dismissed(); q.bar.toggleRecording(modelData.name || "") }
        }
    }
    QuickWide {
        glyph: "\u{F0FCE}"; label: "Open the Videos folder"
        onClicked: { q.dismissed(); Quickshell.execDetached(["sh", "-c", 'xdg-open "$HOME/Videos"']) }
    }
}
