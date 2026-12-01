.pragma library
// A terminal's output as plain lines, for the live install panel. Programs print colour codes,
// redraw progress bars with a carriage return and erase with backspaces; this keeps what a
// terminal would show: codes left out, a redrawn line replaced, a finished line kept.
// Pure functions (no QML), so tests can run them.

var MAX_LINES = 3000;

function create() {
    return { lines: [], cur: "", col: 0, esc: "" };
}

// what is printed: CSI (ESC [ ... final), OSC (ESC ] ... BEL or ESC \), and two-character escapes
function feed(s, chunk) {
    var text = s.esc + String(chunk || "");
    s.esc = "";
    var i = 0;
    while (i < text.length) {
        var ch = text[i];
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
        } else if (ch >= " " || ch > "\x7f") {
            put(s, ch);
        }
        i++;
    }
    return s;
}

function put(s, str) {
    s.cur = s.cur.slice(0, s.col) + str + s.cur.slice(s.col + str.length);
    s.col += str.length;
}

function push(s, line) {
    s.lines.push(line.replace(/\s+$/, ""));
    if (s.lines.length > MAX_LINES) s.lines.splice(0, s.lines.length - MAX_LINES);
}

// every line, the one being written included
function all(s) {
    return s.cur.length ? s.lines.concat([s.cur]) : s.lines.slice();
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
