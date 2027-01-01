// The settings of a built-in pack plugin that has some, shown in the Store's plugin
// section when you open that plugin. `plugin` is its id. Each writes to the
// plugin's own file (KitStore) while it runs; while it is off, they wait.
import QtQuick
import QtQuick.Layouts
import Quickshell
import "root:/settings"
import "root:/plugins/kit"
import "root:/i18n"
import "root:/plugins/modes/Modes.js" as ModeList

ColumnLayout {
    id: ps
    property string plugin: ""
    readonly property bool ccBody: true
    spacing: 24
    Layout.fillWidth: true

    readonly property bool on: AequalynSettings.enabledPlugins.indexOf(plugin) >= 0
    // Sandboxed plugins own their KitStore in the watchdog process; the bridge
    // reads and writes it there, and takes the direct route for in-process ones.
    function val(key, fallback) { return SandboxSettings.value(ps.plugin, key, fallback) }
    function put(key, value) { SandboxSettings.setValue(ps.plugin, key, value) }
    // which of these has settings here
    readonly property bool has: ["weather", "diskWatch", "batteryGuard", "nightLight", "breaks", "island", "modes", "privacy", "tips", "tidy"].indexOf(plugin) >= 0

    Component.onCompleted: SandboxSettings.refresh(ps.plugin)
    onPluginChanged: SandboxSettings.refresh(ps.plugin)
    onOnChanged: if (ps.on) SandboxSettings.refresh(ps.plugin)

    CcNote {
        visible: ps.has && !ps.on
        text: "Turn it on above to change its settings."
    }

    // ---- weather ----------------------------------------------------------------------
    CcSection {
        visible: ps.plugin === "weather" && ps.on
        title: "Where"
        hint: "A town, or empty for where your connection says you are. From wttr.in, every half hour."
        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            CcField {
                id: placeField
                Layout.fillWidth: true
                placeholder: "A town, like Bucharest"
                text: String(ps.val("place", ""))
                onAccepted: ps.put("place", placeField.text.trim())
            }
            CcButton { text: "Set"; primary: true; onClicked: ps.put("place", placeField.text.trim()) }
        }
        CcChoice {
            options: [{ key: "c", label: "Celsius" }, { key: "f", label: "Fahrenheit" }]
            current: String(ps.val("units", "c"))
            onChosen: key => ps.put("units", key)
        }
        CcNote { text: "The weather widget shows it on the bar: add it on the Bar page." }
    }

    // ---- island -----------------------------------------------------------------------
    CcSection {
        visible: ps.plugin === "island" && ps.on
        title: "How it opens"
        hint: "Super + Alt + I always opens it. Files dragged to the top edge open its tray."
        CcToggle {
            title: "At the screen's top edge"
            sub: "The pointer against the middle of it opens the island."
            checked: ps.val("edge", true) === true
            onToggled: v => ps.put("edge", v)
        }
        CcSlider {
            visible: ps.val("edge", true) === true
            title: "After"
            value: Number(ps.val("wait", 250))
            from: 0; to: 1000; step: 50; unit: " ms"
            onCommitted: v => ps.put("wait", v)
        }
    }

    // ---- modes ------------------------------------------------------------------------
    Repeater {
        model: ps.plugin === "modes" && ps.on ? ModeList.list : []
        CcSection {
            id: mode
            required property var modelData
            readonly property var now: ModeList.of(modelData.id, ps.val(modelData.id, null))
            function change(patch) { ps.put(modelData.id, Object.assign({}, ps.val(modelData.id, null) || {}, patch)) }
            title: modelData.name
            CcToggle { title: "Do not disturb"; checked: mode.now.dnd === true; onToggled: v => mode.change({ dnd: v }) }
            CcToggle { title: "Keep awake"; checked: mode.now.awake === true; onToggled: v => mode.change({ awake: v }) }
            CcRow {
                title: "Power"
                CcSegments {
                    Layout.preferredWidth: 420
                    options: [{ key: "", label: "As it is" }, { key: "saver", label: "Saver" }, { key: "balanced", label: "Balanced" }, { key: "performance", label: "Performance" }]
                    current: mode.now.power
                    onChosen: key => mode.change({ power: key })
                }
            }
            CcRow {
                title: "Its own wallpaper"
                sub: mode.now.wallpaper ? mode.now.wallpaper.slice(mode.now.wallpaper.lastIndexOf("/") + 1) : "None: the wallpaper stays as it is."
                action: mode.now.wallpaper ? "Remove" : "Use the one showing now"
                onActivated: mode.now.wallpaper ? mode.change({ wallpaper: "" }) : Quickshell.execDetached(["qs", "-p", Quickshell.shellDir, "ipc", "call", "modes", "wallpaper", mode.modelData.id])
            }
        }
    }

    // ---- privacy ----------------------------------------------------------------------
    CcSection {
        visible: ps.plugin === "privacy" && ps.on
        title: "What one key does"
        hint: "Super + Alt + P, and again or Esc to put it all back. Messages are always held back meanwhile."
        CcToggle { title: "Cover the screens"; sub: "With your wallpaper and the time. It doesn't lock the computer."; checked: ps.val("cover", true) === true; onToggled: v => ps.put("cover", v) }
        CcToggle { title: "Microphone off"; checked: ps.val("mic", true) === true; onToggled: v => ps.put("mic", v) }
        CcToggle { title: "Pause what plays"; checked: ps.val("pause", true) === true; onToggled: v => ps.put("pause", v) }
    }
    CcSection {
        visible: ps.plugin === "privacy" && ps.on
        title: "While your screen is shared"
        CcToggle { title: "Hold messages back"; sub: "So nobody in the call reads them. They wait in the history."; checked: ps.val("sharing", true) === true; onToggled: v => ps.put("sharing", v) }
    }

    // ---- tidy -------------------------------------------------------------------------
    Loader { Layout.fillWidth: true; visible: active; active: ps.plugin === "tidy" && ps.on; sourceComponent: TidyRules { owner: ps } }

    // ---- tips -------------------------------------------------------------------------
    CcSection {
        visible: ps.plugin === "tips" && ps.on
        title: "For how long"
        hint: "One tip a day. What you already use is left out, and each comes once before any comes again."
        CcSegments {
            options: [{ key: "week", label: "The first week" }, { key: "days", label: "A number of days" }, { key: "always", label: "Every day" }]
            current: String(ps.val("period", "week"))
            onChosen: key => ps.put("period", key)
        }
        CcSlider {
            visible: ps.val("period", "week") === "days"
            title: "Days"
            value: Number(ps.val("days", 30))
            from: 2; to: 90; step: 1
            onCommitted: v => ps.put("days", Math.round(v))
        }
        CcSlider {
            title: "At"
            value: Number(ps.val("hour", 10))
            from: 0; to: 23; step: 1
            format: v => Tr.date(new Date(2026, 0, 1, Math.round(v)), "HH:mm")
            onCommitted: v => ps.put("hour", Math.round(v))
        }
        CcRow { title: "Try it"; sub: "Shows the next tip now."; action: "Show one"; onActivated: Quickshell.execDetached(["qs", "-p", Quickshell.shellDir, "ipc", "call", "tips", "now"]) }
    }

    // ---- disk watch -------------------------------------------------------------------
    CcSection {
        visible: ps.plugin === "diskWatch" && ps.on
        title: "When to say so"
        hint: "Watches /, /home, /boot and /var: one message, until the disk has room again."
        CcSlider {
            title: "Less free than"
            value: Number(ps.val("percent", 10))
            from: 3; to: 30; step: 1
            format: v => Math.round(v) + "%"
            onCommitted: v => ps.put("percent", Math.round(v))
        }
    }

    // ---- battery guard ----------------------------------------------------------------
    CcSection {
        visible: ps.plugin === "batteryGuard" && ps.on
        title: "When to say so"
        hint: "Once each time. Quiet on a computer without a battery."
        CcSlider {
            title: "Low"
            value: Number(ps.val("low", 20))
            from: 10; to: 50; step: 5
            format: v => Math.round(v) + "%"
            onCommitted: v => ps.put("low", Math.round(v))
        }
        CcSlider {
            title: "Nearly empty"
            value: Number(ps.val("critical", 10))
            from: 3; to: 20; step: 1
            format: v => Math.round(v) + "%"
            onCommitted: v => ps.put("critical", Math.round(v))
        }
        CcToggle {
            title: "Say when it is full"
            sub: "While charging, so you can unplug it."
            checked: ps.val("full", true) === true
            onToggled: v => ps.put("full", v)
        }
    }

    // ---- night light ------------------------------------------------------------------
    CcSection {
        visible: ps.plugin === "nightLight" && ps.on
        title: "When"
        hint: "Drawn by Hyprland itself; needs nothing extra."
        CcChoice {
            options: [{ key: "schedule", label: "On a schedule" }, { key: "on", label: "On now" }, { key: "off", label: "Off now" }]
            current: String(ps.val("mode", "schedule"))
            onChosen: key => ps.put("mode", key)
        }
        CcSlider {
            visible: ps.val("mode", "schedule") === "schedule"
            title: "From"
            value: Number(ps.val("from", 20))
            from: 0; to: 23; step: 1
            format: v => Math.round(v) + ":00"
            onCommitted: v => ps.put("from", Math.round(v))
        }
        CcSlider {
            visible: ps.val("mode", "schedule") === "schedule"
            title: "Until"
            value: Number(ps.val("to", 7))
            from: 0; to: 23; step: 1
            format: v => Math.round(v) + ":00"
            onCommitted: v => ps.put("to", Math.round(v))
        }
        CcSlider {
            title: "Warmth"
            value: Number(ps.val("warmth", 50))
            from: 10; to: 100; step: 5
            format: v => Math.round(v) + "%"
            onCommitted: v => ps.put("warmth", Math.round(v))
        }
    }

    // ---- break reminder ---------------------------------------------------------------
    CcSection {
        visible: ps.plugin === "breaks" && ps.on
        title: "How often"
        hint: "Look at something far away for twenty seconds. Quiet while you are away."
        CcSlider {
            title: "Every"
            value: Number(ps.val("minutes", 20))
            from: 10; to: 90; step: 5
            format: v => Math.round(v) + " min"
            onCommitted: v => ps.put("minutes", Math.round(v))
        }
    }
}
