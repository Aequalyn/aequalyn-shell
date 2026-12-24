# what a folder holds and what is written in a file, for the preview pane. read in a thread of
# its own, given up the moment something else is picked (`stop`, a threading.Event), and never
# more of a file than it takes: nothing here changes, runs or fetches anything. no gio, so it
# can be tried by itself (tests/files-details.test.js)
import json
import mimetypes
import os
import re
import stat
import struct
import subprocess
import tarfile
import time
import xml.etree.ElementTree as ET
import zipfile

DOCS = {".pdf", ".doc", ".docx", ".odt", ".rtf", ".xls", ".xlsx", ".ods", ".csv", ".ppt", ".pptx", ".odp", ".txt", ".md",
        ".epub", ".djvu", ".tex", ".log"}
PACKS = {".zip", ".tar", ".gz", ".tgz", ".xz", ".txz", ".zst", ".bz2", ".7z", ".rar", ".iso", ".deb", ".rpm", ".jar", ".img"}
CODE = {".py", ".js", ".ts", ".jsx", ".tsx", ".qml", ".c", ".h", ".cpp", ".hpp", ".cc", ".rs", ".go", ".java", ".kt", ".lua",
        ".sh", ".bash", ".fish", ".zsh", ".css", ".scss", ".html", ".xml", ".json", ".toml", ".yaml", ".yml", ".ini", ".conf",
        ".kdl", ".php", ".rb", ".cs", ".swift", ".sql", ".vue", ".nix"}
SHORT = 65536
_kinds = {}


def kind_of(name):
    ext = os.path.splitext(name)[1].lower()
    if ext not in _kinds:
        m = (mimetypes.guess_type("x" + ext)[0] or "") if ext else ""
        _kinds[ext] = ("code" if ext in CODE else "documents" if ext in DOCS else "archives" if ext in PACKS
                       else "pictures" if m.startswith("image/") else "videos" if m.startswith("video/")
                       else "music" if m.startswith("audio/") else "other")
    return _kinds[ext]


def mount_points():
    out = set()
    try:
        with open("/proc/self/mountinfo", encoding="utf-8", errors="surrogateescape") as f:
            for line in f:
                out.add(re.sub(r"\\([0-7]{3})", lambda m: chr(int(m.group(1), 8)), line.split()[4]))
    except (OSError, IndexError):
        pass
    return out


def tree(paths, stop, tell, every=0.4):
    """all that is in these folders and files, however deep. another drive mounted inside is not
    theirs, a file with two names counts once; `tell` hears how far it is on the way"""
    out = {"size": 0, "files": 0, "dirs": 0, "hidden": 0, "kinds": {}, "largest": None, "newest": None, "denied": 0}
    mounts = mount_points()
    twice = set()
    last = time.monotonic()
    seen = 0

    def shown(path):
        # a name that is no utf-8 can't be told to the window
        try:
            return bool(path.encode("utf-8"))
        except UnicodeEncodeError:
            return False

    def one(path, name, st, unseen=False):
        if st.st_nlink > 1:
            if (st.st_dev, st.st_ino) in twice:
                return
            twice.add((st.st_dev, st.st_ino))
        size = st.st_blocks * 512
        out["size"] += size
        out["files"] += 1
        if stat.S_ISREG(st.st_mode):
            k = out["kinds"].setdefault(kind_of(name), [0, 0])
            k[0] += 1
            k[1] += size
            if (out["largest"] is None or st.st_size > out["largest"]["size"]) and shown(path):
                out["largest"] = {"path": path, "size": st.st_size}
            if not unseen and not name.startswith(".") and (out["newest"] is None or st.st_mtime > out["newest"]["mtime"]) and shown(path):
                out["newest"] = {"path": path, "mtime": int(st.st_mtime)}

    todo = []
    for p in paths:
        try:
            st = os.lstat(p)
        except OSError:
            continue
        if stat.S_ISDIR(st.st_mode) or (len(paths) == 1 and os.path.isdir(p)):
            todo.append((p, False))
        else:
            one(p, os.path.basename(p), st)
    first = {p for p, _ in todo} if len(paths) == 1 else set()
    while todo:
        # caches and the like change all the time: the newest file is one that is seen
        folder, unseen = todo.pop()
        try:
            with os.scandir(folder) as it:
                for e in it:
                    seen += 1
                    if seen % 400 == 0:
                        if stop.is_set():
                            return None
                        # the window's own requests come first
                        time.sleep(0.001)
                        if time.monotonic() - last > every:
                            last = time.monotonic()
                            tell(dict(out, done=False))
                    if folder in first and e.name.startswith("."):
                        out["hidden"] += 1
                    try:
                        if e.is_dir(follow_symlinks=False):
                            out["dirs"] += 1
                            if e.path not in mounts:
                                todo.append((e.path, unseen or e.name.startswith(".")))
                        else:
                            one(e.path, e.name, e.stat(follow_symlinks=False), unseen)
                    except OSError:
                        pass
        except OSError:
            out["denied"] += 1
    return None if stop.is_set() else dict(out, done=True)


