// The catalogs behind Tr (Tr.qml): languages, the locale each one is, and the lookup. Which
// languages there are is Languages.js, written by build.py.
.pragma library
.import "Languages.js" as L

var languages = L.languages;
var catalogs = L.catalogs;

function has(code) { return code === "en" || !!catalogs[code]; }

// "ro_RO.UTF-8", "fr_BE", "nl" -> its language; English for any other. Both of Norway's
// written languages are "no" here.
function fromLocale(loc) {
    var code = String(loc || "").toLowerCase().split(/[_.@-]/)[0];
    if (code === "nb" || code === "nn") code = "no";
    return has(code) ? code : "en";
}

// the locale a language's dates are written in
function localeOf(code) {
    for (var i = 0; i < languages.length; i++) if (languages[i].code === code) return languages[i].locale;
    return "en_US";
}

function look(cat, text) {
    if (Object.prototype.hasOwnProperty.call(cat, text) && cat[text]) return cat[text];
    // an icon (or a few symbols) in front of the words, as "\u{F0425}  Power": the words alone
    var m = /^([^A-Za-z0-9\u00C0-\u024F]{1,4}\s+)(\S[\s\S]*)$/.exec(text);
    if (m && Object.prototype.hasOwnProperty.call(cat, m[2]) && cat[m[2]]) return m[1] + cat[m[2]];
    return text;
}

function tr(lang, text, args) {
    var cat = catalogs[lang];
    var s = cat ? look(cat, text) : text;
    if (args)
        for (var i = 0; i < args.length; i++)
            s = s.split("%" + (i + 1)).join(String(args[i]));
    return s;
}
