// Updates: which commit this machine runs, whether GitHub has newer ones, and the
// update itself.
//
// Aequalyn on this machine is a few git clones, all owned by root: the system tree
// (/usr/share/aequalyn, from Aequalyn/aequalyn), the shell inside it (shell/, from
// Aequalyn/aequalyn-shell), the lock screens when they are enabled, and the themes,
// package lists and installer (/var/lib/aequalyn/src; a missing one counts as behind:
// the next update makes it). Reading them as the user needs git's safe.directory, given
// per command so nothing has to be set up first.
import QtQuick
import Quickshell
import Quickshell.Io
import "root:/settings"
import "root:/plugins/store"
import "root:/i18n"

QtObject {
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
        function onFinished(command, code) { if (command === svc.command) svc.check() }
    }
    onRunChanged: if (run && run.phase !== "done") state = "running"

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
            + 'for r in themes pkgs installer; do check /var/lib/aequalyn/src/aequalyn-$r https://github.com/Aequalyn/aequalyn-$r.git $r; done; '
            + 'if [ -f /usr/share/aequalyn/lockscreens.enabled ]; then check /usr/share/aequalyn/lockscreens https://github.com/Aequalyn/aequalyn-lockscreens.git lockscreens; fi',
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