def git(path):
    """the branch a checkout is on; its files are only read, git itself is not run"""
    d = os.path.join(path, ".git")
    try:
        if os.path.isfile(d):
            with open(d, encoding="utf-8") as f:
                d = os.path.join(path, f.read(4096).partition("gitdir:")[2].strip())
        with open(os.path.join(d, "HEAD"), encoding="utf-8") as f:
            head = f.read(4096).strip()
    except (OSError, UnicodeDecodeError):
        return ""
    return head[16:] if head.startswith("ref: refs/heads/") else head[:10]


# ---- pictures

def exif(data):
    """what a camera wrote, from the start of a file; {} when there is nothing sound"""
    i = data.find(b"Exif\0\0")
    if i >= 0:
        d = data[i + 6:]
    else:
        i = data.find(b"eXIf")
        d = data[i + 4:] if i >= 0 else data if data[:4] in (b"II*\0", b"MM\0*") else b""
    if d[:4] not in (b"II*\0", b"MM\0*"):
        return {}
    end = "<" if d[:2] == b"II" else ">"
    width = {1: 1, 2: 1, 3: 2, 4: 4, 5: 8, 7: 1, 9: 4, 10: 8}

    def table(at):
        tags = {}
        if at <= 0 or at + 2 > len(d):
            return tags
        for n in range(min(struct.unpack_from(end + "H", d, at)[0], 200)):
            p = at + 2 + n * 12
            if p + 12 > len(d):
                break
            tag, typ, count = struct.unpack_from(end + "HHI", d, p)
            size = width.get(typ, 0) * count
            if not size or size > 4096:
                continue
            q = p + 8 if size <= 4 else struct.unpack_from(end + "I", d, p + 8)[0]
            if q + size > len(d):
                continue
            if typ in (1, 2, 7):
                raw = d[q:q + size]
                tags[tag] = raw.split(b"\0")[0].decode("utf-8", "replace").strip() if typ == 2 else raw
            elif typ in (5, 10):
                v = struct.unpack_from(end + str(2 * count) + ("I" if typ == 5 else "i"), d, q)
                tags[tag] = [v[k] / v[k + 1] if v[k + 1] else 0 for k in range(0, len(v), 2)]
            else:
                tags[tag] = list(struct.unpack_from(end + str(count) + {3: "H", 4: "I", 9: "i"}[typ], d, q))
        return tags

    def num(t, k):
        v = t.get(k)
        return v[0] if isinstance(v, list) and v else 0

    main = table(struct.unpack_from(end + "I", d, 4)[0] if len(d) >= 8 else 0)
    sub = table(num(main, 0x8769))
    gps = table(num(main, 0x8825))
    out = {}
    make, model = (t if isinstance(t, str) else "" for t in (main.get(0x10F, ""), main.get(0x110, "")))
    camera = model if make and model.lower().startswith(make.split()[0].lower()) else (make + " " + model).strip()
    for key, v in (("camera", camera), ("lens", sub.get(0xA434, "")), ("software", main.get(0x131, "")),
                   ("author", main.get(0x13B, "")), ("taken", sub.get(0x9003, "") or main.get(0x132, ""))):
        if isinstance(v, str) and v:
            out[key] = v[:200]
    for key, v in (("exposure", num(sub, 0x829A)), ("aperture", num(sub, 0x829D)), ("iso", num(sub, 0x8827)),
                   ("focal", num(sub, 0x920A))):
        if v > 0:
            out[key] = v
    lat, lon = gps.get(2), gps.get(4)
    if isinstance(lat, list) and isinstance(lon, list) and len(lat) == 3 and len(lon) == 3 and (any(lat) or any(lon)):
        a, b = (v[0] + v[1] / 60 + v[2] / 3600 for v in (lat, lon))
        out["place"] = [round(-a if gps.get(1) == "S" else a, 5), round(-b if gps.get(3) == "W" else b, 5)]
    return out


