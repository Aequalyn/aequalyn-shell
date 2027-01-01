// The rules of Tidy files (PluginSettings.qml): a list, and the one being changed. What you
// change is kept as you make it; a new rule is off until you have seen what it would do.
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "root:/plugins/kit"
import "root:/i18n"

ColumnLayout {
    id: t
    required property var owner
    readonly property bool ccBody: true
    spacing: 24
    Layout.fillWidth: true
    readonly property string home: Quickshell.env("HOME")
    readonly property var rules: { const r = t.owner.val("rules", []); return Array.isArray(r) ? r : [] }
    property string editing: ""
    readonly property var rule: t.rules.find(r => r.id === t.editing) || null
    readonly property var match: t.rule && t.rule.match || ({})
    property var wrong: ({})
    property var found: null             // what the rule would do now, once asked

    readonly property var kinds: [["pictures", "Pictures"], ["videos", "Videos"], ["music", "Music"], ["documents", "Documents"], ["archives", "Archives"], ["installers", "Installers"], ["code", "Code"]]
    function short(p) { return p && p.indexOf(t.home) === 0 ? "~" + p.slice(t.home.length) : p || "" }
    function age(n) { return n === 1 ? Tr.t("after 1 day") : Tr.t("after %1 days", [n]) }
    function save(list) { t.owner.put("rules", list); t.found = null; checkSoon.restart() }
    function change(p) { t.save(t.rules.map(r => r.id === t.editing ? Object.assign({}, r, p) : r)) }
    function add(r) {
        const id = "r" + Date.now().toString(36)
        t.save(t.rules.concat([Object.assign({ id: id, on: false, name: "", from: t.home + "/Downloads", below: false, match: {}, days: 0, to: "folder", folder: "", by: "", ask: false }, r)]))
        t.editing = id
    }
    function flip(k) { const l = t.match.kinds || []; t.change({ match: Object.assign({}, t.match, { files: [], kinds: l.indexOf(k) >= 0 ? l.filter(x => x !== k) : l.concat([k]) }) }) }
    // in words, as it is read aloud
    function told(r) {
        const m = r.match || {}, which = (m.files || []).length ? m.files.join(", ") : [(m.kinds || []).map(k => Tr.t((t.kinds.find(x => x[0] === k) || ["", k])[1])).join(", "), m.ext || "", m.name ? "“" + m.name + "”" : ""].filter(x => x !== "").join(", ") || Tr.t("Every file")
        return which + (r.days > 0 ? "  ·  " + t.age(r.days) : "") + "  ·  " + t.short(r.from) + " → " + (r.to === "trash" ? Tr.t("the bin") : t.short(r.folder) || "…")
    }
    KitRun { id: check; onDone: (code, out) => { try { t.wrong = JSON.parse(out) } catch (e) {} } }
    Timer { id: checkSoon; interval: 700; running: true; onTriggered: check.start(["aequalyn-tidy", "check"]) }
    KitRun { id: look; seconds: 60; maxOut: 4000000; onDone: (code, out) => { try { t.found = JSON.parse(out) } catch (e) { t.found = [] } } }

    // a folder or files, in the desktop's own chooser
    Process {
        id: pick
        property string what: ""
        function ask(w, at) {
            if (running) return
            what = w
            command = ["zenity", "--file-selection", "--filename=" + (at || t.home) + "/"].concat(w === "files" ? ["--multiple", "--separator=\n"] : ["--directory"])
            running = true
        }
        stdout: StdioCollector { onStreamFinished: {
            const l = text.split("\n").filter(x => x !== "")
            if (!l.length || !t.rule) return
            if (pick.what === "files") {
                const dir = l[0].slice(0, l[0].lastIndexOf("/"))
                t.change({ from: dir, below: false, match: { files: l.filter(x => x.slice(0, x.lastIndexOf("/")) === dir).map(x => x.slice(dir.length + 1)) } })
            } else t.change(pick.what === "from" ? { from: l[0] } : { folder: l[0] })
        } }
    }

    // a field of the rule being changed: filled when another one is, kept as it is typed
    component Words: CcField {
        id: w
        property var read: null
        property var write: null
        property bool filling: false
        property string of: t.editing
        function fill() {
            const r = t.rules.find(x => x.id === w.of)
            w.filling = true
            w.text = r ? String(w.read(r) || "") : ""
            w.filling = false
        }
        Layout.fillWidth: true
        onOfChanged: w.fill()
        onTextChanged: if (!w.filling && t.rule && t.editing === w.of) w.write(w.text)
    }

    CcSection {
        title: "Rules"
        hint: "Each looks in one folder and puts the files you mean somewhere else. The first rule that means a file has it. Nothing is ever deleted: the most is the bin."
        Repeater {
            model: t.rules
            CcRow {
                required property var modelData
                icon: modelData.to === "trash" ? "\u{F01B4}" : "\u{F024B}"
                title: modelData.name || Tr.t("A rule")
                sub: t.wrong[modelData.id] ? Tr.t("Not run: %1", [Tr.maybe(t.wrong[modelData.id])]) : t.told(modelData)
                highlight: t.editing === modelData.id
                action: t.editing === modelData.id ? "Done" : "Change"
                onActivated: { t.editing = t.editing === modelData.id ? "" : modelData.id; t.found = null }
                action2: "Remove"
                danger2: true
                onActivated2: { const id = modelData.id; t.save(t.rules.filter(r => r.id !== id)) }
                CcSwitch { checked: modelData.on === true; onToggled: v => { const id = modelData.id; t.save(t.rules.map(r => r.id === id ? Object.assign({}, r, { on: v }) : r)) } }
            }
        }
        Flow {
            Layout.fillWidth: true
            spacing: 8
            CcButton { text: "A new rule"; icon: "\u{F0415}"; primary: true; onClicked: t.add({}) }
            CcButton { text: "Downloads into folders by kind"; onClicked: t.add({ name: Tr.t("Downloads by kind"), folder: t.home + "/Downloads", by: "kind", days: 1, match: { kinds: t.kinds.map(k => k[0]) } }) }
            CcButton { text: "Pictures to Pictures"; onClicked: t.add({ name: Tr.t("Downloaded pictures"), folder: t.home + "/Pictures", days: 1, match: { kinds: ["pictures"] } }) }
            CcButton { text: "Old installers to the bin"; onClicked: t.add({ name: Tr.t("Old installers"), to: "trash", days: 30, ask: true, match: { kinds: ["installers"] } }) }
        }
    }

    CcSection {
        visible: t.rule !== null
        title: "Which files"
        hint: "Everything you fill in has to fit. Hidden files, unfinished downloads and files in use are always left alone."
        Words { placeholder: "A name for this rule"; read: r => r.name; write: w => t.change({ name: w }) }
        CcRow { title: "In this folder"; sub: t.rule ? t.short(t.rule.from) : ""; action: "Choose"; onActivated: pick.ask("from", t.rule.from) }
        CcToggle { visible: !(t.match.files || []).length; title: "And in the folders inside it"; checked: !!t.rule && t.rule.below === true; onToggled: v => t.change({ below: v }) }
        CcRow {
            title: "Only these files"
            sub: (t.match.files || []).length ? t.match.files.join(", ") : Tr.t("Choose single files, and nothing else is touched.")
            action: "Choose"
            action2: (t.match.files || []).length ? "Clear" : ""
            onActivated: pick.ask("files", t.rule.from)
            onActivated2: t.change({ match: {} })
        }
        Flow {
            visible: !(t.match.files || []).length
            Layout.fillWidth: true
            spacing: 8
            Repeater { model: t.kinds; CcButton { required property var modelData; text: modelData[1]; primary: (t.match.kinds || []).indexOf(modelData[0]) >= 0; onClicked: t.flip(modelData[0]) } }
        }
        RowLayout {
            visible: !(t.match.files || []).length
            Layout.fillWidth: true
            spacing: 10
            Words { placeholder: "Endings, like pdf, docx"; read: r => (r.match || {}).ext; write: w => t.change({ match: Object.assign({}, t.match, { ext: w }) }) }
            Words { placeholder: "In the name, like invoice"; read: r => (r.match || {}).name; write: w => t.change({ match: Object.assign({}, t.match, { name: w }) }) }
        }
        CcSlider { title: "Not touched for"; value: t.rule ? Number(t.rule.days) || 0 : 0; from: 0; to: 365; step: 1; format: v => v > 0 ? t.age(v) : Tr.t("Any time"); onCommitted: v => t.change({ days: v }) }
    }
    CcSection {
        visible: t.rule !== null
        title: "Where they go"
        CcSegments { options: [{ key: "folder", label: "A folder" }, { key: "trash", label: "The bin" }]; current: t.rule ? t.rule.to : ""; onChosen: key => t.change({ to: key }) }
        CcRow { visible: !!t.rule && t.rule.to === "folder"; title: "This folder"; sub: t.rule ? t.short(t.rule.folder) || Tr.t("None yet") : ""; action: "Choose"; onActivated: pick.ask("folder", t.rule.folder || t.home) }
        CcSegments { visible: !!t.rule && t.rule.to === "folder"; options: [{ key: "", label: "All together" }, { key: "kind", label: "A folder for each kind" }, { key: "month", label: "A folder for each month" }]; current: t.rule ? t.rule.by : ""; onChosen: key => t.change({ by: key }) }
        CcToggle { title: "Ask me first"; sub: "A message once a day, when there is something to put away."; checked: !!t.rule && t.rule.ask === true; onToggled: v => t.change({ ask: v }) }
        CcRow {
            title: "What would it do now?"
            sub: t.found === null ? Tr.t("Nothing is moved by looking.") : t.found.length === 0 ? Tr.t("Nothing: no file fits right now.")
                : t.found.slice(0, 6).map(f => f.from.slice(f.from.lastIndexOf("/") + 1) + " → " + (f.to ? t.short(f.to.slice(0, f.to.lastIndexOf("/"))) : Tr.t("the bin"))).join("\n") + (t.found.length > 6 ? "\n" + Tr.t("and %1 more", [t.found.length - 6]) : "")
            action: look.running ? "Looking…" : "Look"
            onActivated: look.start(["aequalyn-tidy", "look", t.editing])
        }
    }
    CcSection {
        title: "After it"
        CcToggle { title: "Tell me what was put away"; sub: "With a button that puts it back."; checked: t.owner.val("tell", true) === true; onToggled: v => t.owner.put("tell", v) }
    }
}
