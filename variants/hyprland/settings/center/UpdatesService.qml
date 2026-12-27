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

    function refresh() { if (!commitProc.running) commitProc.running = true; }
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
    readonly property var run: LiveRuns.tasks.find(t => t.command === svc.command) || null
    readonly property Connections runEnds: Connections {
        target: LiveRuns
        function onFinished(command, code) {
            if (command === svc.command) svc.check()
            if (command.indexOf(svc.pkgCommand + " update ") === 0 && code === 0)
                svc.checkPackages(false)
        }
    }
    onRunChanged: if (run && run.phase !== "done") state = "running"

    // ---- system packages ---------------------------------------------------
    readonly property string pkgCommand: "aequalyn-pkg-updates"
    // from `detect`: { arch, aurHelper, combinedArch, flatpak, snap, appimages, sources }
    property var caps: ({ arch: false, aurHelper: "", combinedArch: false, flatpak: false,
                          snap: false, appimages: 0, sources: [] })
    // from `check`: each source -> { count, items, error }
    property var pkg: ({})
    // false until the first check has said what is installed
    property bool capsKnown: false
    // "" | "checking" | "done" | "failed"
    property string pkgState: ""
    property int checkedAt: 0
    // the updates we already told you about, so the same ones aren't repeated each interval
    property string notifiedKey: ""
    readonly property var sources: AequalynSettings.updateSources
    readonly property int pkgTotal: Object.values(svc.pkg).reduce((a, v) => a + (Number(v && v.count) || 0), 0)
    readonly property var pkgAvailable: Object.keys(svc.pkg).filter(k => svc.pkg[k] && svc.pkg[k].count > 0)
    readonly property string pkgStatus: pkgState === "checking" ? "Checking packages…"
        : pkgState === "failed" ? "Couldn't check packages"
        : pkgTotal > 0 ? Tr.t("%1 updates available", [pkgTotal])
        : pkgState === "done" ? "Packages are up to date"
        : "Not checked yet"

    function installed(key) { return (svc.caps.sources || []).indexOf(key) >= 0 }
    function countOf(key) { return svc.pkg[key] ? (Number(svc.pkg[key].count) || 0) : 0 }
    function running(key) {
        return LiveRuns.tasks.some(t => t.command === svc.pkgCommand + " update " + key && t.phase !== "done")
    }
    function labelOf(key) {
        return key === "arch" ? (svc.caps.combinedArch ? Tr.t("Arch + AUR") : "Arch")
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
    function updateSelected() {
        for (const key of svc.sources) if (svc.installed(key)) svc.updatePackage(key)
    }

    function checkPackages(notify) {
        pkgState = "checking"
        pkgCheckProc.wantNotify = notify === true
        if (!pkgCheckProc.running) pkgCheckProc.running = true
    }
    function checkAll(notify) {
        svc.check()
        svc.checkPackages(notify)
    }
    function notify(title, body) {
        Quickshell.execDetached(["notify-send", "-a", "Aequalyn", String(title), String(body || "")])
    }
    function maybeNotify() {
        if (!AequalynSettings.updateNotify) { notifiedKey = ""; return }
        const bits = (state === "behind" ? ["aequalyn"] : []).concat(pkgAvailable)
        const key = bits.join(",")
        if (key === "" || key === notifiedKey) return
        notifiedKey = key
        const parts = []
        if (state === "behind") parts.push(Tr.t("Aequalyn: an update is ready"))
        for (const s of pkgAvailable) parts.push(Tr.t("%1: %2 updates", [svc.labelOf(s), svc.countOf(s)]))
        svc.notify(Tr.t("Updates available"), parts.join("  ·  "))
    }

    // a check at the chosen interval, from 15 minutes to 24 hours; changing the
    // setting restarts the timer with the new interval
    Timer {
        id: cycle
        repeat: true
        running: AequalynSettings.updateCheckMinutes > 0
        interval: Math.max(15, AequalynSettings.updateCheckMinutes) * 60 * 1000
        onTriggered: svc.checkAll(true)
    }
    // the first look a minute after the desktop starts, so a notification needn't wait for the page
    Timer {
        id: firstCheck
        interval: 60 * 1000
        running: true
        onTriggered: svc.checkPackages(true)
    }

    // what is installed, and what has updates: one run, which reports both
    property Process pkgCheckProc: Process {
        property bool wantNotify: false
        command: [svc.pkgCommand, "check"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text)
                    if (d.caps) { svc.caps = d.caps; svc.capsKnown = true }
                    svc.pkg = d.sources || {}
                    svc.checkedAt = Date.now()
                    svc.pkgState = "done"
                    if (pkgCheckProc.wantNotify || AequalynSettings.updateNotify) Qt.callLater(svc.maybeNotify)
                } catch (e) {
                    svc.pkgState = "failed"
                }
            }
        }
        onExited: code => { if (code !== 0) svc.pkgState = "failed" }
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
                if (AequalynSettings.updateNotify) Qt.callLater(svc.maybeNotify);
            }
        }
    }
}
