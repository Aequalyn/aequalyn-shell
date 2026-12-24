.pragma library

// How a folder's rows get from the order they are in to the one they should be in. Rows already
// in the right order among themselves stay, and only the others move: looking through the whole
// list for each row held the shell for half a minute when a folder of 8000 files was sorted the
// other way round, long enough for the watchdog to take it for hung.

// how many rows may travel one by one: past it nobody can follow them, and a new list is far quicker
var MOST = 120;

// which of these numbers make the longest rising run: true at the index of each
function rising(nums) {
    var ends = [], before = [], keep = [];
    for (var i = 0; i < nums.length; i++) {
        var lo = 0, hi = ends.length;
        while (lo < hi) {
            var mid = (lo + hi) >> 1;
            if (nums[ends[mid]] < nums[i])
                lo = mid + 1;
            else
                hi = mid;
        }
        before.push(lo > 0 ? ends[lo - 1] : -1);
        ends[lo] = i;
        keep.push(false);
    }
    for (var k = ends.length ? ends[ends.length - 1] : -1; k >= 0; k = before[k]) keep[k] = true
    return keep;
}

// plain objects and no Map or Set: Qt's go through all they hold at every look
function counted(list) {
    var seen = Object.create(null), n = 0;
    for (var i = 0; i < list.length; i++) {
        if (seen[list[i]] === undefined)
            n++;

        seen[list[i]] = i;
    }
    return { "at": seen, "count": n };
}

// the steps from `now` to `want` (both lists of different ids): {op: "remove"|"move"|"insert", ...}
// in the order to take them, "insert" for a run of rows, from: the first one's place in `want`.
// null when it is better to start the list anew
function plan(now, want) {
    var i;
    if (now.length === want.length && now.every(function(id, n) {
        return id === want[n];
    }))
        return [];

    var goal = counted(want), place = goal.at;
    // the same file twice in a list has no one place to go to
    if (goal.count !== want.length || counted(now).count !== now.length)
        return null;

    var steps = [], left = [];
    for (i = now.length - 1; i >= 0; i--) {
        if (place[now[i]] !== undefined) {
            left.push(now[i]);
            continue;
        }
        var last = steps.length ? steps[steps.length - 1] : null;
        if (last && last.at === i + 1) {
            last.at = i;
            last.count++;
        } else {
            steps.push({ "op": "remove", "at": i, "count": 1 });
        }
    }
    left.reverse();
    var stays = rising(left.map(function(id) {
        return place[id];
    }));
    var stray = Object.create(null), strays = 0, has = Object.create(null);
    for (i = 0; i < left.length; i++) {
        has[left[i]] = true;
        if (!stays[i]) {
            stray[left[i]] = true;
            strays++;
        }
    }
    if (left.length === 0 ? now.length > 0 : strays + steps.length > MOST)
        return null;

    for (var n = 0; n < want.length; n++) {
        if (left[n] === want[n])
            continue;

        if (!has[want[n]]) {
            var run = 1;
            while (n + run < want.length && !has[want[n + run]])run++
            steps.push({ "op": "insert", "at": n, "from": n, "count": run });
            if (steps.length > MOST * 3)
                return null;

            // one splice for the lot, without spreading thousands of arguments
            left = left.slice(0, n).concat(want.slice(n, n + run), left.slice(n));
            n += run - 1;
            continue;
        }
        // a row in the way goes to the end and waits there for its own turn
        while (left[n] !== want[n] && !stray[want[n]]) {
            steps.push({ "op": "move", "at": n, "to": left.length - 1 });
            left.push(left.splice(n, 1)[0]);
        }
        if (left[n] !== want[n]) {
            var at = left.indexOf(want[n], n);
            steps.push({ "op": "move", "at": at, "to": n });
            left.splice(n, 0, left.splice(at, 1)[0]);
        }
    }
    return steps;
}
