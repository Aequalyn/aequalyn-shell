// node tests/files-details.test.js -- what the file manager's preview reads in folders and files
// (plugins/aequalynfm/daemon/details.py), on files made here.
const assert = require("assert");
const path = require("path");
const { spawnSync } = require("child_process");
const r = spawnSync("python3", ["-I", "-S", "-c", `
import importlib.util, io, os, struct, sys, tarfile, tempfile, threading, zipfile
sys.dont_write_bytecode = True
s = importlib.util.spec_from_file_location("details", sys.argv[1]); d = importlib.util.module_from_spec(s); s.loader.exec_module(d)
n = 0
def eq(a, b, why):
    global n
    assert a == b, (why, a, b)
    n += 1
stop = threading.Event()
with tempfile.TemporaryDirectory() as t:
    def put(name, data=b"x"):
        p = os.path.join(t, name); os.makedirs(os.path.dirname(p), exist_ok=True)
        with open(p, "wb") as f: f.write(data)
        return p
    # a folder
    put("f/a.png", b"a" * 9000); put("f/in/b.JPG"); put("f/in/deep/c.mp4", b"c" * 20000); put("f/.hid"); new = put("f/n.py")
    os.utime(new, (4e9, 4e9)); os.link(put("f/one.txt"), os.path.join(t, "f/two.txt")); os.symlink("/", os.path.join(t, "f/root"))
    g = d.tree([os.path.join(t, "f")], stop, print)
    eq((g["files"], g["dirs"], g["hidden"], g["done"]), (7, 2, 1, True), "all in it, a link not followed, two names once")
    eq({k: v[0] for k, v in g["kinds"].items()}, {"pictures": 2, "videos": 1, "code": 1, "documents": 1, "other": 1}, "by kind")
    eq(os.path.basename(g["largest"]["path"]), "c.mp4", "the largest"); eq(g["newest"]["path"], new, "the newest")
    eq(d.tree([os.path.join(t, "f/in"), new], stop, print)["files"], 3, "several picked")
    gone = threading.Event(); gone.set(); eq(d.tree([t], gone, print), None, "given up")
    eq(d.tree([os.path.join(t, "nope")], stop, print)["files"], 0, "not there")
    put("r/.git/HEAD", b"ref: refs/heads/feat/x\\n"); eq(d.git(os.path.join(t, "r")), "feat/x", "a branch"); eq(d.git(t), "", "no checkout")
    # a picture's exif
    def ifd(at, tags):
        head, tail = struct.pack("<H", len(tags)), b""
        off = at + 2 + 12 * len(tags) + 4
        for tag, typ, count, raw in tags:
            if len(raw) <= 4: v = raw.ljust(4, b"\\0")
            else: v = struct.pack("<I", off + len(tail)); tail += raw
            head += struct.pack("<HHI", tag, typ, count) + v
        return head + b"\\0" * 4 + tail
    main = lambda sub, gps: ifd(8, [(0x10F, 2, 6, b"Canon\\0"), (0x110, 2, 10, b"Canon R5\\0\\0"), (0x8769, 4, 1, struct.pack("<I", sub)), (0x8825, 4, 1, struct.pack("<I", gps))])
    sub = 8 + len(main(0, 0))
    subd = lambda: ifd(sub, [(0x829A, 5, 1, struct.pack("<II", 1, 200)), (0x829D, 5, 1, struct.pack("<II", 28, 10)), (0x8827, 3, 1, struct.pack("<H", 400)), (0x9003, 2, 20, b"2026:11:09 21:51:00\\0")])
    gps = sub + len(subd())
    gpsd = ifd(gps, [(1, 2, 2, b"S\\0"), (2, 5, 3, struct.pack("<6I", 44, 1, 30, 1, 0, 1)), (3, 2, 2, b"E\\0"), (4, 5, 3, struct.pack("<6I", 26, 1, 6, 1, 0, 1))])
    tiff = b"II*\\0" + struct.pack("<I", 8) + main(sub, gps) + subd() + gpsd
    eq(d.exif(b"\\xff\\xd8\\xff\\xe1..Exif\\0\\0" + tiff), {"camera": "Canon R5", "taken": "2026:11:09 21:51:00", "exposure": 0.005, "aperture": 2.8, "iso": 400, "place": [-44.5, 26.1]}, "a camera's")
    for cut in range(0, len(tiff), 3): d.exif(b"Exif\\0\\0" + tiff[:cut]); 
    for i in range(8, len(tiff)): d.exif(b"Exif\\0\\0" + tiff[:i] + b"\\xff" + tiff[i + 1:])
    eq(d.exif(b"MM\\0*" + struct.pack(">IHHHI", 8, 1, 0x110, 2, 4) + b"X10\\0" + b"\\0" * 4), {"camera": "X10"}, "the other way round")
    put("c/.cache/new", b""); os.utime(os.path.join(t, "c/.cache/new"), (4e9, 4e9)); old = put("c/old"); eq(d.tree([os.path.join(t, "c")], stop, print)["newest"]["path"], old, "not one out of sight")
    eq(d.exif(b"nothing here"), {}, "none"); n += 1
    # text
    eq(d.text(put("t.txt", "unu doi\\ntrei\\u0103 ".encode()), stop), {"lines": 2, "words": 3, "chars": 14, "encoding": "UTF-8"}, "text")
    eq(d.text(put("e.txt", b""), stop)["lines"], 0, "empty"); eq(d.text(put("l.txt", b"\\xe9\\xff"), stop), {"encoding": "other"}, "not utf-8")
    # archives
    z = os.path.join(t, "z.zip")
    with zipfile.ZipFile(z, "w", zipfile.ZIP_DEFLATED) as f: f.writestr("a/", ""); f.writestr("a/b", "x" * 5000); f.writestr("c", "y")
    eq(d.of_file(z, "application/zip", stop), {"packed": 2, "unpacked": 5001}, "a zip")
    g = os.path.join(t, "g.tar.gz")
    with tarfile.open(g, "w:gz") as f: f.add(os.path.join(t, "f/a.png"), "a.png")
    eq(d.of_file(g, "application/gzip", stop), {"packed": 1, "unpacked": 9000}, "a tar")
    with open(g, "rb") as f: half = f.read()
    eq(d.of_file(put("h.tar.gz", half[:20]), "application/gzip", stop), {}, "a broken one"); eq(d.of_file(put("p.gz", b"no"), "application/gzip", stop), {}, "not one")
    o = os.path.join(t, "o.docx")
    with zipfile.ZipFile(o, "w") as f:
        f.writestr("docProps/core.xml", '<p xmlns:d="u"><d:title>Raport</d:title><d:creator>Ana</d:creator></p>'); f.writestr("docProps/app.xml", "<P><Pages>3</Pages><Words>812</Words></P>")
    eq(d.office(o), {"title": "Raport", "author": "Ana", "pages": 3, "words": 812}, "a document")
    with zipfile.ZipFile(o, "w") as f: f.writestr("docProps/core.xml", '<!DOCTYPE p [<!ENTITY a "b">]><p><title>&a;</title></p>')
    eq(d.office(o), {}, "one with entities is left alone"); eq(d.office(put("no.docx")), {}, "not one")
    eq(d.of_file(put("s.xyz"), "application/octet-stream", stop), {}, "nothing to say")
print(n)
`, path.join(__dirname, "../variants/hyprland/plugins/aequalynfm/daemon/details.py")], { encoding: "utf8" });
assert.strictEqual(r.status, 0, r.stderr);
console.log("files details: " + r.stdout.trim() + " checks passed");
