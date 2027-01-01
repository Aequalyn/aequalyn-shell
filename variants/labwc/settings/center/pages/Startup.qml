// Start-up: the apps that open at login, each on its workspace and screen. Every session has
// a list of its own, or uses another one's (settings/Startup.js; settings.json, "startup").
// aequalyn-startup opens them, from aequalyn-session-start, once per login.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "root:/settings"
import "root:/i18n"
import "root:/settings/Startup.js" as Startup
import ".."

CcPage {
    id: page
    title: "Start-up"
    sub: "Apps that open by themselves when you log in, each on the workspace and screen you pick."

    readonly property var cfg: Startup.clean(AequalynSettings.startupCfg)
    function set(next) { AequalynSettings.startupCfg = next; AequalynSettings.save() }

    // the session this desktop is (aequalyn-session-start says so)
    readonly property string running: {
        const s = String(Quickshell.env("AEQUALYN_COMPOSITOR") || "")
        return Startup.sessions.indexOf(s) >= 0 ? s : Quickshell.env("NIRI_SOCKET") ? "niri" : Quickshell.env("LABWC_PID") ? "labwc" : "hyprland"
    }
    property string session: running
    readonly property var apps: Startup.list(cfg, session)
    readonly property var sharers: Startup.sharers(cfg, session)
    property int opened: -1         // the app whose workspace and screen are shown
    property bool adding: false
    onSessionChanged: { page.opened = -1; page.adding = false }

    // (one that does not tell its model says "Unknown": it is known by its connector alone)
    readonly property var screens: Quickshell.screens.map(s => ({ name: s.name, x: s.x, y: s.y,
        model: /^unknown$/i.test(String(s.model || "")) ? "" : String(s.model || "") }))
    readonly property var mainOne: Startup.mainScreen(cfg, screens)
    function screenLabel(s) { return s.model ? s.name + " (" + s.model + ")" : s.name }
    // the connected screens, and the chosen one when it is not plugged in now
    function screenOptions(first, name, model) {
        const out = [{ key: "", label: first }].concat(page.screens.map(s => ({ key: s.name, label: page.screenLabel(s) })))
        if (name && !Startup.findScreen(page.screens, name, model))
            out.push({ key: name, label: Tr.t("%1 (not plugged in)", [name]) })
        return out
    }
    function screenNow(name, model) {
        const s = Startup.findScreen(page.screens, name, model)
        return s ? s.name : name
    }
    function where(e) {
        const s = Startup.findScreen(page.screens, e.screen, e.model)
        if (e.screen && !s) return Tr.t("Workspace %1 on the main screen, until %2 is plugged in", [e.workspace, e.screen])
        return s ? Tr.t("Workspace %1 on %2", [e.workspace, s.name]) : Tr.t("Workspace %1 on the main screen", [e.workspace])
    }
    function iconOf(app) {
        const name = app ? String(app.icon || "") : ""
        if (name === "") return ""
        return name.charAt(0) === "/" ? "file://" + name : String(Quickshell.iconPath(name, true) || "")
    }

    // what else starts at login: the apps' own services and entries, and the user's own lines
    // (aequalyn-startup others). It is about the session that runs now, whichever tab is open
    property var others: []
    property string openedOther: ""
    property string wrong: ""
    readonly property string helper: Quickshell.env("HOME") + "/.local/bin/aequalyn-startup"
    Process {
        id: looks
        running: true
        command: [page.helper, "others"]
        stdout: StdioCollector {
            onStreamFinished: {
                try { page.others = JSON.parse(String(text)) } catch (e) { page.others = [] }
            }
        }
    }
    Process {
        id: turns
        stderr: StdioCollector { onStreamFinished: page.wrong = String(text).trim().replace(/^aequalyn-startup: /, "") }
        onExited: looks.running = true
    }
    function turn(e, on) {
        if (turns.running) return
        page.wrong = ""
        page.others = page.others.map(o => o.key === e.key ? Object.assign({}, o, { on: on }) : o)
        turns.command = [page.helper, "other", e.key, on ? "on" : "off"]
        turns.running = true
    }
    function how(e) {
        const by = e.kind === "service" ? Tr.t("By its own service, %1", [e.from])
            : e.kind === "autostart" ? Tr.t("By its own start-up entry, %1", [e.from]) : Tr.t("By a line in your file %1", [e.from])
        return e.here ? by : by + " · " + Tr.t("not in this session")
    }

    CcTabs {
        options: Startup.sessions.map(s => ({ key: s, label: Startup.names[s] }))
        current: page.session
        onChosen: k => page.session = k
    }

    CcToggle {
        title: "Open what was open last time"
        sub: "After a restart, planned or not, your apps come back on their screens and workspaces, besides the ones chosen below. What you typed and didn't save can't come back."
        checked: AequalynSettings.enabledPlugins.indexOf("windowMemory") >= 0
        onToggled: v => AequalynSettings.togglePlugin("windowMemory", v)
    }
    CcSection {
        title: "Which list"
        hint: "Each session can have its own apps, or open the same ones as another."
        CcChoice {
            options: [{ key: "", label: "Its own list" }].concat(Startup.sessions.filter(s => s !== page.session)
                .map(s => ({ key: s, label: Tr.t("Same as %1", [Startup.names[s]]) })))
            // sharing goes both ways: whichever of the two holds the list, it is the same one
            current: page.sharers.length ? page.sharers[0] : ""
            onChosen: k => { page.opened = -1; page.set(Startup.share(page.cfg, page.session, k)) }
        }
        CcNote {
            visible: page.sharers.length > 0
            text: Tr.t("What you change here changes for %1 too.", [page.sharers.map(s => Startup.names[s]).join(", ")])
        }
    }

    CcSection {
        title: "Apps"
        hint: "Click an app to pick its workspace and screen."
        CcNote { visible: page.apps.length === 0; text: "No apps in your list yet." }
        Repeater {
            model: page.apps
            delegate: ColumnLayout {
                id: item
                required property var modelData
                required property int index
                readonly property var app: { AppEntries.rev; return AppEntries.byId(item.modelData.app) }
                readonly property bool open: page.opened === item.index
                Layout.fillWidth: true
                spacing: 12
                CcRow {
                    translated: false       // the app's own name; `where` is translated already
                    icon: page.iconOf(item.app) === "" ? "\u{F08C6}" : ""
                    iconSource: page.iconOf(item.app)
                    title: item.app ? item.app.name : item.modelData.app
                    sub: item.app ? page.where(item.modelData) : Tr.t("Not installed")
                    clickable: true
                    highlight: item.open
                    onClicked: page.opened = item.open ? -1 : item.index
                    CcSwitch {
                        checked: item.modelData.on
                        onToggled: v => page.set(Startup.edit(page.cfg, page.session, item.index, { on: v }))
                    }
                }
                ColumnLayout {
                    visible: item.open
                    Layout.fillWidth: true
                    Layout.bottomMargin: 12
                    spacing: 10
                    CcNote { text: "Workspace" }
                    CcChoice {
                        options: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10].map(n => ({ key: n, label: String(n) }))
                        current: item.modelData.workspace
                        onChosen: k => page.set(Startup.edit(page.cfg, page.session, item.index, { workspace: k }))
                    }
                    CcNote { text: "Screen" }
                    CcChoice {
                        options: page.screenOptions("Main screen", item.modelData.screen, item.modelData.model)
                        current: page.screenNow(item.modelData.screen, item.modelData.model)
                        onChosen: k => {
                            const s = page.screens.find(x => x.name === k)
                            if (k !== "" && !s) return      // the one not plugged in, already chosen
                            page.set(Startup.edit(page.cfg, page.session, item.index, { screen: k, model: s ? s.model : "" }))
                        }
                    }
                    CcButton {
                        text: "Remove"; danger: true
                        onClicked: { page.opened = -1; page.set(Startup.remove(page.cfg, page.session, item.index)) }
                    }
                }
            }
        }
        CcButton {
            text: page.adding ? "Cancel" : "Add an app"
            primary: !page.adding
            onClicked: page.adding = !page.adding
        }
        CcSearchableChoice {
            visible: page.adding
            translated: false
            placeholder: Tr.t("Search your apps")
            options: page.adding ? AppEntries.apps.map(a => ({ key: a.id, label: a.name })) : []
            onChosen: k => {
                page.adding = false
                page.set(Startup.add(page.cfg, page.session, k, 1))
                page.opened = page.apps.length - 1
            }
        }
    }

    CcSection {
        title: "Starting by themselves"
        hint: "Apps that asked to start at login, and services you turned on. Off keeps the app: it only stops opening by itself, from the next login."
        CcNote { visible: page.others.length === 0; text: "Nothing else starts by itself." }
        Repeater {
            model: page.others
            delegate: ColumnLayout {
                id: other
                required property var modelData
                readonly property var app: { AppEntries.rev; return modelData.app ? AppEntries.byId(modelData.app) : null }
                readonly property string picture: page.iconOf(other.app || modelData)
                readonly property bool can: modelData.app !== "" && !modelData.fixed
                readonly property bool open: can && page.openedOther === modelData.key
                Layout.fillWidth: true
                spacing: 12
                CcRow {
                    translated: false       // the app's own name; how() is translated already
                    icon: other.picture === "" ? "\u{F08C6}" : ""
                    iconSource: other.picture
                    title: other.modelData.name
                    sub: page.how(other.modelData)
                    clickable: other.can
                    highlight: other.open
                    onClicked: page.openedOther = other.open ? "" : other.modelData.key
                    CcSwitch {
                        visible: !other.modelData.fixed
                        checked: other.modelData.on
                        onToggled: v => page.turn(other.modelData, v)
                    }
                }
                ColumnLayout {
                    visible: other.open
                    Layout.fillWidth: true
                    Layout.bottomMargin: 12
                    spacing: 10
                    CcNote { text: "It opens where it likes. In your list, you pick its workspace and screen." }
                    CcButton {
                        text: "Move it to my list"
                        onClicked: {
                            const e = other.modelData
                            page.openedOther = ""
                            if (e.on) page.turn(e, false)
                            page.session = page.running
                            if (!page.apps.some(a => a.app === e.app)) page.set(Startup.add(page.cfg, page.session, e.app, 1))
                            page.opened = page.apps.findIndex(a => a.app === e.app)
                        }
                    }
                }
            }
        }
        CcNote { visible: page.wrong !== ""; color: Cc.theme.accentRed; translated: false; text: page.wrong }
    }

    CcSection {
        title: "Main screen"
        hint: "Where an app opens when its own screen is not plugged in, on the same workspace. Automatic is the laptop's own screen, or the one at the top left."
        CcChoice {
            options: page.screenOptions("Automatic", page.cfg.main.screen, page.cfg.main.model)
            current: page.screenNow(page.cfg.main.screen, page.cfg.main.model)
            onChosen: k => {
                const s = page.screens.find(x => x.name === k)
                if (k === "" || s) page.set(Startup.setMain(page.cfg, s || null))
            }
        }
        CcNote { visible: page.mainOne !== null; text: page.mainOne ? Tr.t("Now: %1", [page.screenLabel(page.mainOne)]) : "" }
    }

    CcSection {
        visible: page.session === page.running && page.apps.some(e => e.on)
        title: "Try it"
        hint: "Opens the apps now, as the next login will. One that is open already may open again."
        CcButton {
            text: "Open them now"
            onClicked: Cc.run([Quickshell.env("HOME") + "/.local/bin/aequalyn-startup", "now"])
        }
    }
}
