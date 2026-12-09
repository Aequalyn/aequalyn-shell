// Backup: save the setup to a file in your home folder, or bring one back.
// The file holds settings.json, pinned apps, the compositor settings and the installed
// packages (Arch and AUR). It also fronts the system snapshots (Snapper) that Limine
// can start, through aequalyn-snapshot-manager and the watchdog's root gate.
import QtQuick
import Quickshell
import Quickshell.Io
import "root:/i18n"

QtObject {
    id: svc
    property string status: ""
    property string lastFile: ""
    readonly property bool busy: exportProc.running || importProc.running

    function refresh() { if (!findProc.running) findProc.running = true; }
    function save() { status = ""; exportProc.running = true; }
    function restore() { status = ""; importProc.running = true; }

    // ---- system snapshots -------------------------------------------------
    // Snapper's snapshots, mirrored into Limine by limine-snapper-sync. The
    // list itself is root-only, so it comes through the gate; the booted
    // snapshot is read from /proc/cmdline and needs no permission.
    property bool inSnapshot: false
    property int bootedSnapshot: -1
    property var snapshots: []
    property var bootEntries: []
    property var bootUsage: null
    property int numberLimit: 0
    property bool snapshotsLoaded: false
    property bool snapshotsBusy: false
    property string snapshotsStatus: ""
    property string snapshotsResult: ""
    property var selectedSnapshots: ({})
    readonly property var selectedIds: Object.keys(selectedSnapshots).map(Number).sort((a, b) => a - b)
    readonly property int selectedCount: selectedIds.length

    function parseJson(t) { try { return JSON.parse(t) } catch (e) { return null } }

    function applySnapshotList(d) {
        if (!d || !d.ok) {
            snapshotsStatus = (d && d.error) || "Couldn't read the snapshots."
            return
        }
        snapshots = d.snapshots || []
        bootEntries = d.bootEntries || []
        bootUsage = d.bootUsage || null
        numberLimit = d.numberLimit || 0
        bootedSnapshot = d.bootedSnapshot === null || d.bootedSnapshot === undefined ? -1 : d.bootedSnapshot
        snapshotsLoaded = true
        snapshotsStatus = ""
        const keep = {}
        const sel = selectedSnapshots
        for (const s of snapshots) if (sel[s.id]) keep[s.id] = true
        selectedSnapshots = keep
    }

    function refreshSnapshots() {
        if (snapListProc.running) return
        snapshotsBusy = true
        snapshotsStatus = ""
        snapListProc.running = true
    }

    function toggleSnapshot(id, on) {
        if (id === bootedSnapshot) return
        const n = Object.assign({}, selectedSnapshots)
        const row = snapshots.find(s => s.id === id)
        if (on) n[id] = true
        else delete n[id]
        // a pre and its post belong together: one without the other leaves a pair behind
        if (row && row.type === "pre") {
            const post = snapshots.find(s => s.type === "post" && s.pre === id)
            if (post && post.id !== bootedSnapshot) { if (on) n[post.id] = true; else delete n[post.id] }
        } else if (row && row.type === "post" && row.pre !== null && row.pre !== bootedSnapshot) {
            if (on) n[row.pre] = true
            else delete n[row.pre]
        }
        selectedSnapshots = n
    }

    function selectAllSnapshots(on) {
        const n = {}
        if (on) for (const s of snapshots) if (s.id !== bootedSnapshot) n[s.id] = true
        selectedSnapshots = n
    }

    function clearSelection() { selectedSnapshots = ({}) }

    function createSnapshot(description) {
        if (createProc.running) return
        snapshotsBusy = true
        snapshotsStatus = ""
        snapshotsResult = ""
        createProc.command = ["aequalyn-snapshot-manager", "create", "--description", String(description || "")]
        createProc.running = true
    }

    function deleteSelected() {
        if (deleteProc.running || selectedIds.length === 0) return
        snapshotsBusy = true
        snapshotsStatus = ""
        snapshotsResult = ""
        deleteProc.command = ["aequalyn-snapshot-manager", "delete"].concat(selectedIds.map(String))
        deleteProc.running = true
    }

    function restoreBooted() {
        if (restoreProc.running) return
        snapshotsBusy = true
        snapshotsStatus = ""
        snapshotsResult = ""
        restoreProc.command = ["aequalyn-snapshot-manager", "restore"]
        restoreProc.running = true
    }

    // one JSON answer from a change: ok -> a line to show, and the fresh list it carries
    function handled(t) {
        const d = parseJson(t)
        if (d && d.ok) {
            if (d.snapshots !== undefined) applySnapshotList(d)
            snapshotsStatus = ""
            if (d.id !== undefined) snapshotsResult = Tr.t("Snapshot #%1 taken.", [d.id])
            else if (d.deleted !== undefined) snapshotsResult = d.deleted.length ? Tr.t("Deleted %1.", [d.deleted.map(i => "#" + i).join(", ")]) : Tr.t("Nothing deleted.")
            else snapshotsResult = "Done."
            return
        }
        snapshotsStatus = (d && d.error) || (t.trim().length ? t.trim() : "The snapshot command failed.")
    }

    // no root: /proc/cmdline says whether this session came from a snapshot
    property Process statusProc: Process {
        running: true
        command: ["aequalyn-snapshot-manager", "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                const d = svc.parseJson(text)
                if (!d || !d.ok) return
                svc.inSnapshot = d.inSnapshot === true
                svc.bootedSnapshot = d.snapshotID === null || d.snapshotID === undefined ? -1 : d.snapshotID
            }
        }
    }
    // a snapshot session is temporary: say so once the desktop is up
    property bool snapshotWarned: false
    property Timer snapshotWarning: Timer {
        interval: 2000
        running: svc.inSnapshot && !svc.snapshotWarned
        onTriggered: {
            svc.snapshotWarned = true
            Quickshell.execDetached(["notify-send", "-a", "Aequalyn", "-u", "critical",
                Tr.t("Running from snapshot #%1", [svc.bootedSnapshot]),
                Tr.t("This session is a temporary copy. Open Settings → Backup and restore it before rebooting, or changes made now will be lost.")])
        }
    }

    property Process snapListProc: Process {
        command: ["aequalyn-snapshot-manager", "list"]
        stdout: StdioCollector { onStreamFinished: svc.applySnapshotList(svc.parseJson(text)) }
        stderr: StdioCollector { onStreamFinished: if (text.trim()) svc.snapshotsStatus = text.trim() }
        onExited: (code, status) => { svc.snapshotsBusy = false }
    }
    property Process createProc: Process {
        command: ["aequalyn-snapshot-manager", "create"]
        stdout: StdioCollector { onStreamFinished: svc.handled(text) }
        stderr: StdioCollector { onStreamFinished: if (text.trim()) svc.snapshotsStatus = text.trim() }
        onExited: (code, status) => { svc.snapshotsBusy = false }
    }
    property Process deleteProc: Process {
        command: ["aequalyn-snapshot-manager", "delete"]
        stdout: StdioCollector { onStreamFinished: svc.handled(text) }
        stderr: StdioCollector { onStreamFinished: if (text.trim()) svc.snapshotsStatus = text.trim() }
        onExited: (code, status) => { svc.snapshotsBusy = false }
    }
    property Process restoreProc: Process {
        command: ["aequalyn-snapshot-manager", "restore"]
        stdout: StdioCollector {
            onStreamFinished: {
                const d = svc.parseJson(text)
                if (d && d.ok) {
                    svc.snapshotsStatus = ""
                    svc.snapshotsResult = Tr.t("Snapshot #%1 restored. Reboot to use it.", [d.restored])
                } else {
                    svc.snapshotsStatus = (d && d.error) || "The restore failed."
                    if (d && d.output) svc.snapshotsStatus += "\n" + String(d.output).slice(-600)
                }
            }
        }
        stderr: StdioCollector { onStreamFinished: if (text.trim()) svc.snapshotsStatus = text.trim() }
        onExited: (code, status) => { svc.snapshotsBusy = false }
    }

    // ---- saving the setup to a file ---------------------------------------
    property Process findProc: Process {
        command: ["bash", "-lc", "ls -1t \"$HOME\"/Aequalyn-export-*.json 2>/dev/null | head -n1 || true"]
        stdout: StdioCollector { onStreamFinished: svc.lastFile = text.trim() }
    }
    property Process exportProc: Process {
        command: ["aequalyn-export-settings"]
        stdout: StdioCollector {
            onStreamFinished: { const p = text.trim(); if (p.length > 0) svc.status = Tr.t("Saved to %1", [p]); }
        }
        stderr: StdioCollector {
            onStreamFinished: { const e = text.trim(); if (e.length > 0 && svc.status === "") svc.status = Tr.t("Couldn't save: %1", [e]); }
        }
        onExited: (code, status) => {
            if (code !== 0 && svc.status === "") svc.status = Tr.t("Couldn't save (exit %1)", [code]);
            if (code === 0) svc.refresh();
        }
    }
    property Process importProc: Process {
        command: ["bash", "-lc", "file=$(zenity --file-selection --title='Bring back an Aequalyn setup' --file-filter='JSON files (*.json) | *.json' --file-filter='All files | *' 2>/dev/null || kdialog --getopenfilename \"$HOME\" '*.json' 2>/dev/null || true); if [ -n \"$file\" ]; then aequalyn-import-settings \"$file\"; else echo '__CANCELLED__'; fi"]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = text.trim();
                svc.status = out === "__CANCELLED__" || out.length === 0 ? "Nothing brought back." : out;
            }
        }
        stderr: StdioCollector {
            onStreamFinished: { const e = text.trim(); if (e.length > 0 && svc.status.indexOf("Couldn't") !== 0) svc.status = Tr.t("Couldn't bring it back: %1", [e]); }
        }
        onExited: (code, status) => {
            if (code !== 0 && svc.status === "") svc.status = Tr.t("Couldn't bring it back (exit %1)", [code]);
            if (code === 0) svc.refresh();
        }
    }
}