# ---- sound and video

def media(path):
    # a playlist inside must not send it to the network
    try:
        r = subprocess.run(["ffprobe", "-v", "quiet", "-protocol_whitelist", "file", "-print_format", "json",
                            "-show_format", "-show_streams", path],
                           capture_output=True, stdin=subprocess.DEVNULL, timeout=8)
        d = json.loads(r.stdout or b"{}")
    except (OSError, ValueError, subprocess.SubprocessError):
        return {}
    out = {}

    def whole(v):
        try:
            return float(v)
        except (TypeError, ValueError):
            return 0

    form = d.get("format", {})
    if whole(form.get("duration")) > 0:
        out["seconds"] = whole(form.get("duration"))
    if whole(form.get("bit_rate")) > 0:
        out["bitrate"] = int(whole(form.get("bit_rate")))
    tags = {}
    subs = 0
    for s in d.get("streams", []):
        tags.update({k.lower(): v for k, v in s.get("tags", {}).items()})
        if s.get("codec_type") == "video" and not s.get("disposition", {}).get("attached_pic") and "video" not in out:
            out["video"] = s.get("codec_name", "")
            out["width"], out["height"] = s.get("width", 0), s.get("height", 0)
            a, _, b = str(s.get("avg_frame_rate", "")).partition("/")
            if whole(a) > 0 and whole(b) > 0:
                out["fps"] = round(whole(a) / whole(b), 2)
            if s.get("color_transfer") in ("smpte2084", "arib-std-b67"):
                out["hdr"] = True
        elif s.get("codec_type") == "audio" and "audio" not in out:
            out["audio"] = s.get("codec_name", "")
            out["rate"], out["channels"] = int(whole(s.get("sample_rate"))), s.get("channels", 0)
        elif s.get("codec_type") == "subtitle":
            subs += 1
    if subs:
        out["subtitles"] = subs
    tags.update({k.lower(): v for k, v in form.get("tags", {}).items()})
    for key, names in (("title", ("title",)), ("artist", ("artist", "album_artist")), ("album", ("album",)),
                       ("year", ("date", "year")), ("genre", ("genre",)), ("track", ("track",))):
        for n in names:
            if tags.get(n):
                out.setdefault(key, str(tags[n])[:200])
    return out


# ---- documents

def pdf(path):
    try:
        r = subprocess.run(["pdfinfo", path], capture_output=True, stdin=subprocess.DEVNULL, timeout=8,
                           env=dict(os.environ, LC_ALL="C.UTF-8"))
    except (OSError, subprocess.SubprocessError):
        return {}
    got = dict((a.strip(), b.strip()) for a, _, b in (l.partition(":") for l in r.stdout.decode("utf-8", "replace").splitlines()))
    out = {k: got[n][:200] for k, n in (("title", "Title"), ("author", "Author"), ("software", "Creator")) if got.get(n)}
    if got.get("Pages", "").isdigit():
        out["pages"] = int(got["Pages"])
    if got.get("Encrypted", "").startswith("yes"):
        out["locked"] = True
    m = re.match(r"([\d.]+) x ([\d.]+) pts", got.get("Page size", ""))
    if m:
        out["paper"] = [round(float(v) * 25.4 / 72) for v in m.groups()]
    return out


