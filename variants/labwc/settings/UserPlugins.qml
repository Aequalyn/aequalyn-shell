pragma Singleton
// Plugins installed by the Store, beside the built-in ones (Plugins.js): every folder in
// ~/.local/share/aequalyn/plugins with a plugin.json. Read at start and on
// `qs ipc call plugins rescan` (the Store calls it after every install, update and
// remove): an updated plugin runs its new code at once. Each entry has the built-ins' shape, { id, label, source }, plus `info`: what
// PluginInfo.js says about a built-in (icon, group, keys, about), from the manifest.
// A plugin whose id is a built-in's (Plugins.js) is refused: it could never run
// alongside the real one, and would only shadow it.
import QtQuick
import Quickshell
import Quickshell.Io
import "../Plugins.js" as PluginRegistry
import "../plugins/bar/widgets/Widgets.js" as Widgets


Singleton {
    id: root
    readonly property string dir: Quickshell.env("HOME") + "/.local/share/aequalyn/plugins"
    property var list: []
    function byId(id) { return root.list.find(p => p.id === id) || null; }
    // the bar widget of plugin `id` (its manifest's "widget": a file beside plugin.json), a
    // file URL; "" for none. On the bar it goes by the plugin's id, never a built-in's.
    // a boxed widget's width on the bar (its walled process draws it), 0 when it has none
    function boxedOf(id) {
        const p = root.byId(id);
        return p && p.boxed ? p.boxed : 0;
    }
    function widgetOf(id) {
        const p = root.byId(id);
        return p && p.widget && Widgets.fileFor(id) === "" ? p.widget : "";
    }
    // it has a bar widget, drawn in the shell or by its walled process (boxed)
    function hasWidget(id) { return root.widgetOf(id) !== "" || root.boxedOf(id) > 0; }
    function rescan(): bool { if (!scan.running) scan.running = true; return true; }

    property Process scan: Process {
        running: true
        command: ["python3", "-c", `
import hashlib, json, os, pathlib, re, sys
out = []
# Where a plugin is loaded from. Qt keeps every file it has read, by its address, until the shell
# restarts: an updated plugin went on running its old code. So each state of a plugin's code has
# an address of its own, a link to its folder.
def fresh(folder):
    try:
        h = hashlib.sha256()
        for f in sorted(folder.rglob('*')):
            if f.is_file() and (f.suffix in ('.qml', '.js', '.mjs', '.json') or f.name == 'qmldir'):
                s = f.stat()
                h.update(f'{f.relative_to(folder)} {s.st_size} {s.st_mtime_ns} {s.st_ino};'.encode())
        links = pathlib.Path(os.environ['XDG_RUNTIME_DIR']) / 'aequalyn-plugins'
        links.mkdir(mode=0o700, exist_ok=True)
        link = links / f'{folder.name}-{h.hexdigest()[:12]}'
        if not link.is_symlink() or os.readlink(link) != str(folder):
            link.unlink(missing_ok=True)
            link.symlink_to(folder)
        return link
    except (KeyError, OSError):
        return folder
for m in sorted(pathlib.Path(sys.argv[1]).glob('*/plugin.json')):
    try:
        d = json.loads(m.read_text())
        i, e = d.get('id', ''), d.get('entry', '')
        if i != m.parent.name or not re.match(r'^[a-z][a-z0-9-]{1,39}$', i) or '/' in e or not (m.parent / e).is_file():
            continue
        g = d.get('group') if d.get('group') in ('screen', 'key', 'background') else 'background'
        # what the plugin wants root for, shown on its card and in the
        # escalation window; the command is pinned here, never passed in.
        # The supervisor validates it again before anything runs.
        nr = []
        raw = d.get('needsRoot')
        if isinstance(raw, list):
            for a in raw[:8]:
                if not isinstance(a, dict):
                    continue
                aid, cmd = str(a.get('id', '')), a.get('command', [])
                if not re.match(r'^[a-z][a-z0-9-]{0,39}$', aid):
                    continue
                if not isinstance(cmd, list) or not (1 <= len(cmd) <= 64):
                    continue
                argv = []
                for x in cmd:
                    s = str(x)
                    if not s or len(s) > 512 or '\\x00' in s or '\\n' in s:
                        argv = None
                        break
                    argv.append(s)
                if not argv or re.match(r'^(sudo|pkexec|su|doas)$', argv[0].rsplit('/', 1)[-1]):
                    continue
                if any(x['id'] == aid for x in nr):
                    continue
                nr.append({'id': aid, 'label': str(a.get('label', aid))[:128],
                           'command': argv, 'about': str(a.get('about', ''))[:512]})
        code = fresh(m.parent)
        pv = next((str(p) for p in [m.parent / 'preview.png', m.parent / 'preview.jpg',
                                    m.parent / 'preview.webp', m.parent / 'preview.mp4',
                                    m.parent / 'preview.webm'] if p.is_file()), '')
        # a background plugin runs in its sandbox: nothing of its code on the bar. Its
        # widget, if it has one, is drawn by its own walled process over a slot the bar
        # keeps for it ("slot": {"width": N}): boxed
        bx = 0
        bw = d.get('widget', '')
        if g == 'background' and isinstance(bw, str) and re.match(r'^[A-Za-z0-9_-]+\\.qml$', bw) and (m.parent / bw).is_file():
            sl = d.get('slot') if isinstance(d.get('slot'), dict) else {}
            sw = sl.get('width', 32)
            bx = max(16, min(400, sw)) if isinstance(sw, int) else 32
        w = d.get('widget', '') if g != 'background' else ''
        w = (code / w).as_uri() if isinstance(w, str) and re.match(r'^[A-Za-z0-9_-]+\\.qml$', w) and (m.parent / w).is_file() else ''
        out.append({'id': i, 'label': str(d.get('label', i)), 'source': (code / e).as_uri(), 'widget': w, 'boxed': bx,
                    'version': str(d.get('version', '')),
                    'info': {'icon': str(d.get('icon', '')), 'group': g, 'keys': str(d.get('keys', '')),
                             'page': '', 'about': str(d.get('about', '')), 'user': True,
                             'preview': str(d.get('preview') or d.get('image') or d.get('screenshot') or pv),
                             'needsRoot': nr,
                             # split: a display half here, a worker behind the wall
                             'worker': bool(g in ('screen', 'key') and isinstance(d.get('worker'), str)
                                            and re.match(r'^[A-Za-z0-9_-]+\\.qml$', d.get('worker'))
                                            and (m.parent / d.get('worker')).is_file())}})
    except Exception:
        pass
print(json.dumps(out))
`, root.dir]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    let next = JSON.parse(text);
                    // a built-in's id is taken: the Store plugin is refused outright
                    const builtin = PluginRegistry.list.map(p => p.id)
                    next = next.filter(p => builtin.indexOf(p.id) < 0)
                    // a new array only when something changed: the loaders of the plugins
                    // already running stay as they are
                    if (JSON.stringify(next) !== JSON.stringify(root.list)) root.list = next;
                } catch (e) {}
            }
        }
    }
}
