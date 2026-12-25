// About: what this is, which version, and where its settings live.
import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "root:/settings"
import ".."
import "root:/i18n"

CcPage {
    id: page
    property string release: ""
    FileView {
        path: Quickshell.env("HOME") + "/.local/share/aequalyn/VERSION"
        printErrors: false
        watchChanges: true
        onFileChanged: reload()
        onLoaded: page.release = String(text() || "").trim()
    }
    title: "About"
    readonly property var u: Cc.updates

    function shellQuote(s) { return "'" + String(s).replace(/'/g, "'\\''") + "'" }
    // The wordmark sits on its own above the details, centred on the page.
    ColumnLayout {
        Layout.alignment: Qt.AlignHCenter
        spacing: 12
        Image {
            Layout.alignment: Qt.AlignHCenter
            source: "root:/assets/aequalyn-wordmark.svg"
            sourceSize.width: 280; sourceSize.height: 69
            Layout.preferredWidth: 280; Layout.preferredHeight: 69
            fillMode: Image.PreserveAspectFit
            smooth: true
            layer.enabled: true
            layer.effect: MultiEffect {
                colorization: 1.0
                colorizationColor: Cc.theme.accentPrimary
            }
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            // the version installed (aequalyn's VERSION, A.B.C.D-N: VERSIONING.md) and the update channel
            text: (page.release !== "" ? page.release : "0.0") + "  ·  " + Tr.t(AequalynSettings.updateChannel === "edge" ? "edge" : "stable")
                + "  ·  " + Tr.t("Arch Linux, Hyprland and Quickshell")
            color: Cc.theme.textMuted
            font.family: Cc.sans
            font.pixelSize: 13
        }
    }
    CcSection {
        CcRow {
            icon: "\u{F06B0}"
            title: "Version"
            sub: page.u ? Tr.t("System %1  ·  shell %2", [page.u.systemCommit || "…", page.u.shellCommit || "…"]) : ""
            action: "Updates"
            onActivated: Cc.go("updates")
        }
        CcRow {
            icon: "\u{F03D8}"
            title: "Colours"
            sub: "Made from your wallpaper by matugen, or taken from a theme."
        }
        CcRow {
            icon: "\u{F024B}"
            title: "Your settings"
            sub: "~/.config/aequalyn/settings.json"
            action: "Open the folder"
            onActivated: Cc.run(["xdg-open", Quickshell.env("HOME") + "/.config/aequalyn"])
        }
        CcRow {
            icon: "\u{F00E4}"
            title: "Something does not work"
            sub: "Say what happened and send what helps to find it."
            action: "Report a problem"
            onActivated: Cc.go("report")
        }
    }
}