def office(path):
    out = {}
    try:
        with zipfile.ZipFile(path) as z:
            for name, wants in (("docProps/core.xml", {"title": "title", "creator": "author"}),
                                ("docProps/app.xml", {"Pages": "pages", "Words": "words", "Slides": "slides"}),
                                ("meta.xml", {"title": "title", "creator": "author"})):
                if name not in z.namelist() or z.getinfo(name).file_size > 1 << 20:
                    continue
                data = z.read(name)
                # no document needs one of these, and it is how xml blows up
                if b"<!DOCTYPE" in data or b"<!ENTITY" in data:
                    continue
                for e in ET.fromstring(data).iter():
                    tag = e.tag.rpartition("}")[2]
                    text = (e.text or "").strip()
                    if tag in wants and text:
                        out[wants[tag]] = int(text) if text.isdigit() and wants[tag] in ("pages", "words", "slides") else text[:200]
                    elif tag == "document-statistic":
                        for k, v in e.attrib.items():
                            n = k.rpartition("}")[2]
                            if n in ("page-count", "word-count") and v.isdigit():
                                out["pages" if n == "page-count" else "words"] = int(v)
    except (OSError, ValueError, KeyError, RuntimeError, NotImplementedError, zipfile.BadZipFile, ET.ParseError):
        pass
    return {k: v for k, v in out.items() if v}


def text(path, stop):
    lines = words = chars = 0
    last = "\n"
    try:
        with open(path, encoding="utf-8-sig", errors="strict", newline="") as f:
            while True:
                part = f.read(1 << 20)
                if not part:
                    break
                if stop.is_set():
                    return {}
                chars += len(part)
                lines += part.count("\n")
                words += len(part.split()) - (1 if not last.isspace() and not part[0].isspace() else 0)
                last = part[-1]
    except UnicodeDecodeError:
        return {"encoding": "other"}
    except OSError:
        return {}
    return {"lines": lines + (0 if last == "\n" else 1), "words": words, "chars": chars, "encoding": "UTF-8"}


def archive(path, stop):
    """how many files it holds and their size unpacked. a packed tar has no list: it is read
    through, for a few seconds at most"""
    files = size = 0
    more = False
    try:
        if zipfile.is_zipfile(path):
            with zipfile.ZipFile(path) as z:
                for i in z.infolist():
                    if not i.is_dir():
                        files += 1
                        size += i.file_size
                locked = any(i.flag_bits & 1 for i in z.infolist())
                return dict({"packed": files, "unpacked": size}, **({"locked": True} if locked else {}))
        end = time.monotonic() + 4
        with tarfile.open(path, "r:*") as t:
            for m in t:
                if stop.is_set():
                    return {}
                if m.isreg():
                    files += 1
                    size += m.size
                if time.monotonic() > end:
                    more = True
                    break
    except (OSError, EOFError, ValueError, tarfile.TarError, zipfile.BadZipFile, RuntimeError):
        return {}
    except Exception:  # noqa: BLE001 - a broken archive raises whatever its packer does (lzma, zlib)
        return {}
    return dict({"packed": files, "unpacked": size}, **({"more": True} if more else {}))


def font(path):
    try:
        r = subprocess.run(["fc-scan", "--format", "%{family[0]}\t%{style[0]}\n", path], capture_output=True,
                           stdin=subprocess.DEVNULL, timeout=5)
        fam, _, style = r.stdout.decode("utf-8", "replace").split("\n")[0].partition("\t")
    except (OSError, subprocess.SubprocessError):
        return {}
    return {k: v for k, v in (("family", fam), ("style", style)) if v}


def of_file(path, mime, stop):
    """what is written in one file, by its kind"""
    ext = os.path.splitext(path)[1].lower()
    if mime.startswith("image/"):
        try:
            with open(path, "rb") as f:
                out = exif(f.read(4 * SHORT))
        except (OSError, struct.error):
            out = {}
        # the peek reads its size with gdk-pixbuf, which knows fewer kinds
        return dict({k: v for k, v in media(path).items() if k in ("width", "height") and v}, **out)
    if mime.startswith(("video/", "audio/")):
        return media(path)
    if mime == "application/pdf":
        return pdf(path)
    if "officedocument" in mime or "opendocument" in mime:
        return office(path)
    if mime.startswith("font/") or ext in (".ttf", ".otf", ".woff", ".woff2", ".ttc"):
        return font(path)
    if ext in (".zip", ".jar", ".tar", ".tgz", ".gz", ".xz", ".txz", ".bz2", ".tbz2", ".zst", ".cbz") or mime == "application/zip":
        return archive(path, stop)
    return {}
