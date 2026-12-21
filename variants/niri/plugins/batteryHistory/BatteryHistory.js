// The battery's day, hour by hour: one tally per hour the shell saw, keyed by
// the hour's start in epoch seconds, holding the seconds on external power,
// the battery used (every drop between records, so a dip charged back within
// the hour still counts) and the last level. The bar's battery panel draws
// them and the Battery history plugin writes them. No Qt here, so it can be
// read by node (tests/battery-history.test.js) as well as by the shell.
.pragma library

function parseUsage(text) {
    try {
        var parsed = JSON.parse(text)
        return parsed && typeof parsed === "object" && !Array.isArray(parsed) ? parsed : {}
    } catch (e) {
        return {}
    }
}

// `held` is what was true since the last record and `now` what is true at this
// one: { at, plugged, level }, at in epoch seconds. Records further apart than
// maxGap span a suspend: the machine was on external power for it only if it
// was at both ends.
function recordUsage(hours, held, now, maxGap) {
    var current = now.at - now.at % 3600
    var oldest = current - 23 * 3600
    var next = {}
    for (var key in hours) if (Number(key) >= oldest && Number(key) <= current) next[key] = hours[key]

    var slept = held && now.at - held.at > maxGap
    var plugged = held && held.plugged && (!slept || now.plugged)
    if (plugged) {
        var end
        for (var t = Math.max(held.at, oldest); t < now.at; t = end) {
            var start = t - t % 3600
            end = Math.min(start + 3600, now.at)
            var hour = next[start] || { plugged: 0 }
            next[start] = {
                plugged: hour.plugged + (end - t),
                used: hour.used,
                level: hour.level
            }
        }
    }

    var last = next[current] || { plugged: 0 }
    next[current] = {
        plugged: last.plugged,
        // A drop since a record older than the window is mostly older drain.
        used: (last.used || 0) + (held && held.at >= oldest ? Math.max(0, held.level - now.level) : 0),
        level: now.level
    }
    return next
}

// Save whenever the level moves by at least 1 percentage point, the hour rolls
// over, or 5 minutes pass, so a shell tear-down on shutdown cannot drop up to an
// hour of charging or usage (without jitter-writing at x.5% rounding boundaries).
function shouldSaveUsage(savedAt, savedLevel, now, force) {
    if (force || !savedAt) return true
    if (Math.floor(now.at / 3600) !== Math.floor(savedAt / 3600)) return true
    if (Math.abs(now.level - savedLevel) >= 1) return true
    return now.at - savedAt >= 300
}

// The last 24 hours as chart columns, oldest first. An hour with no level of
// its own (asleep or off) sits on the line between its neighbours, marked
// unmeasured; `change` is the level against the hour before, and `used` adds
// up the drops the recorder counted.
function usageChart(hours, nowSeconds) {
    var tallies = hours || {}
    var current = nowSeconds - nowSeconds % 3600
    var columns = []
    for (var i = 23; i >= 0; i--) {
        var start = current - i * 3600
        var hour = tallies[start] || {}
        columns.push({
            start: start,
            level: typeof hour.level === "number" ? hour.level : -1,
            measured: typeof hour.level === "number",
            plugged: Math.min(3600, hour.plugged || 0),
            change: 0
        })
    }

    var before = -1
    for (var c = 0; c < columns.length; c++) {
        if (!columns[c].measured) continue
        if (before >= 0) {
            for (var gap = before + 1; gap < c; gap++)
                columns[gap].level = columns[before].level + (columns[c].level - columns[before].level) * (gap - before) / (c - before)
        }
        before = c
    }

    var plugged = 0
    var used = 0
    for (var n = 0; n < columns.length; n++) {
        plugged += columns[n].plugged
        used += (tallies[columns[n].start] || {}).used || 0
        if (n > 0 && columns[n - 1].level >= 0 && columns[n].level >= 0)
            columns[n].change = columns[n].level - columns[n - 1].level
    }
    return { columns: columns, plugged: plugged, used: used }
}

// key<TAB>value lines, as aequalyn-battery-limit status --shell prints them.
function parseFields(text) {
    var fields = {}
    var lines = String(text || "").split("\n")
    for (var i = 0; i < lines.length; i++) {
        var at = lines[i].indexOf("\t")
        if (at <= 0) continue
        fields[lines[i].substring(0, at)] = lines[i].substring(at + 1).trim()
    }
    return fields
}

// Where the limit stops on a 0..1 charge bar: nowhere for a firmware-only
// limit (it has no number to show), the end threshold otherwise.
function limitFraction(info) {
    var f = info || {}
    if (f.mode === "firmware") return 0
    var n = parseFloat(f.end || "")
    if (isNaN(n) || n <= 0 || n >= 100) return 0
    return n / 100
}

// The limit is on, or on for one top-up, when aequalyn-battery-limit says so.
function limitHeld(state) {
    return state === "on" || state === "once"
}
