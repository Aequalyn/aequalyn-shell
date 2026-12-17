.pragma library
// A terminal's output as plain lines, for the live install panel. Programs print colour codes,
// redraw progress bars with a carriage return and erase with backspaces; this keeps what a
// terminal would show: codes left out, a redrawn line replaced, a finished line kept.
// Pure functions (no QML), so tests can run them.

var MAX_LINES = 3000;     // kept, to copy
var SHOWN = 400;          // in the panel
var MAX_LINE = 2000;      // a line longer than this is cut (a build's command, a progress bar's noise)
var MAX_WAITING = 100000; // printed since the panel last looked; more than it could ever show

function create() {
    return { lines: [], total: 0, cur: "", col: 0, esc: "" };
}

// what is printed: CSI (ESC [ ... final), OSC (ESC ] ... BEL or ESC \), and two-character escapes
function feed(s, chunk) {
    var text = s.esc + String(chunk || "");
    s.esc = "";
    var i = 0;
    while (i < text.length) {
        var ch = text[i];
        // a stretch of plain text at once
        if (ch >= " " && ch !== "\x7f") {
            PLAIN.lastIndex = i;
            var run = PLAIN.exec(text)[0];
            put(s, run);
            i += run.length;
            continue;
        }
        if (ch === "\x1b") {
            var rest = text.slice(i);
            var m = /^\x1b\[[0-?]*[ -\/]*[@-~]/.exec(rest) || /^\x1b\][^\x07\x1b]*(\x07|\x1b\\)/.exec(rest)
                || /^\x1b[@-Z\\-_]/.exec(rest) || /^\x1b[()][0-9A-Za-z]/.exec(rest);
            if (m) { i += m[0].length; continue; }
            s.esc = rest;  // the code goes on in the next chunk
            break;
        }
        if (ch === "\n") {
            push(s, s.cur);
            s.cur = ""; s.col = 0;
        } else if (ch === "\r") {
            s.col = 0;  // the next characters overwrite this line, as on a terminal
        } else if (ch === "\b") {
            if (s.col > 0) s.col--;
        } else if (ch === "\t") {
            var pad = 8 - (s.col % 8);
            put(s, "        ".slice(0, pad));
        }
        i++;
    }
    return s;
}

var PLAIN = /[^\x00-\x1f\x7f]+/g;

function put(s, str) {
    if (s.col >= MAX_LINE) return;
    str = str.slice(0, MAX_LINE - s.col);
    s.cur = s.cur.slice(0, s.col) + str + s.cur.slice(s.col + str.length);
    s.col += str.length;
}

function push(s, line) {
    s.lines.push(line.replace(/\s+$/, ""));
    s.total++;
    if (s.lines.length > MAX_LINES) s.lines.splice(0, s.lines.length - MAX_LINES);
}

// every line, the one being written included
function all(s) {
    return s.cur.length ? s.lines.concat([s.cur]) : s.lines.slice();
}

// the finished lines after the first `shown` ones, as far as they are kept
function fresh(s, shown) {
    var n = Math.min(s.lines.length, Math.max(0, s.total - shown));
    return n > 0 ? s.lines.slice(s.lines.length - n) : [];
}

// what is waiting to be read, without the start of it when there is far too much
function latest(text) {
    if (text.length <= MAX_WAITING) return text;
    var cut = text.slice(-MAX_WAITING / 2), at = cut.indexOf("\n");
    return at >= 0 ? cut.slice(at + 1) : cut;
}

// the program waits for something hidden: a password, a passphrase, a PIN
function asksSecret(s) {
    var last = (s.cur || s.lines[s.lines.length - 1] || "").toLowerCase();
    return /(password|passphrase|pin)[^\n]*:\s*$/.test(last);
}

// a quoted word for sh: safe for anything in it
function quote(word) {
    return "'" + String(word).replace(/'/g, "'\\''") + "'";
}
