// Updates: which commit this machine runs, whether GitHub has newer ones, the
// update itself, and the system packages (Arch + AUR, Flatpak, Snap, AppImages).
//
// Aequalyn on this machine is a few git clones, all owned by root: the system tree
// (/usr/share/aequalyn, from Aequalyn/aequalyn), the shell inside it (shell/, from
// Aequalyn/aequalyn-shell), and the themes,
// package lists and installer (/var/lib/aequalyn/src; a missing one counts as behind:
// the next update makes it). Reading them as the user needs git's safe.directory, given
// per command so nothing has to be set up first.
//
// The system packages are checked and updated by aequalyn-pkg-updates. Arch and AUR
// are one source: with yay, paru or another AUR helper installed they always go
// together, otherwise AUR is left out.
import QtQuick
import Quickshell
import Quickshell.Io
import "root:/settings"
import "root:/plugins/store"
import "root:/i18n"

Item {
    id: svc
    property string systemCommit: ""
    property string systemDate: ""
    property string shellCommit: ""
    // "" (not checked) | "checking" | "same" | "behind" | "failed" | "running"
    property string state: ""
    property var behind: []
    // the newest released version (stable channel), "" before the first one
    property string latest: ""

    readonly property string status: state === "checking" ? "Checking…"
        : state === "same" ? "Aequalyn is up to date"
        : state === "behind" ? "An update is ready"
        : state === "failed" ? "Couldn't reach GitHub"
        : state === "running" ? "Updating…"
        : "Not checked yet"

    function refresh() { if (!commitProc.running) commitProc.running = true; if (!safeProc.running) safeProc.running = true; }
    function check() {
        state = "checking";
        refresh();
        if (!checkProc.running) checkProc.running = true;
    }

    // The update needs your password (the clones belong to root), so it runs in the live
    // panel's terminal, shown on the Updates page, which asks for it. It runs apart from this
    // shell, which it restarts at the end; the new one finds it again (LiveRuns.qml).
    readonly property string command: "aequalyn-update"
    function update() {
        state = "running";
        LiveRuns.run(Tr.t("Aequalyn update"), svc.command);
    }
    readonly property var run: LiveRuns.tasks.find(t => t.command === svc.command || t.command === svc.backCommand) || null

    // ---- the version that is kept (aequalyn-safe) -------------------------------------
    // { kept, at, now, phase, why, from, returned, can }: what an update that doesn't work goes
    // back to by itself, and what you can go back to
    property var safe: ({})
    readonly property string backCommand: "aequalyn-update --back"
    function goBack() {
        state = "running"
        LiveRuns.run(Tr.t("Going back"), svc.backCommand)
    }
    property Process safeProc: Process {
        command: ["aequalyn-safe", "status"]
        stdout: StdioCollector { onStreamFinished: { try { svc.safe = JSON.parse(text) } catch (e) { svc.safe = ({}) } } }
    }
    readonly property Connections runEnds: Connections {
        target: LiveRuns
        function onFinished(command, code) {
            if (command === svc.command || command === svc.backCommand) svc.check()
            // one that failed or was stopped may have updated some of it
            if (svc.sourceOf(command) !== "") svc.checkPackages()
        }
    }
    onRunChanged: if (run && run.phase !== "done") state = "running"

    // ---- system packages ---------------------------------------------------
    readonly property string pkgCommand: "aequalyn-pkg-updates"
    // from `detect`: { arch, aurHelper, combinedArch, restart, flatpak, snap, appimages, sources }
    property var caps: ({ arch: false, aurHelper: "", combinedArch: false, restart: false, flatpak: false,
                          snap: false, appimages: 0, sources: [] })
    // from `check`: each chosen source -> { count, items, error, unchecked }
    property var pkg: ({})
    // false until the first check has said what is installed
    property bool capsKnown: false
    // "" | "checking" | "done" | "failed"
    property string pkgState: ""
    property double checkedAt: 0
    readonly property var sources: AequalynSettings.updateSources
    readonly property string sourcesKey: svc.sources.join(",")
    onSourcesKeyChanged: if (svc.pkgState !== "") svc.checkPackages()
    // chosen and on this computer: only these are checked, counted, announced and updated
    readonly property var chosen: (svc.caps.sources || []).filter(k => svc.sources.indexOf(k) >= 0)
    readonly property var pkgAvailable: svc.chosen.filter(k => svc.countOf(k) > 0)
    readonly property int pkgTotal: svc.pkgAvailable.reduce((a, k) => a + svc.countOf(k), 0)
    readonly property bool pkgFailed: svc.chosen.some(k => svc.errorOf(k) !== "")
    readonly property string pkgStatus: pkgState === "checking" ? "Checking packages…"
        : pkgState === "failed" ? "Couldn't check packages"
        : pkgState === "" ? "Not checked yet"
        : pkgTotal > 0 ? Tr.t(pkgTotal === 1 ? "%1 update available" : "%1 updates available", [pkgTotal])
        : pkgFailed ? "Couldn't check packages"
        : chosen.length === 0 ? "No source is chosen"
        : "Packages are up to date"

    function installed(key) { return (svc.caps.sources || []).indexOf(key) >= 0 }
    function countOf(key) { return svc.pkg[key] ? (Number(svc.pkg[key].count) || 0) : 0 }
    function errorOf(key) { return svc.pkg[key] ? String(svc.pkg[key].error || "") : "" }
    function counted(n) { return Tr.t(n === 1 ? "%1 update" : "%1 updates", [n]) }
    // the source a run updates, "" when it is not one of these
    function sourceOf(command) {
        const start = svc.pkgCommand + " update "
        return String(command).indexOf(start) === 0 ? String(command).slice(start.length) : ""
    }
    readonly property var pkgRuns: LiveRuns.tasks.filter(t => svc.sourceOf(t.command) !== "")
    function running(key) { return svc.pkgRuns.some(t => svc.sourceOf(t.command) === key && t.phase !== "done") }
    // the one to show: what asks for a password, then what runs, waits, or has just ended
    readonly property var pkgRun: svc.pkgRuns.find(t => t.secret) || svc.pkgRuns.find(t => t.phase === "running")
        || svc.pkgRuns.find(t => t.phase === "waiting") || svc.pkgRuns[svc.pkgRuns.length - 1] || null
    function labelOf(key) {
        return key === "arch" ? (svc.caps.combinedArch ? Tr.t("Arch + AUR") : Tr.t("Arch"))
            : key === "flatpak" ? "Flatpak"
            : key === "snap" ? "Snap" : "AppImages"
    }
    function updatePackage(key) {
        if (!svc.installed(key)) return
        const label = key === "arch" ? (svc.caps.combinedArch ? Tr.t("Arch + AUR update") : Tr.t("Arch update"))
            : key === "flatpak" ? Tr.t("Flatpak update")
            : key === "snap" ? Tr.t("Snap update") : Tr.t("AppImage update")
        LiveRuns.run(label, svc.pkgCommand + " update " + key)
    }
    function updateSelected() { for (const key of svc.pkgAvailable) svc.updatePackage(key) }

    function checkPackages() {
        // one that already runs may have asked before what changed since: it asks once more
        if (pkgCheckProc.running) { pkgCheckProc.again = true; return }
        pkgState = "checking"
        pkgCheckProc.running = true
    }
    // opening the page looks again, unless it did a moment ago
    function openedPage() {
        if (svc.pkgState !== "checking" && Date.now() - svc.checkedAt > 5 * 60 * 1000) svc.checkPackages()
    }
    property Process pkgCheckProc: Process {
        property bool again: false
        command: [svc.pkgCommand, "check", "--sources", svc.sourcesKey]
        stdout: StdioCollector {
            onStreamFinished: {
                if (pkgCheckProc.again) return   // asked again meanwhile: that answer counts
                try {
                    const d = JSON.parse(text)
                    svc.pkg = d.sources || {}
                    svc.caps = d.caps
                    svc.capsKnown = true
                    svc.checkedAt = Date.now()
                    svc.pkgState = "done"
                } catch (e) {
                    svc.pkgState = "failed"
                }
            }
        }
        // also when it could not even start
        onRunningChanged: if (!running) Qt.callLater(svc.pkgCheckEnded)
    }
    function pkgCheckEnded() {
        if (pkgCheckProc.running) return
        if (pkgCheckProc.again) { pkgCheckProc.again = false; svc.checkPackages(); return }
        if (svc.pkgState === "checking") svc.pkgState = "failed"
    }

    // ---- notifications: a look in the background, only while they are on ----
    // when it last looked, and whether that look still waits for its two answers
    property double lookedAt: 0
    property bool looking: false
    readonly property bool answered: svc.state !== "checking" && svc.pkgState !== "checking"
    // what you were told about and still waits, so it isn't repeated at every look
    property var told: []
    function look() {
        if (svc.state === "running" || svc.pkgRuns.some(t => t.phase !== "done")) return
        svc.lookedAt = Date.now()
        svc.looking = true
        svc.check()
        svc.checkPackages()
    }
    onAnsweredChanged: if (svc.answered && svc.looking) Qt.callLater(svc.tell)
    function tell() {
        if (!svc.answered || !svc.looking) return
        svc.looking = false
        const now = (svc.state === "behind" ? ["aequalyn"] : []).concat(svc.pkgAvailable)
        const fresh = now.some(k => svc.told.indexOf(k) < 0)
        // what could not be asked this time is not over
        svc.told = now.concat(svc.told.filter(k => now.indexOf(k) < 0
            && (k === "aequalyn" ? svc.state === "failed" : svc.pkgState === "failed" || svc.errorOf(k) !== "")))
        if (!fresh || !AequalynSettings.updateNotify) return
        const parts = now.map(k => k === "aequalyn" ? Tr.t("Aequalyn: an update is ready")
            : svc.labelOf(k) + ": " + svc.counted(svc.countOf(k)))
        // its button opens the page; it waits for the answer on its own
        Quickshell.execDetached(["sh", "-c", '[ "$(notify-send -a Aequalyn -A "open=$3" "$1" "$2")" = open ] '
            + '&& exec qs -p "$4" ipc call aequalyn page updates', "sh",
            Tr.t("Updates available"), parts.join("\n"), Tr.t("Open"), Quickshell.shellDir])
    }
    // looks at the clock every minute, so the time the computer slept counts too; the first
    // look comes a minute after the desktop starts
    Timer {
        interval: 60 * 1000
        repeat: true
        running: AequalynSettings.updateNotify
        onTriggered: if (Date.now() - svc.lookedAt >= AequalynSettings.updateCheckMinutes * 60 * 1000 - 5000) svc.look()
    }

    property Process commitProc: Process {
        // one line per clone: short hash | commit date
        command: ["sh", "-c", 'for d in /usr/share/aequalyn /usr/share/aequalyn/shell; do '
            + 'git -c safe.directory="$d" -C "$d" log -1 --format="%h|%ci" 2>/dev/null || echo "unknown|"; done']
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.trim().split("\n");
                const sys = (lines[0] || "unknown|").split("|"), sh = (lines[1] || "unknown|").split("|");
                svc.systemCommit = sys[0];
                svc.systemDate = sys[1] || "";
                svc.shellCommit = sh[0];
            }
        }
    }
    // compares each clone with what its channel gets (git ls-remote: no API rate limit):
    // stable, the newest released version's tag (vA.B.C.D-N, on every repository): every
    // A.B.0.0, and any version marked released/vA.B.C.D-N; main before one is released.
    // Edge, main. As aequalyn-update, stable never falls back to main for one repository.
    property Process checkProc: Process {
        command: ["sh", "-c", 'ref=refs/heads/main; '
            + 'if [ "$1" = stable ]; then a=$(git ls-remote --tags --refs https://github.com/Aequalyn/aequalyn.git 2>/dev/null | sed "s|.*refs/tags/||"); '
            + 't=$( { printf "%s\\n" "$a" | grep -E "^v[0-9]+\\.[0-9]+\\.0\\.0$"; printf "%s\\n" "$a" | sed -n "s|^released/||p"; } '
            + '| grep -E "^v[0-9]+\\.[0-9]+\\.[0-9]+\\.[0-9]+(-[0-9]+)?$" | sort -uV | tail -n1); '
            + 'if [ -n "$t" ]; then ref=refs/tags/$t; fi; echo "latest ${t:-none}"; fi; '
            + 'check() { l=$(git -c safe.directory="$1" -C "$1" rev-parse HEAD 2>/dev/null); '
            + 'r=$(git ls-remote "$2" "$ref" "$ref^{}" 2>/dev/null | tail -n1 | cut -f1); '
            + 'if [ -z "$r" ]; then echo "$3 failed"; elif [ "$l" = "$r" ]; then echo "$3 same"; else echo "$3 behind"; fi; }; '
            + 'check /usr/share/aequalyn https://github.com/Aequalyn/aequalyn.git system; '
            + 'check /usr/share/aequalyn/shell https://github.com/Aequalyn/aequalyn-shell.git shell; '
            + 'for r in themes pkgs installer; do check /var/lib/aequalyn/src/aequalyn-$r https://github.com/Aequalyn/aequalyn-$r.git $r; done',
            "sh", AequalynSettings.updateChannel]
        stdout: StdioCollector {
            onStreamFinished: {
                const behind = [];
                let failed = false;
                for (const line of text.trim().split("\n")) {
                    const [what, st] = line.split(" ");
                    if (what === "latest") { svc.latest = st === "none" ? "" : st.replace(/^v/, ""); continue; }
                    if (st === "behind") behind.push(what);
                    else if (st !== "same") failed = true;
                }
                svc.behind = behind;
                svc.state = failed ? "failed" : behind.length > 0 ? "behind" : "same";
            }
        }
    }
}
