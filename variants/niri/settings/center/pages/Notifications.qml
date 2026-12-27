// Notifications: how they look, where and how long they show, when it stays quiet, what each
// app and website may do, and which browsers go on receiving while they are closed.
// The rules themselves are plugins/notifications/js/Rules.js.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "root:/settings"
import "root:/plugins/notifications"
import ".."
import "root:/i18n"

CcPage {
    id: page
    title: "Notifications"
    sub: "How messages from apps and websites pop up, and which ones may."
    readonly property var cfg: AequalynSettings.notificationsCfg
    function set(key, value) { const p = {}; p[key] = value; AequalynSettings.setNotifications(p) }
    function hour(h) { return Tr.date(new Date(2026, 0, 1, h, 0), "HH:mm") }
    property string query: ""
    property bool all: false
    readonly property var senders: NotificationService.senders.filter(s => s.label.toLowerCase().indexOf(page.query.trim().toLowerCase()) >= 0)

    CcRow {
        icon: "\u{F009A}"
        title: "Try it"
        sub: "One message, or several from the same sender at once."
        action: "Send one"
        action2: "Send several"
        onActivated: Quickshell.execDetached(["notify-send", "-a", "Aequalyn", Tr.t("Notifications"), Tr.t("This is where they pop up.")])
        onActivated2: Quickshell.execDetached(["sh", "-c", 'for i in 1 2 3 4; do notify-send -a Aequalyn "$1 $i" "$2"; done', "sh",
            Tr.t("Notifications"), Tr.t("This is where they pop up.")])
    }

    CcSection {
        title: "Style"
        hint: "Every style follows your theme and the look of your panels. Compact has a large picture and a frame in the accent colour; one line is for a glance."
        CcSegments {
            options: [{ key: "card", label: "Card" }, { key: "compact", label: "Compact" }, { key: "line", label: "One line" }]
            current: page.cfg.style
            onChosen: key => page.set("style", key)
        }
        CcSlider {
            title: "Width"
            from: 300; to: 560; step: 10; unit: " px"
            value: page.cfg.width
            onCommitted: v => page.set("width", v)
        }
        CcRow {
            title: "Text size"
            CcSegments {
                Layout.preferredWidth: 300
                options: [{ key: "small", label: "Small" }, { key: "normal", label: "Normal" }, { key: "large", label: "Large" }]
                current: page.cfg.text
                onChosen: key => page.set("text", key)
            }
        }
        CcToggle { title: "Pictures and icons"; checked: page.cfg.icons; onToggled: v => page.set("icons", v) }
        CcToggle { title: "Show the time left"; checked: page.cfg.bar; onToggled: v => page.set("bar", v) }
        CcToggle {
            title: "Hide what messages say"
            sub: "Only who sent it shows on screen; the text waits in the history."
            checked: page.cfg.hideText
            onToggled: v => page.set("hideText", v)
        }
    }

    CcSection {
        title: "Where they pop up"
        hint: "Beside the bar and the docks, never over them."
        CcSegments {
            options: [
                { key: "top-left", label: "Top left" }, { key: "top-center", label: "Top middle" },
                { key: "top-right", label: "Top right" }, { key: "middle-left", label: "Middle left" },
                { key: "middle-right", label: "Middle right" }, { key: "bottom-left", label: "Bottom left" },
                { key: "bottom-center", label: "Bottom middle" }, { key: "bottom-right", label: "Bottom right" }
            ]
            current: AequalynSettings.notificationPosition
            onChosen: key => AequalynSettings.apply("notificationPosition", key)
        }
        CcSegments {
            visible: Quickshell.screens.length > 1
            options: [{ key: "all", label: "On every screen" }, { key: "focused", label: "On the screen in use" }]
            current: page.cfg.screen
            onChosen: key => page.set("screen", key)
        }
    }

    CcSection {
        title: "How long and how many"
        hint: "The pointer over one holds it. Urgent ones stay until you close them."
        CcSegments {
            options: [{ key: 0, label: "As each app asks" }, { key: 3, label: "3 s" }, { key: 5, label: "5 s" }, { key: 10, label: "10 s" },
                { key: 20, label: "20 s" }, { key: -1, label: "Until I close them" }]
            current: page.cfg.seconds
            onChosen: key => page.set("seconds", key)
        }
        CcSlider {
            title: "At most on screen"
            from: 1; to: 10; step: 1
            value: page.cfg.max
            onCommitted: v => page.set("max", v)
        }
        CcToggle {
            title: "One card for each sender"
            sub: "Many messages at once become a single card with their number."
            checked: page.cfg.group
            onToggled: v => page.set("group", v)
        }
    }

    CcSection {
        title: "Do not disturb"
        hint: "Nothing pops up; everything is kept in the history."
        CcToggle {
            title: "Now"
            checked: NotificationService.doNotDisturb
            onToggled: v => NotificationService.doNotDisturb = v
        }
        CcToggle {
            title: "Every day, at these hours"
            checked: page.cfg.hours
            onToggled: v => page.set("hours", v)
        }
        CcSlider {
            visible: page.cfg.hours
            title: "From"
            from: 0; to: 23; step: 1; format: page.hour
            value: page.cfg.from
            onCommitted: v => page.set("from", v)
        }
        CcSlider {
            visible: page.cfg.hours
            title: "Until"
            from: 0; to: 23; step: 1; format: page.hour
            value: page.cfg.to
            onCommitted: v => page.set("to", v)
        }
        CcToggle {
            title: "Let urgent ones through"
            sub: "An empty battery, a failed disk."
            checked: page.cfg.urgent
            onToggled: v => page.set("urgent", v)
        }
    }

    CcSection {
        title: "Websites while the browser is closed"
        hint: "Messages from websites you allowed arrive through the browser. While it is closed they wait, then come all at once. Kept running without a window, it shows each one as it arrives; it uses some memory for that."
        Repeater {
            model: page.browsers
            CcToggle {
                required property var modelData
                title: modelData.label
                checked: page.cfg.background.indexOf(modelData.key) >= 0
                onToggled: v => page.keep(modelData.key, v)
            }
        }
        CcNote {
            visible: page.listed && page.browsers.length === 0
            text: "No browser here can do this. It takes Chromium, Chrome, Brave, Edge or Vivaldi."
        }
        CcNote { text: "Firefox and the browsers made from it can't run without a window: their messages arrive while one is open." }
    }
    property var browsers: []
    property bool listed: false
    Process {
        running: true
        command: ["aequalyn-web-notifications", "list"]
        stdout: StdioCollector {
            onStreamFinished: { try { page.browsers = JSON.parse(text) } catch (e) {} page.listed = true }
        }
    }
    function keep(key, on) {
        const rest = page.cfg.background.filter(k => k !== key)
        page.set("background", on ? rest.concat([key]) : rest)
        // turned off: it ends now, unless a window of a browser is open
        const word = key === "google-chrome" ? "chrome" : key.replace("microsoft-", "")
        if (!on && !ToplevelManager.toplevels.values.some(w => /chrom|brave|edge|vivaldi/i.test(w.appId) || String(w.appId).toLowerCase().indexOf(word) >= 0))
            Quickshell.execDetached(["aequalyn-web-notifications", "stop", key])
    }

    CcSection {
        title: "Apps and websites"
        hint: "Everyone who sent you something. Always also shows during do not disturb."
        CcToggle {
            title: "Open web apps in their own window"
            sub: "A click on a message from one of your web apps opens that web app, not a browser tab. Other websites open in the browser."
            checked: page.cfg.ownWindow
            onToggled: v => page.set("ownWindow", v)
        }
        CcField {
            visible: NotificationService.senders.length > 8
            Layout.fillWidth: true
            placeholder: "Search apps and websites"
            onTextChanged: page.query = text
        }
        Repeater {
            model: page.all ? page.senders : page.senders.slice(0, 8)
            CcRow {
                required property var modelData
                icon: modelData.key.indexOf("site:") === 0 ? "\u{F059F}" : "\u{F0614}"
                title: modelData.label
                translated: false
                CcSegments {
                    Layout.fillWidth: false
                    Layout.preferredWidth: 480
                    options: [{ key: "", label: "Shown" }, { key: "always", label: "Always" }, { key: "quiet", label: "History only" }, { key: "off", label: "Never" }]
                    current: modelData.rule
                    onChosen: key => NotificationService.setRule(modelData.key, key)
                }
            }
        }
        CcButton {
            visible: page.senders.length > 8
            text: page.all ? "See less" : "See more"
            onClicked: page.all = !page.all
        }
        CcNote { visible: NotificationService.senders.length === 0; text: "Nobody yet. They are listed here once they send something." }
    }
}
